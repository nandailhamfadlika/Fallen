class_name BaseStage
extends Node2D

signal match_hit_landed(target: Node2D, data: CombatData, attacker: FighterBase)

## BaseStage - Core match orchestrator for all Fallen battlefields
## Handles player spawning, match rules (stocks, timer, sudden death),
## camera target tracking, DeathZone wiring, and audio/announcements.

const HitImpactEffectScript = preload("res://src/combat/HitImpactEffect.gd")
const FighterEffects = preload("res://src/combat/FighterEffects.gd")
var _fighter_effects: FighterEffects
const FighterOverheadTagScript = preload("res://src/ui/FighterOverheadTag.gd")
const CampaignDefeatOverlayScene = preload("res://src/ui/CampaignDefeatOverlay.tscn")
const MatchResultOverlayScene = preload("res://src/ui/MatchResultOverlay.tscn")
const MatchResultViewScript = preload("res://src/ui/MatchResultView.gd")
const CampaignProgressionDataScript = preload("res://src/core/CampaignProgressionData.gd")
var _defeat_overlay: CampaignDefeatOverlay = null
var _result_overlay: CanvasLayer = null

const FIGHTER_SCENES = {
	"aron": "res://src/characters/Aron.tscn",
	"om_hami": "res://src/characters/OmHami.tscn",
	"kemet": "res://src/characters/Kemet.tscn",
	"butler": "res://src/characters/Butler.tscn",
	"mike": "res://src/characters/Mike.tscn",
	"muslan": "res://src/characters/Muslan.tscn",
	"rin": "res://src/characters/Rin.tscn",
	"sunkibo": "res://src/characters/Sunkibo.tscn",
	"the_first_fallen": "res://src/characters/TheFirstFallen.tscn",
	"dummy": "res://src/characters/DummyTarget.tscn"
}

# Stage spawn position overrides (optional per stage scene)
@export var p1_spawn_pos: Vector2 = Vector2.ZERO
@export var p2_spawn_pos: Vector2 = Vector2.ZERO
@export var p3_spawn_pos: Vector2 = Vector2.ZERO
@export var p4_spawn_pos: Vector2 = Vector2.ZERO
@export var randomize_spawns: bool = true

const DEFAULT_SPAWN_POSITIONS = [
	Vector2(400, 420),
	Vector2(880, 420),
	Vector2(540, 420),
	Vector2(740, 420)
]

var valid_platforms: Array[Dictionary] = []

@onready var hud: HUD = $HUD
@onready var death_zone: DeathZone = $DeathZone
@onready var pause_menu: PauseMenu = $PauseMenu

# Backwards compatibility references
var p1: FighterBase
var p2: FighterBase

var fighters: Array[FighterBase] = []
var match_over: bool = false
var match_started: bool = false
var _match_intro_sequence_started: bool = false
var match_timer: float = 99.0
var timer_enabled: bool = false

var max_stocks: int = 3
var fighter_stocks: Dictionary = {}
var _fighter_colors: Dictionary = {}
var _fighter_char_ids: Dictionary = {}
var _fighter_roles: Dictionary = {}
var is_sudden_death: bool = false
var p1_won_campaign: bool = false
var campaign_advancing: bool = false

const CAMPAIGN_VICTORY_DURATION: float = 0.0
const CAMPAIGN_SKIP_LOCK_DURATION: float = 1.2
var _campaign_victory_timer: float = 0.0
var _campaign_victory_elapsed: float = 0.0
var _campaign_victory_title: String = ""
var _campaign_last_banner_sec: int = -1
var _campaign_victory_ready: bool = false
var _campaign_active_elapsed: float = 0.0
var _campaign_reward_recorded: bool = false
var _last_countdown_tick_sec: int = -1
var _boss_cutscene_paused: bool = false

func _ready() -> void:
	fighters.clear()
	_collect_valid_platforms()

	var players_data = GameManager.active_players
	if players_data.is_empty():
		players_data = [
			{"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": "aron"},
			{"player_id": 2, "device_type": "keyboard_arrows", "device_id": -1, "character": "om_hami"}
		]

	var assigned_positions: Array[Vector2] = []
	var preset_spawns = [p1_spawn_pos, p2_spawn_pos, p3_spawn_pos, p4_spawn_pos]
	var marker_spawns = _get_marker_spawns()

	for i in range(players_data.size()):
		var p_info = players_data[i]
		var char_key = p_info.get("character", "aron")
		if GameManager.game_mode == "training" and i == 1:
			char_key = "dummy"

		var scene_path = FIGHTER_SCENES.get(char_key, FIGHTER_SCENES["aron"])
		var scene: PackedScene = load(scene_path) if scene_path is String else scene_path
		if not scene:
			printerr("Failed to load fighter scene: ", scene_path)
			continue
		var fighter: FighterBase = scene.instantiate()
		fighter.player_id = p_info.get("player_id", i + 1)
		
		var spawn_pos: Vector2 = Vector2.ZERO
		if GameManager.game_mode in ["training", "tutorial"]:
			var main_plat = _get_main_platform()
			if not main_plat.is_empty():
				if i == 0:
					spawn_pos = Vector2(main_plat.left_x + main_plat.width * 0.35, main_plat.top_y - 50.0)
				else:
					spawn_pos = Vector2(main_plat.left_x + main_plat.width * 0.65, main_plat.top_y - 50.0)
			else:
				spawn_pos = get_random_platform_spawn_pos(assigned_positions, 50.0)
		elif i < marker_spawns.size() and marker_spawns[i] != Vector2.ZERO:
			# Prioritas utama: Visual Marker2D di viewport editor ($SpawnPoints)
			spawn_pos = marker_spawns[i]
		elif not randomize_spawns and i < preset_spawns.size() and preset_spawns[i] != Vector2.ZERO:
			# Prioritas kedua: Preset Vector2 di inspector
			spawn_pos = preset_spawns[i]
		else:
			# Fallback: Platform safe spawn acak
			spawn_pos = get_random_platform_spawn_pos(assigned_positions, 50.0)
		
		assigned_positions.append(spawn_pos)
		fighter.position = spawn_pos
		add_child(fighter)
		var practice_player := i == 0 and GameManager.game_mode in ["training", "tutorial"]
		if practice_player:
			# A pad may have disconnected while the arena loaded.
			GameManager.practice_controls.assign_player(p_info)
		fighter.set_device(p_info.get("device_type", "keyboard_wasd"), p_info.get("device_id", -1), str(p_info.get("difficulty", "")))
		if practice_player:
			GameManager.practice_controls.device_changed.connect(_sync_practice_input)
		if fighter.player_input is PlayerInput:
			pause_menu.before_resume.connect(fighter.player_input.update)
		fighter.input_enabled = false
		fighter.velocity = Vector2.ZERO
		fighters.append(fighter)

		var f_color: Color = p_info.get("color", HUD.PLAYER_COLORS[i % HUD.PLAYER_COLORS.size()])
		_fighter_colors[fighter.player_id] = f_color
		var tag_str: String = "P%d" % fighter.player_id
		if char_key == "the_first_fallen":
			tag_str = "BOSS"
		elif str(p_info.get("device_type", "")) == "ai_bot":
			tag_str = "COM" if GameManager.is_vs_com_mode() else "CPU"
		_fighter_char_ids[fighter.player_id] = str(char_key)
		_fighter_roles[fighter.player_id] = tag_str
		# DummyTarget already draws its name and live HP above its head.
		if char_key != "dummy":
			var overhead_tag := Node2D.new()
			overhead_tag.set_script(FighterOverheadTagScript)
			add_child(overhead_tag)
			overhead_tag.call("setup", fighter, tag_str, f_color)

		# Menghadap ke arah tengah arena
		if spawn_pos.x < 640.0:
			fighter.set_facing(1)
		else:
			fighter.set_facing(-1)

		# HUD slots come from the roster. The training dummy uses combat ID 0.
		var hud_slot: int = p_info.get("player_id", i + 1)
		fighter.hp_changed.connect(func(cur, max_hp): _on_fighter_hp_changed(hud_slot, cur, max_hp))
		fighter.died.connect(func(cause): _on_fighter_died(fighter, cause))
		if char_key != "dummy":
			if not _fighter_effects:
				_fighter_effects = FighterEffects.new()
				_fighter_effects.name = "FighterEffects"
				add_child(_fighter_effects)
				move_child(_fighter_effects, hud.get_index())
			_fighter_effects.track(fighter, char_key)
		if "attack_hitbox" in fighter and fighter.attack_hitbox:
			fighter.attack_hitbox.hit_landed.connect(_on_hit_landed.bind(fighter))

	if fighters.size() > 0: p1 = fighters[0]
	if fighters.size() > 1: p2 = fighters[1]
	if GameManager.game_mode == "training":
		pause_menu.training_reset_positions.connect(_reset_training_positions.bind(assigned_positions))
		pause_menu.training_reset_hp.connect(_reset_training_hp)
		if p2 is DummyTarget:
			p2.opponent = p1
			pause_menu.training_behavior_changed.connect(p2.set_behavior)
		if p1 and p2:
			var stats := preload("res://src/core/TrainingStatistics.gd").new()
			stats.name = "TrainingStatistics"
			add_child(stats)
			stats.watch(p1, p2)
			pause_menu.training_reset_statistics.connect(stats.reset_statistics)
			var panel := preload("res://src/ui/TrainingStatsPanel.gd").new()
			panel.name = "TrainingStatsPanel"
			hud.add_child(panel)
			panel.bind(stats)

	# Inisialisasi stok nyawa per fighter
	max_stocks = GameManager.round_stocks
	for f in fighters:
		fighter_stocks[f.player_id] = max_stocks

	# Setup Camera
	var cam = get_node_or_null("Camera2D")
	if cam:
		cam.stage_center = Vector2(640, 360)
		cam.targets.clear()
		for f in fighters:
			cam.add_target(f)

	# Connect Death Zone
	if death_zone:
		death_zone.entity_fallen.connect(_on_entity_fallen)

	# Setup HUD
	hud.setup_multiplayer(fighters, players_data)

	# Setup Round Timer
	if GameManager.game_mode in ["training", "tutorial"] or GameManager.round_time_limit <= 0:
		timer_enabled = false
		hud.update_timer(-1)
	else:
		match_timer = float(GameManager.round_time_limit)
		timer_enabled = true
		hud.update_timer(int(match_timer))

	# Match intro banner & 2-second freeze
	var mode_text = ""
	if GameManager.game_mode == "campaign":
		var cur_stage = GameManager.campaign_stage_index
		var is_boss_round: bool = (cur_stage >= GameManager.CAMPAIGN_TOTAL_STAGES or GameManager.p2_character == "the_first_fallen")
		if hud and hud.has_method("setup_campaign_star_hud"):
			hud.setup_campaign_star_hud(is_boss_round)
		if cur_stage < GameManager.CAMPAIGN_TOTAL_STAGES:
			mode_text = "SOUL TRIAL - ROUND %d/%d (%s)" % [cur_stage, GameManager.CAMPAIGN_TOTAL_STAGES, GameManager.p2_character.to_upper()]
		else:
			mode_text = "FINAL TRIAL - THE FIRST FALLEN!"
	else:
		if hud and hud.has_method("hide_campaign_star_hud"):
			hud.hide_campaign_star_hud()
		if GameManager.game_mode == "pvp":
			if GameManager.is_vs_com_mode():
				mode_text = "PLAYER VS COM (%s)" % GameManager.get_difficulty_display_name()
			else:
				mode_text = "%d PLAYERS BATTLE!" % fighters.size()
		elif GameManager.game_mode == "tutorial":
			mode_text = "Guided Tutorial"
		else:
			mode_text = "Training Mode"

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_stage_bgm(_resolve_stage_id(), 0.5)

	_on_stage_ready()
	if GameManager.game_mode == "tutorial":
		_setup_tutorial_mode()
	else:
		_start_match_intro_sequence(mode_text)

## Virtual method: Dapat di-override map turunan untuk inisialisasi visual/gimmick khusus.
func _on_stage_ready() -> void:
	pass

## Virtual method: Dapat di-override map turunan untuk mengembalikan id stage uniknya.
func _get_stage_id() -> String:
	return _resolve_stage_id()

func _resolve_stage_id() -> String:
	for stage_key in GameManager.STAGES:
		if GameManager.STAGES[stage_key] == scene_file_path:
			return stage_key
	return GameManager.selected_stage

func _get_marker_spawns() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var sp_node = get_node_or_null("SpawnPoints")
	if sp_node:
		for marker_name in ["P1Spawn", "P2Spawn", "P3Spawn", "P4Spawn"]:
			var m = sp_node.get_node_or_null(marker_name)
			if m is Marker2D or m is Node2D:
				result.append(m.global_position)
			else:
				result.append(Vector2.ZERO)
	return result

func _start_match_intro_sequence(mode_text: String) -> void:
	if _match_intro_sequence_started:
		return
	_match_intro_sequence_started = true
	match_started = false

	# Ensure all fighters are frozen
	for f in fighters:
		if is_instance_valid(f):
			f.input_enabled = false
			f.velocity.x = 0.0

	# MATCH START cue and banner.
	hud.show_banner(tr("ANN_MATCH_START"), mode_text)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("match_start", 0.0, -2.5)

	await get_tree().create_timer(1.15, false).timeout
	if match_over or not is_inside_tree():
		return

	# READY cue and announcer are deliberately started together.
	hud.show_banner("READY", "")
	if am:
		am.play_sfx("match_ready", 0.0, -8.0)
		am.play_sfx("voice_ready", 0.0, 1.0)
	await get_tree().create_timer(0.82, false).timeout
	if match_over or not is_inside_tree():
		return

	# Keep each countdown number visible longer than the short tick sample.
	for countdown_number in [3, 2, 1]:
		hud.show_banner(str(countdown_number), "")
		if am:
			am.play_sfx("match_countdown_tick", 0.0, -2.0)
		await get_tree().create_timer(0.55, false).timeout
		if match_over or not is_inside_tree():
			return

	# FIGHT is the existing point where fighters become controllable.
	for f in fighters:
		if is_instance_valid(f):
			f.input_enabled = true

	match_started = true

	# Flash FIGHT! banner briefly
	hud.show_banner(tr("ANN_FIGHT"), "")
	if am:
		am.play_sfx("fight", 0.0, -4.5)
		am.play_sfx("voice_fight", 0.0, 1.0)
	await get_tree().create_timer(1.0, false).timeout
	if not match_over and is_inside_tree():
		hud.hide_banner()
	_on_match_intro_finished()

## Virtual method: Dipanggil saat jeda intro selesai dan pertarungan dimulai.
func _on_match_intro_finished() -> void:
	pass

func _process(delta: float) -> void:
	if match_over or _boss_cutscene_paused or not match_started:
		return

	if GameManager.game_mode == "campaign":
		_campaign_active_elapsed += delta
		if hud and hud.has_method("update_campaign_star_timer"):
			var is_boss_round: bool = (GameManager.campaign_stage_index >= GameManager.CAMPAIGN_TOTAL_STAGES or GameManager.p2_character == "the_first_fallen")
			hud.update_campaign_star_timer(match_timer, _campaign_active_elapsed, is_boss_round, is_sudden_death)

	if not timer_enabled:
		return

	match_timer -= delta
	var display_sec: int = max(0, int(ceil(match_timer)))
	hud.update_timer(display_sec)
	if display_sec > 0 and display_sec <= 10 and display_sec != _last_countdown_tick_sec:
		_last_countdown_tick_sec = display_sec
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("timer_tick")

	if match_timer <= 0.0:
		_on_time_over()

func _physics_process(delta: float) -> void:
	_on_stage_physics_process(delta)

## Virtual method: Dapat di-override map turunan untuk animasi hazard, conveyor, dll.
func _on_stage_physics_process(_delta: float) -> void:
	pass

func _on_time_over() -> void:
	if match_over or is_sudden_death:
		return

	# Cek sisa stock pemain yang masih bertahan
	var alive_fighters: Array[FighterBase] = []
	for f in fighters:
		if is_instance_valid(f) and fighter_stocks.get(f.player_id, 0) > 0:
			alive_fighters.append(f)

	if alive_fighters.size() == 0:
		_end_match("DRAW GAME!", "TIME OVER! Press [R] to Rematch")
		return

	# Cari petarung dengan sisa stock tertinggi
	var best_stock: int = -1
	var top_fighters: Array[FighterBase] = []
	for f in alive_fighters:
		var st = fighter_stocks.get(f.player_id, 0)
		if st > best_stock:
			best_stock = st
			top_fighters = [f]
		elif st == best_stock:
			top_fighters.append(f)

	if top_fighters.size() == 1:
		# Pemenang mutlak dengan stock terbanyak
		var winner = top_fighters[0]
		if GameManager.game_mode == "campaign":
			if winner.player_id == 1:
				p1_won_campaign = true
				var cur_st = GameManager.campaign_stage_index
				if cur_st < GameManager.CAMPAIGN_TOTAL_STAGES:
					_end_match("[ ROUND %d CLEARED! ]" % cur_st, "TIME OVER - SOULS ADVANTAGE! ADVANCING TO ROUND %d/%d..." % [cur_st + 1, GameManager.CAMPAIGN_TOTAL_STAGES], winner, "TIME_OVER")
				else:
					_end_match("THE FIRST FALLEN HAS FALLEN!", "CONGRATULATIONS! THE ANCIENT THRONE IS YOURS!", winner, "TIME_OVER")
			else:
				p1_won_campaign = false
				_end_match("TRIAL FAILED!", "TIME OVER - DEFEATED IN STAGE %d" % GameManager.campaign_stage_index, winner, "TIME_OVER")
		else:
			var time_win_title := ("COM (%s) WINS!" % winner.fighter_name.to_upper()) if (GameManager.is_vs_com_mode() and winner.ai_controller != null) else ("PLAYER %d (%s) WINS!" % [winner.player_id, winner.fighter_name.to_upper()])
			_end_match(time_win_title, "TIME OVER - HIGHEST SOUL STOCKS! Press [R] to Rematch", winner, "TIME_OVER")
	else:
		# Stock sama -> Masuk ke SUDDEN DEATH!
		_trigger_sudden_death()

func _trigger_sudden_death() -> void:
	is_sudden_death = true
	timer_enabled = false
	hud.update_timer(-1) # Displays ∞
	
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("sudden_death")
	
	hud.show_banner(tr("ANN_SUDDEN_DEATH"), tr("ANN_LAST_STAND"))
	
	# Reset stock petarung yang bertahan menjadi 1 dan HP menjadi kritis (30.0 / 1-hit kill threshold)
	for f in fighters:
		if is_instance_valid(f) and fighter_stocks.get(f.player_id, 0) > 0:
			fighter_stocks[f.player_id] = 1
			f.current_hp = 30.0
			f.hp_changed.emit(f.current_hp, f.max_hp)
			hud.update_fighter_stocks(f.player_id, 1, 1)

	var cam = get_node_or_null("Camera2D")
	if cam and cam.has_method("request_event_shake"):
		cam.request_event_shake(16.0, 0.12)

func _reset_training_hp() -> void:
	for fighter: FighterBase in fighters:
		# A pending KO already restores full HP through the normal respawn.
		if fighter.current_state == FighterBase.State.DEAD or fighter.current_hp == fighter.max_hp:
			continue
		fighter.current_hp = fighter.max_hp
		fighter.hp_changed.emit(fighter.current_hp, fighter.max_hp)

func _reset_training_positions(spawns: Array[Vector2]) -> void:
	if match_over:
		get_tree().reload_current_scene()
		return
	for i in fighters.size():
		var fighter: FighterBase = fighters[i]
		if fighter.current_state == FighterBase.State.DEAD:
			continue
		fighter.position = spawns[i]
		fighter.velocity = Vector2.ZERO
		fighter.set_facing(1 if spawns[i].x < 640.0 else -1)

func _sync_practice_input() -> void:
	if not is_inside_tree() or not is_instance_valid(p1) or GameManager.game_mode not in ["training", "tutorial"]:
		return
	var controls := GameManager.practice_controls
	controls.assign_player(GameManager.active_players[0])
	var reader: PlayerInput = p1.player_input
	reader.joypad_id = controls.joypad_id
	reader.device_type = PlayerInput.DeviceType.JOYPAD if reader.joypad_id >= 0 else PlayerInput.DeviceType.KEYBOARD_WASD

func _input(event: InputEvent) -> void:
	if match_over and GameManager.game_mode == "campaign":
		if p1_won_campaign:
			# Handled by MatchResultOverlay once visible; fallback only if overlay is unavailable
			if _result_overlay and is_instance_valid(_result_overlay):
				return
			if not _campaign_victory_ready or _campaign_victory_elapsed < CAMPAIGN_SKIP_LOCK_DURATION:
				return
			if _is_campaign_confirm_event(event):
				get_viewport().set_input_as_handled()
				_advance_campaign_from_victory()
				return
		else:
			# Campaign defeat inputs are handled exclusively by CampaignDefeatOverlay (2s lock + leave confirm)
			return

func _on_fighter_hp_changed(p_id: int, cur: float, max_hp: float) -> void:
	hud.update_fighter_hp(p_id, cur, max_hp)

func _on_p1_hp_changed(cur: float, max_hp: float) -> void:
	hud.update_fighter_hp(1, cur, max_hp)

func _on_p2_hp_changed(cur: float, max_hp: float) -> void:
	hud.update_fighter_hp(2, cur, max_hp)

func _on_hit_landed(target: Node2D, data: CombatData, attacker: FighterBase) -> void:
	if not is_instance_valid(target) or not is_instance_valid(attacker):
		return
	if target is FighterBase and target.current_state == FighterBase.State.DEAD:
		return
	if 'is_invulnerable' in target and target.is_invulnerable:
		return
	var target_hurtbox := target.get_node_or_null('Hurtbox')
	if target_hurtbox and target_hurtbox.is_invulnerable:
		return
	if GameManager.game_mode != "training":
		hud.register_hit()
	match_hit_landed.emit(target, data, attacker)

	var impact_position := _get_hit_impact_position(attacker, target)
	var attack_direction: Vector2 = data.knockback_direction
	if absf(attack_direction.x) < 0.2:
		attack_direction.x = float(attacker.facing_direction)
	attack_direction = attack_direction.normalized()

	# Existing attacks have no explicit light/heavy/special metadata. Use their
	# existing impact values for visual intensity only; gameplay data is untouched.
	var strong_impact := data.hitstop_duration >= 0.1 or data.damage >= 18.0 or data.base_knockback >= 500.0
	if strong_impact:
		var camera := get_node_or_null("Camera2D")
		if camera and camera.has_method("request_hit_shake"):
			camera.request_hit_shake(3.5, 0.12)

	if get_tree().get_nodes_in_group("hit_impact_effect").size() >= 12:
		return
	var attacker_col: Color = _fighter_colors.get(attacker.player_id, Color(1.0, 0.78, 0.31))
	var target_blocking: bool = target is FighterBase and target.current_state == FighterBase.State.BLOCK
	if not target_blocking and _fighter_effects:
		var combo_step_val: int = int(attacker.get("combo_step")) if "combo_step" in attacker else 1
		if _fighter_effects.impact(attacker, impact_position, combo_step_val, attack_direction):
			return
	var effect := Node2D.new()
	effect.set_script(HitImpactEffectScript)
	add_child(effect)
	effect.call("setup", impact_position, attack_direction, strong_impact, attacker_col, target_blocking)

func _get_hit_impact_position(attacker: FighterBase, target: Node2D) -> Vector2:
	var attack_shape := attacker.attack_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var hurtbox := target.get_node_or_null("Hurtbox") as Area2D
	var hurt_shape := hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D if hurtbox else null
	if attack_shape and attack_shape.shape and hurt_shape and hurt_shape.shape:
		var attack_rect := _get_shape_world_rect(attack_shape)
		var hurt_rect := _get_shape_world_rect(hurt_shape)
		var overlap_rect := attack_rect.intersection(hurt_rect)
		if overlap_rect.has_area():
			return overlap_rect.get_center()
	if attack_shape:
		return (attack_shape.global_position + (hurt_shape.global_position if hurt_shape else target.global_position)) * 0.5
	return (attacker.global_position + target.global_position) * 0.5

func _get_shape_world_rect(shape_node: CollisionShape2D) -> Rect2:
	var local_rect := shape_node.shape.get_rect()
	var corners := [local_rect.position, Vector2(local_rect.end.x, local_rect.position.y), local_rect.end, Vector2(local_rect.position.x, local_rect.end.y)]
	var first: Vector2 = shape_node.to_global(corners[0])
	var min_x := first.x
	var max_x := first.x
	var min_y := first.y
	var max_y := first.y
	for index in range(1, corners.size()):
		var point: Vector2 = shape_node.to_global(corners[index])
		min_x = minf(min_x, point.x)
		max_x = maxf(max_x, point.x)
		min_y = minf(min_y, point.y)
		max_y = maxf(max_y, point.y)
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))

func _on_entity_fallen(entity: Node2D) -> void:
	if match_over:
		return
	if entity is FighterBase and entity.current_state != FighterBase.State.DEAD:
		entity.trigger_ring_out()

func _on_fighter_died(victim: FighterBase, cause: String) -> void:
	if match_over:
		return

	if GameManager.game_mode in ["tutorial", "training"]:
		var hud_slot: int = 2 if victim is DummyTarget else victim.player_id
		fighter_stocks[victim.player_id] = max_stocks
		hud.update_fighter_stocks(hud_slot, max_stocks, max_stocks)
		await get_tree().create_timer(0.45, false).timeout
		if not match_over and is_instance_valid(victim):
			if victim is DummyTarget and victim.has_method("respawn"):
				victim.respawn()
			else:
				_respawn_tutorial_fighter(victim)
		return

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ko_blast", 0.05)

	var p_id = victim.player_id
	var current_st = fighter_stocks.get(p_id, 1)

	if current_st > 1:
		current_st -= 1
		fighter_stocks[p_id] = current_st
		hud.update_fighter_stocks(p_id, current_st, max_stocks)
		
		# Wait longer on KO so the 0.64s death collapse finishes visibly before respawning
		var respawn_delay: float = 0.95 if cause == "KO" else 0.6
		await get_tree().create_timer(respawn_delay, false).timeout
		if not match_over and is_instance_valid(victim):
			_respawn_fighter(victim)
	else:
		fighter_stocks[p_id] = 0
		hud.update_fighter_stocks(p_id, 0, max_stocks)
		
		# Cek petarung yang masih memiliki stock tersisa
		var survivors: Array[FighterBase] = []
		for f in fighters:
			if is_instance_valid(f) and fighter_stocks.get(f.player_id, 0) > 0:
				survivors.append(f)

		if survivors.size() <= 1:
			match_over = true
			if survivors.size() == 1:
				var winner = survivors[0]
				if GameManager.game_mode == "campaign":
					if winner.player_id == 1:
						p1_won_campaign = true
						var cur_st = GameManager.campaign_stage_index
						if cur_st < GameManager.CAMPAIGN_TOTAL_STAGES:
							_end_match("[ STAGE %d CLEARED! ]" % cur_st, "CLAIMANT DEFEATED! ADVANCING TO TRIAL %d/6... [PRESS ATTACK / SPACE]" % (cur_st + 1), winner, cause)
						else:
							_end_match("THE FIRST FALLEN HAS FALLEN!", "CONGRATULATIONS! THE ANCIENT THRONE IS YOURS!", winner, cause)
					else:
						p1_won_campaign = false
						_end_match("TRIAL FAILED!", "DEFEATED IN STAGE %d" % GameManager.campaign_stage_index, winner, cause)
				else:
					var win_sub = "SUDDEN DEATH VICTORY! Press [R] to Rematch" if is_sudden_death else "SOUL SURVIVAL CHAMPION! Press [R] to Rematch"
					var ko_win_title := ("COM (%s) WINS!" % winner.fighter_name.to_upper()) if (GameManager.is_vs_com_mode() and winner.ai_controller != null) else ("PLAYER %d (%s) WINS!" % [winner.player_id, winner.fighter_name.to_upper()])
					_end_match(ko_win_title, win_sub, winner, cause)
			else:
				if GameManager.game_mode == "campaign":
					p1_won_campaign = false
					_end_match("TRIAL FAILED!", "DRAW - SOULS EXTINGUISHED")
				else:
					_end_match("DRAW GAME!", "ALL SOULS EXTINGUISHED! Press [R] to Rematch")

func _respawn_fighter(victim: FighterBase) -> void:
	if not is_instance_valid(victim) or match_over:
		return
	
	# Kumpulkan posisi petarung lain yang masih hidup agar tidak respawn tepat di atas lawan
	var avoid_positions: Array[Vector2] = []
	for f in fighters:
		if is_instance_valid(f) and f != victim and f.current_state != FighterBase.State.DEAD:
			avoid_positions.append(f.global_position)
	
	var spawn_pos: Vector2 = get_random_platform_spawn_pos(avoid_positions, 80.0)
	victim.respawn_to(spawn_pos)
	
	if spawn_pos.x < 640.0:
		victim.set_facing(1)
	else:
		victim.set_facing(-1)
		
	victim.grant_spawn_invulnerability(1.5)

func _setup_tutorial_mode() -> void:
	match_started = true
	if p2 and "ai_controller" in p2 and p2.ai_controller:
		p2.ai_controller.tutorial_mode = true
		p2.ai_controller.tutorial_behavior = "idle"
	var overlay_script: GDScript = load("res://src/ui/TutorialOverlay.gd")
	if overlay_script:
		var overlay: CanvasLayer = overlay_script.new()
		add_child(overlay)
		if overlay.has_method("setup"):
			overlay.call("setup", self, p1, p2)

func _respawn_tutorial_fighter(victim: FighterBase) -> void:
	if not is_instance_valid(victim):
		return
	var main_plat: Dictionary = _get_main_platform()
	var spawn_pos: Vector2 = Vector2(500.0 if victim.player_id == 1 else 780.0, 340.0)
	if not main_plat.is_empty():
		var ratio: float = 0.35 if victim.player_id == 1 else 0.65
		spawn_pos = Vector2(main_plat.left_x + main_plat.width * ratio, main_plat.top_y - 60.0)
	victim.respawn_to(spawn_pos)
	victim.set_facing(1 if spawn_pos.x < 640.0 else -1)
	victim.grant_spawn_invulnerability(1.0)

# --- Dynamic Platform Detection & Randomized Safe Spawning ---

func _collect_valid_platforms() -> void:
	valid_platforms.clear()
	for child in get_children():
		_scan_node_for_platforms(child)
	
	# Fallback aman jika stage tidak memiliki StaticBody2D
	if valid_platforms.is_empty():
		valid_platforms.append({
			"name": "FallbackPlatform",
			"left_x": 300.0,
			"right_x": 980.0,
			"safe_left": 360.0,
			"safe_right": 920.0,
			"top_y": 480.0,
			"width": 680.0,
			"is_main": true
		})

func _scan_node_for_platforms(node: Node) -> void:
	# Abaikan DeathZone dan Area2D
	if node is DeathZone or "Death" in node.name or node is Area2D:
		return
	
	if node is StaticBody2D:
		for c in node.get_children():
			if c is CollisionShape2D and not c.disabled and c.shape is RectangleShape2D:
				var rect_shape: RectangleShape2D = c.shape as RectangleShape2D
				var scale_factor: Vector2 = c.global_scale.abs() if c.is_inside_tree() else Vector2.ONE
				var half_size: Vector2 = rect_shape.size * 0.5 * scale_factor
				var center: Vector2 = c.global_position if c.is_inside_tree() else (node.position + c.position)
				var left_x: float = center.x - half_size.x
				var right_x: float = center.x + half_size.x
				var top_y: float = center.y - half_size.y
				var width: float = right_x - left_x
				
				# Hanya platform yang berada di atas abyss/deathzone (top_y < 700) dan cukup lebar (>= 70px)
				if width >= 70.0 and top_y < 700.0:
					var margin: float = clamp(width * 0.18, 30.0, 60.0)
					var safe_left: float = left_x + margin
					var safe_right: float = right_x - margin
					if safe_right > safe_left:
						var is_main: bool = ("Main" in node.name or "Floor" in node.name or "Island" in node.name or "Pedestal" in node.name or "Altar" in node.name or width >= 400.0)
						valid_platforms.append({
							"name": node.name,
							"left_x": left_x,
							"right_x": right_x,
							"safe_left": safe_left,
							"safe_right": safe_right,
							"top_y": top_y,
							"width": width,
							"is_main": is_main
						})
	
	# Scan recursively jika ada nested grouping
	for sub in node.get_children():
		if not (sub is StaticBody2D):
			_scan_node_for_platforms(sub)

func _get_main_platform() -> Dictionary:
	if valid_platforms.is_empty():
		_collect_valid_platforms()
	for p in valid_platforms:
		if p.get("is_main", false):
			return p
	if not valid_platforms.is_empty():
		return valid_platforms[0]
	return {}

func get_random_platform_spawn_pos(avoid_positions: Array = [], airborne_height: float = 70.0) -> Vector2:
	if valid_platforms.is_empty():
		_collect_valid_platforms()
	
	if valid_platforms.is_empty():
		return Vector2(640, 360)
	
	# Hitung total bobot berdasarkan lebar platform
	var total_weight: float = 0.0
	for p in valid_platforms:
		var w: float = p.width * (1.8 if p.is_main else 1.0)
		total_weight += w
	
	var best_pos: Vector2 = Vector2.ZERO
	var best_dist: float = -1.0
	
	# Cari kandidat posisi terbaik dengan jarak yang cukup dari avoid_positions
	for attempt in range(16):
		var r_weight: float = randf_range(0.0, total_weight)
		var chosen_plat: Dictionary = valid_platforms[0]
		var cum: float = 0.0
		for p in valid_platforms:
			var w: float = p.width * (1.8 if p.is_main else 1.0)
			cum += w
			if r_weight <= cum:
				chosen_plat = p
				break
		
		var spawn_x: float = randf_range(chosen_plat.safe_left, chosen_plat.safe_right)
		var spawn_y: float = chosen_plat.top_y - airborne_height
		var candidate: Vector2 = Vector2(spawn_x, spawn_y)
		
		if avoid_positions.is_empty():
			return candidate
		
		var min_dist: float = 99999.0
		for other in avoid_positions:
			var d: float = candidate.distance_to(other)
			if d < min_dist:
				min_dist = d
		
		if min_dist > best_dist:
			best_dist = min_dist
			best_pos = candidate
		
		if min_dist >= 140.0:
			return candidate
	
	if best_pos != Vector2.ZERO:
		return best_pos
	
	var p0 = valid_platforms[0]
	return Vector2(randf_range(p0.safe_left, p0.safe_right), p0.top_y - airborne_height)

func _end_match(title: String, subtitle: String, winner: FighterBase = null, end_cause: String = "") -> void:
	if GameManager.game_mode in ["training", "tutorial"]:
		return
	match_over = true
	timer_enabled = false
	_campaign_victory_ready = false

	# Disable fighter movement after win so characters can't move unless pressing R or pausing
	for f in fighters:
		if is_instance_valid(f):
			f.input_enabled = false
			if f.current_state != FighterBase.State.DEAD:
				f.velocity.x = 0.0
				if f.is_on_floor():
					f.change_state(FighterBase.State.IDLE)

	if is_instance_valid(winner) and winner.current_state != FighterBase.State.DEAD:
		_run_winner_victory_sequence(winner, title, subtitle, end_cause)
		return

	var am := get_node_or_null("/root/AudioManager")
	if am and not title.contains("DRAW"):
		am.play_sfx("defeat")
	_present_post_match_result(title, subtitle, winner, end_cause if not end_cause.is_empty() else "DRAW")

func _run_winner_victory_sequence(winner: FighterBase, title: String, subtitle: String, end_cause: String) -> void:
	var ko_beat: float = 0.45 if end_cause == "KO" else 0.15
	await get_tree().create_timer(ko_beat, false).timeout
	if not is_inside_tree() or not is_instance_valid(winner):
		return

	# Let an airborne winner land cleanly before locking the zoom & pose
	var air_wait: float = 0.0
	while air_wait < 0.45 and is_instance_valid(winner) and not winner.is_on_floor():
		winner.velocity.x = 0.0
		await get_tree().create_timer(0.05, false).timeout
		air_wait += 0.05
		if not is_inside_tree():
			return

	if not is_instance_valid(winner):
		return
	winner.velocity.x = 0.0

	# Zoom camera in on the winner first
	var cam := get_node_or_null("Camera2D")
	if cam and cam.has_method("focus_on_winner"):
		var y_off: float = -76.0 if winner is TheFirstFallen else -52.0
		var z_val: float = 1.65 if winner is TheFirstFallen else 1.95
		cam.focus_on_winner(winner, z_val, y_off)
		await cam.winner_zoom_finished
	else:
		await get_tree().create_timer(0.5, false).timeout

	if not is_inside_tree() or not is_instance_valid(winner):
		return

	# Play the winner's victory pose AFTER the camera finishes zooming in
	winner.play_victory_pose()

	var is_victory: bool = false
	if GameManager.game_mode == "campaign":
		is_victory = p1_won_campaign
	elif GameManager.is_vs_com_mode():
		is_victory = not title.contains("DRAW") and (winner == null or winner.ai_controller == null)
	else:
		is_victory = not title.contains("DRAW")

	var am := get_node_or_null("/root/AudioManager")
	if am:
		if is_victory:
			am.play_sfx("victory")
		elif not title.contains("DRAW"):
			am.play_sfx("defeat")

	# Brief beat so the victory pose registers clearly before the result screen opens
	await get_tree().create_timer(0.22, false).timeout
	if not is_inside_tree():
		return

	_present_post_match_result(title, subtitle, winner, end_cause)

func _present_post_match_result(title: String, subtitle: String, winner: FighterBase, end_cause: String) -> void:
	if GameManager.game_mode in ["training", "tutorial"]:
		return
	if hud:
		hud.hide_banner()
	if pause_menu:
		pause_menu.set_process_input(false)

	var ctx := _build_match_result_context(title, subtitle, winner, end_cause)

	if GameManager.game_mode == "campaign":
		if p1_won_campaign:
			_campaign_victory_title = title
			_campaign_victory_elapsed = 0.0
			_campaign_victory_timer = CAMPAIGN_VICTORY_DURATION
			_campaign_last_banner_sec = -1
			_campaign_victory_ready = true
			_open_match_result_overlay().open_campaign_victory(ctx, CAMPAIGN_VICTORY_DURATION, CAMPAIGN_SKIP_LOCK_DURATION)
		else:
			_open_campaign_defeat_overlay(ctx)
	else:
		_open_match_result_overlay().open_versus_result(ctx)

func _resolve_fighter_showcase_id(fighter: FighterBase, fallback_id: String = "aron") -> String:
	if is_instance_valid(fighter):
		if fighter is TheFirstFallen and fighter.phase_transformed:
			return "the_first_fallen_p2"
		var mapped: String = str(_fighter_char_ids.get(fighter.player_id, ""))
		if not mapped.is_empty():
			return mapped
	return fallback_id

func _build_match_result_context(title: String, _subtitle: String, winner: FighterBase, end_cause: String) -> Dictionary:
	var id_loc := MatchResultViewScript.is_id_locale()
	var stage_key := _resolve_stage_id()
	var lm := get_node_or_null("/root/LocalizationManager")
	var stage_display: String = str(lm.call("get_stage_name", stage_key)) if (lm and lm.has_method("get_stage_name")) else stage_key.replace("_", " ").to_upper()
	var timer_str := "∞"
	if GameManager.round_time_limit > 0 and not is_sudden_death:
		timer_str = "%ds" % maxi(0, int(ceil(match_timer)))

	var combatants: Array[Dictionary] = []
	for f in fighters:
		if not is_instance_valid(f):
			continue
		var pid: int = f.player_id
		var cid: String = _resolve_fighter_showcase_id(f, "aron")
		var rtag: String = str(_fighter_roles.get(pid, "P%d" % pid))
		var col: Color = _fighter_colors.get(pid, Color(0.2, 0.85, 1.0))
		var rem_st: int = maxi(0, int(fighter_stocks.get(pid, 0)))
		var hp_pct: float = 0.0 if (rem_st <= 0 or f.max_hp <= 0.0) else clampf((f.current_hp / f.max_hp) * 100.0, 0.0, 100.0)
		var is_win: bool = (is_instance_valid(winner) and f == winner and not title.contains("DRAW"))
		combatants.append({
			"player_id": pid,
			"char_id": cid,
			"name": f.fighter_name,
			"role_tag": rtag,
			"color": col,
			"stocks": rem_st,
			"hp_percent": hp_pct,
			"is_winner": is_win
		})

	var is_draw: bool = (not is_instance_valid(winner) or title.contains("DRAW"))
	var ctx: Dictionary = {
		"end_cause": end_cause if not end_cause.is_empty() else ("DRAW" if is_draw else "KO"),
		"is_sudden_death": is_sudden_death,
		"timer_text": timer_str,
		"stage_name": stage_display,
		"max_stocks": max_stocks,
		"combatants": combatants,
		"campaign_stage_index": GameManager.campaign_stage_index,
		"campaign_total_stages": GameManager.CAMPAIGN_TOTAL_STAGES
	}

	if GameManager.game_mode == "campaign":
		var cur_st: int = maxi(1, GameManager.campaign_stage_index)
		var is_final: bool = (cur_st >= GameManager.CAMPAIGN_TOTAL_STAGES or GameManager.p2_character == "the_first_fallen")
		var opp_id: String = _resolve_fighter_showcase_id(p2, GameManager.p2_character)
		var opp_name: String = MatchResultViewScript.get_char_display_name(opp_id)
		if p1_won_campaign:
			var hero_id := _resolve_fighter_showcase_id(winner if is_instance_valid(winner) else p1, GameManager.p1_character)
			ctx["theme_mode"] = "victory"
			ctx["headline"] = "VICTORY"
			ctx["eyebrow"] = ("BABAK AKHIR  •  TAKHTA DITAKLUKKAN" if id_loc else "FINAL TRIAL  •  THRONE CONQUERED") if is_final else (("TANTANGAN SOUL  •  BABAK %d / %d SELESAI" if id_loc else "SOUL TRIAL  •  STAGE %d / %d CLEARED") % [cur_st, GameManager.CAMPAIGN_TOTAL_STAGES])
			ctx["featured_char_id"] = hero_id
			ctx["featured_name"] = winner.fighter_name if is_instance_valid(winner) else hero_id
			ctx["featured_ribbon"] = "★  PENAKLUK SOUL  •  PLAYER 1" if id_loc else "★  SOUL CHAMPION  •  PLAYER 1"
			ctx["featured_accent"] = Color(0.96, 0.76, 0.26)
			ctx["verdict_title"] = ("THE FIRST FALLEN TELAH TUMBANG!" if id_loc else "THE FIRST FALLEN HAS FALLEN!") if is_final else (("BABAK %d SELESAI!" if id_loc else "STAGE %d CLEARED!") % cur_st)
			ctx["verdict_subtitle"] = ("TAKHTA PURBA KINI MILIKMU" if id_loc else "THE ANCIENT THRONE IS YOURS") if is_final else (("LAWAN %s DIKALAHKAN" if id_loc else "%s DEFEATED IN SOUL TRIAL") % opp_name)
		else:
			var fallen_id := _resolve_fighter_showcase_id(p1, GameManager.p1_character)
			ctx["theme_mode"] = "defeat"
			ctx["headline"] = "DEFEAT"
			ctx["eyebrow"] = ("BABAK AKHIR  •  GUGUR DI HADAPAN TAKHTA" if id_loc else "FINAL TRIAL  •  FALLEN BEFORE THE THRONE") if is_final else (("TANTANGAN SOUL  •  BABAK %d / %d GAGAL" if id_loc else "SOUL TRIAL  •  STAGE %d / %d FAILED") % [cur_st, GameManager.CAMPAIGN_TOTAL_STAGES])
			ctx["featured_char_id"] = fallen_id
			ctx["featured_name"] = p1.fighter_name if is_instance_valid(p1) else fallen_id
			ctx["featured_ribbon"] = "—  PENANTANG GUGUR  •  PLAYER 1  —" if id_loc else "—  FALLEN CHALLENGER  •  PLAYER 1  —"
			ctx["featured_accent"] = Color(0.86, 0.18, 0.24)
			ctx["verdict_title"] = "TANTANGAN GAGAL!" if id_loc else "TRIAL FAILED!"
			ctx["verdict_subtitle"] = ("SELURUH SOUL PADAM" if id_loc else "ALL SOULS EXTINGUISHED") if is_draw else (("DIKALAHKAN OLEH %s" if id_loc else "DEFEATED BY %s") % opp_name)

		if not _campaign_reward_recorded:
			_campaign_reward_recorded = true
			var sm := get_node_or_null("/root/SaveManager")
			var reward: Dictionary = {}
			if p1_won_campaign:
				var earned_stars: int = CampaignProgressionDataScript.evaluate_round_stars(cur_st, match_timer, _campaign_active_elapsed, is_sudden_death)
				if sm and sm.has_method("record_campaign_round_result"):
					reward = sm.record_campaign_round_result(GameManager.p1_character, cur_st, true, earned_stars, _campaign_active_elapsed)
			else:
				if sm and sm.has_method("record_campaign_round_result"):
					reward = sm.record_campaign_round_result(GameManager.p1_character, cur_st, false, 0, _campaign_active_elapsed)
			GameManager.campaign_last_match_reward = reward

		var cached_reward: Dictionary = GameManager.campaign_last_match_reward
		if p1_won_campaign:
			ctx["campaign_stars"] = int(cached_reward.get("stars_earned", 1))
			ctx["campaign_prev_best_stars"] = int(cached_reward.get("prev_best_stars", 0))
			ctx["campaign_new_best"] = bool(cached_reward.get("new_best", false))
			ctx["campaign_elapsed_sec"] = _campaign_active_elapsed
			ctx["campaign_newly_unlocked_heroes"] = cached_reward.get("newly_unlocked_heroes", [])
		ctx["campaign_coins_awarded"] = int(cached_reward.get("coins_awarded", 0 if p1_won_campaign else 15))
		ctx["campaign_total_stars"] = int(cached_reward.get("total_stars", 0))
		ctx["campaign_soul_coins"] = int(cached_reward.get("soul_coins", 0))
		return ctx

	if GameManager.is_vs_com_mode():
		var diff_str := GameManager.get_difficulty_display_name()
		var p1_won_vs_com := (not is_draw and winner.ai_controller == null)
		var com_id := _resolve_fighter_showcase_id(p2, GameManager.p2_character)
		var com_name := MatchResultViewScript.get_char_display_name(com_id)
		if p1_won_vs_com:
			var win_id := _resolve_fighter_showcase_id(winner, GameManager.p1_character)
			ctx["theme_mode"] = "victory"
			ctx["headline"] = "VICTORY"
			ctx["eyebrow"] = ("PLAYER VS COM (%s)  •  KEMENANGAN" if id_loc else "PLAYER VS COM (%s)  •  CHALLENGER TRIUMPH") % diff_str
			ctx["featured_char_id"] = win_id
			ctx["featured_name"] = winner.fighter_name
			ctx["featured_ribbon"] = "★  PEMENANG  •  PLAYER 1" if id_loc else "★  CHAMPION  •  PLAYER 1"
			ctx["featured_accent"] = Color(0.96, 0.76, 0.26)
			ctx["verdict_title"] = ("MENANG ATAS COM (%s)" if id_loc else "VICTORY OVER COM (%s)") % com_name
			ctx["verdict_subtitle"] = ("TINGKAT KESULITAN COM: %s" if id_loc else "COM DIFFICULTY: %s") % diff_str
		elif not is_draw:
			var lost_id := _resolve_fighter_showcase_id(p1, GameManager.p1_character)
			ctx["theme_mode"] = "defeat"
			ctx["headline"] = "DEFEAT"
			ctx["eyebrow"] = ("PLAYER VS COM (%s)  •  KEKALAHAN" if id_loc else "PLAYER VS COM (%s)  •  CHALLENGER FALLEN") % diff_str
			ctx["featured_char_id"] = lost_id
			ctx["featured_name"] = p1.fighter_name if is_instance_valid(p1) else lost_id
			ctx["featured_ribbon"] = "—  KALAH  •  PLAYER 1  —" if id_loc else "—  DEFEATED  •  PLAYER 1  —"
			ctx["featured_accent"] = Color(0.86, 0.18, 0.24)
			ctx["verdict_title"] = ("DIKALAHKAN OLEH COM (%s)" if id_loc else "DEFEATED BY COM (%s)") % com_name
			ctx["verdict_subtitle"] = ("TINGKAT KESULITAN COM: %s" if id_loc else "COM DIFFICULTY: %s") % diff_str
		else:
			var draw_id := _resolve_fighter_showcase_id(p1, GameManager.p1_character)
			ctx["theme_mode"] = "draw"
			ctx["headline"] = "DRAW"
			ctx["eyebrow"] = "PLAYER VS COM (%s)" % diff_str
			ctx["featured_char_id"] = draw_id
			ctx["featured_name"] = p1.fighter_name if is_instance_valid(p1) else draw_id
			ctx["featured_ribbon"] = "⚖  PERTANDINGAN SERI" if id_loc else "⚖  DRAW GAME"
			ctx["featured_accent"] = Color(0.72, 0.68, 0.62)
			ctx["verdict_title"] = "PERTANDINGAN SERI!" if id_loc else "DRAW GAME!"
			ctx["verdict_subtitle"] = "SELURUH SOUL PADAM" if id_loc else "ALL SOULS EXTINGUISHED"
		return ctx

	# Local VS Player (2-4 Players)
	if not is_draw:
		var win_pid: int = winner.player_id
		var win_cid := _resolve_fighter_showcase_id(winner, "aron")
		var win_cname := MatchResultViewScript.get_char_display_name(win_cid, winner.fighter_name)
		var win_col: Color = _fighter_colors.get(win_pid, Color(0.96, 0.76, 0.26))
		ctx["theme_mode"] = "victory"
		ctx["headline"] = "VICTORY"
		ctx["eyebrow"] = ("PERTARUNGAN VERSUS  •  PEMAIN %d MENANG" if id_loc else "VERSUS BATTLE  •  PLAYER %d TRIUMPH") % win_pid
		ctx["featured_char_id"] = win_cid
		ctx["featured_name"] = winner.fighter_name
		ctx["featured_ribbon"] = ("★  JUARA  •  PLAYER %d" if id_loc else "★  CHAMPION  •  PLAYER %d") % win_pid
		ctx["featured_accent"] = win_col
		ctx["verdict_title"] = ("PLAYER %d (%s) MENANG!" if id_loc else "PLAYER %d (%s) WINS!") % [win_pid, win_cname]
		ctx["verdict_subtitle"] = ("PENENTUAN SUDDEN DEATH" if id_loc else "SUDDEN DEATH CHAMPION") if is_sudden_death else (("DUEL %d PEMAIN LOKAL" if id_loc else "%d-PLAYER LOCAL VERSUS") % fighters.size())
	else:
		var p1_cid := _resolve_fighter_showcase_id(p1, "aron")
		ctx["theme_mode"] = "draw"
		ctx["headline"] = "DRAW"
		ctx["eyebrow"] = "PERTARUNGAN VERSUS  •  SERI" if id_loc else "VERSUS BATTLE  •  STALEMATE"
		ctx["featured_char_id"] = p1_cid
		ctx["featured_name"] = p1.fighter_name if is_instance_valid(p1) else p1_cid
		ctx["featured_ribbon"] = "⚖  SELURUH SOUL PADAM" if id_loc else "⚖  ALL SOULS EXTINGUISHED"
		ctx["featured_accent"] = Color(0.72, 0.68, 0.62)
		ctx["verdict_title"] = "PERTANDINGAN SERI!" if id_loc else "DRAW GAME!"
		ctx["verdict_subtitle"] = "TIDAK ADA PETARUNG TERSISA" if id_loc else "NO SURVIVORS REMAINING"
	return ctx

func _open_match_result_overlay() -> CanvasLayer:
	if not _result_overlay or not is_instance_valid(_result_overlay):
		_result_overlay = MatchResultOverlayScene.instantiate() as CanvasLayer
		add_child(_result_overlay)
		_result_overlay.rematch_requested.connect(_on_versus_result_rematch)
		_result_overlay.change_character_requested.connect(_on_versus_result_change_character)
		_result_overlay.main_menu_requested.connect(_on_versus_result_main_menu)
		_result_overlay.continue_campaign_requested.connect(_advance_campaign_from_victory)
		if _result_overlay.has_signal("replay_campaign_requested"):
			_result_overlay.replay_campaign_requested.connect(_on_campaign_result_replay)
		if _result_overlay.has_signal("level_select_requested"):
			_result_overlay.level_select_requested.connect(_on_campaign_level_select)
	return _result_overlay

func _on_campaign_result_replay() -> void:
	GameManager.retry_campaign_stage()

func _on_campaign_level_select() -> void:
	GameManager.go_to_campaign_level_select(GameManager.p1_character)

func _on_versus_result_rematch() -> void:
	if pause_menu:
		pause_menu.restart_match()
	else:
		get_tree().reload_current_scene()

func _on_versus_result_change_character() -> void:
	if not match_over or GameManager.game_mode != "pvp":
		return
	# Keep the VS submode, difficulty and match rules for the new selection.
	GameManager.active_players = []
	GameManager.target_stage_scene = ""
	GameManager.go_to_character_select()

func _on_versus_result_main_menu() -> void:
	GameManager.go_to_main_menu()

func _advance_campaign_from_victory() -> void:
	if campaign_advancing:
		return
	campaign_advancing = true
	GameManager.advance_campaign_stage()

func _open_campaign_defeat_overlay(ctx: Dictionary = {}) -> void:
	if pause_menu:
		pause_menu.set_process_input(false)
	if not _defeat_overlay or not is_instance_valid(_defeat_overlay):
		_defeat_overlay = CampaignDefeatOverlayScene.instantiate() as CampaignDefeatOverlay
		add_child(_defeat_overlay)
		_defeat_overlay.retry_requested.connect(_on_campaign_defeat_retry)
		if _defeat_overlay.has_signal("level_select_requested"):
			_defeat_overlay.level_select_requested.connect(_on_campaign_level_select)
		_defeat_overlay.main_menu_confirmed.connect(_on_campaign_defeat_main_menu)
	var stage_idx: int = GameManager.campaign_stage_index
	var is_boss: bool = (stage_idx >= GameManager.CAMPAIGN_TOTAL_STAGES or GameManager.p2_character == "the_first_fallen")
	if ctx.is_empty():
		_defeat_overlay.open_defeat(stage_idx, is_boss)
	else:
		_defeat_overlay.open_defeat_with_context(stage_idx, is_boss, ctx)

func _on_campaign_defeat_retry() -> void:
	GameManager.retry_campaign_stage()

func _on_campaign_defeat_main_menu() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm and GameManager.campaign_stage_index >= 1:
		sm.save_campaign_progress(
			GameManager.p1_character,
			GameManager.campaign_difficulty,
			GameManager.campaign_stage_index,
			GameManager.campaign_claimants,
			GameManager.campaign_stages,
			GameManager.campaign_player_device_type,
			GameManager.campaign_player_device_id
		)
	GameManager.go_to_main_menu()

func _is_campaign_confirm_event(event: InputEvent) -> bool:
	var dev_type: String = GameManager.campaign_player_device_type
	var dev_id: int = GameManager.campaign_player_device_id
	if dev_type == "keyboard_wasd":
		return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_F, KEY_ENTER, KEY_SPACE]
	elif dev_type == "keyboard_arrows":
		return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_H, KEY_ENTER, KEY_SPACE]
	elif dev_type == "joypad":
		return event is InputEventJoypadButton and event.pressed and event.device == dev_id and event.button_index == JOY_BUTTON_A
	return event.is_action_pressed("ui_accept")

func _update_campaign_victory_banner() -> void:
	var secs_left: int = maxi(1, int(ceil(_campaign_victory_timer)))
	var can_skip: bool = _campaign_victory_elapsed >= CAMPAIGN_SKIP_LOCK_DURATION
	var state_token: int = secs_left * 10 + (1 if can_skip else 0)
	if state_token == _campaign_last_banner_sec:
		return
	_campaign_last_banner_sec = state_token

	var cur_st: int = GameManager.campaign_stage_index
	var base_msg: String = ""
	if cur_st < GameManager.CAMPAIGN_TOTAL_STAGES:
		base_msg = "NEXT TRIAL (%d/%d) IN %ds..." % [cur_st + 1, GameManager.CAMPAIGN_TOTAL_STAGES, secs_left]
	else:
		base_msg = "ENTERING VICTORY EPILOGUE IN %ds..." % secs_left

	if can_skip:
		var badge: String = "F"
		if GameManager.campaign_player_device_type == "keyboard_arrows":
			badge = "H"
		elif GameManager.campaign_player_device_type == "joypad":
			badge = "X"
		base_msg += "  [PRESS %s TO SKIP]" % badge

	hud.show_banner(_campaign_victory_title, base_msg)

func get_fighter_stocks(p_id: int) -> int:
	return int(fighter_stocks.get(p_id, 1))

func set_boss_cutscene_paused(paused: bool) -> void:
	_boss_cutscene_paused = paused
	if pause_menu:
		pause_menu.set_process_input(not paused)
	for f in fighters:
		if is_instance_valid(f):
			f.input_enabled = not paused
			if paused:
				f.velocity = Vector2.ZERO

func reset_boss_for_phase_2(boss: FighterBase) -> void:
	set_boss_cutscene_paused(false)
	if is_instance_valid(boss):
		fighter_stocks[boss.player_id] = max_stocks
		hud.update_fighter_stocks(boss.player_id, max_stocks, max_stocks)
		hud.update_fighter_hp(boss.player_id, boss.current_hp, boss.max_hp)
	match_timer = float(GameManager.CAMPAIGN_TIME_LIMIT)
	_last_countdown_tick_sec = -1
	hud.update_timer(int(match_timer))
	for f in fighters:
		if is_instance_valid(f) and f.current_state != FighterBase.State.DEAD:
			f.input_enabled = true
