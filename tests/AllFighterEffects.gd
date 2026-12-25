extends Node
## Unified headless verification for ALL 9 FALLEN characters (8 playable + Final Boss).

class Controls extends PlayerInput:
	func update() -> void:
		pass

const PLAYABLE := [
	{"key": "aron", "prefix": "VFX_Aron", "effekseer_aura": false, "native_auras": ["AuraParticles"]},
	{"key": "butler", "prefix": "VFX_Butler", "effekseer_aura": false, "native_auras": ["ClothParticles"]},
	{"key": "kemet", "prefix": "VFX_Kemet", "effekseer_aura": false, "native_auras": []},
	{"key": "rin", "prefix": "VFX_Rin", "effekseer_aura": false, "native_auras": ["AstralAura", "GoldSparks"]},
	{"key": "mike", "prefix": "VFX_Mike", "effekseer_aura": false, "native_auras": []},
	{"key": "muslan", "prefix": "VFX_Muslan", "effekseer_aura": false, "native_auras": []},
	{"key": "om_hami", "prefix": "VFX_OmHami", "effekseer_aura": false, "native_auras": ["SmokeParticles"]},
	{"key": "sunkibo", "prefix": "VFX_Sunkibo", "effekseer_aura": true, "native_auras": []},
]

var failed := false
var events: Array[String] = []
var current_prefix := ""

func _ready() -> void:
	for cfg in PLAYABLE:
		await _test_playable(cfg)
	await _test_boss_matchup()
	AudioManager.stop_all_audio(true)
	await _ticks(2)
	OS.delay_msec(120)
	await get_tree().process_frame
	await get_tree().process_frame
	print("ALL FIGHTER FX ", "FAIL" if failed else "OK")
	get_tree().quit(1 if failed else 0)

func _count_legacy_particles(node: Node) -> int:
	var n := 0
	if node is GPUParticles2D or node is CPUParticles2D:
		n += 1
	for child in node.get_children():
		n += _count_legacy_particles(child)
	return n

func _test_playable(cfg: Dictionary) -> void:
	var char_key: String = cfg["key"]
	current_prefix = cfg["prefix"]
	var expect_aura: bool = cfg["effekseer_aura"]
	var native_auras: Array = cfg["native_auras"]
	events.clear()

	GameManager.game_mode = "training"
	GameManager.active_players = [
		{"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": char_key},
		{"player_id": 2, "device_type": "keyboard_arrows", "device_id": -1, "character": "dummy"},
	]
	var stage: BaseStage = preload("res://src/stages/TempleRuinStage.tscn").instantiate()
	add_child(stage)
	var fx: FighterEffects = stage.get_node("FighterEffects")
	fx.child_entered_tree.connect(_record)

	var fighter: FighterBase = stage.fighters[0]
	var target: DummyTarget = stage.fighters[1]
	var controls := Controls.new()
	fighter.player_input = controls

	await _ticks(168)
	while not fighter.input_enabled:
		await _ticks(1)
	await _ticks(2)

	_check("%s native particle count=%d" % [char_key, native_auras.size()], _count_legacy_particles(fighter) == native_auras.size())
	_check("%s has_effekseer_lift_vfx" % char_key, fighter.has_effekseer_lift_vfx)

	if not native_auras.is_empty():
		for node_name: String in native_auras:
			var node := fighter.get_node_or_null(node_name) as GPUParticles2D
			_check("%s native %s active" % [char_key, node_name], node != null and node.emitting)
		fighter.change_state(FighterBase.State.DEAD)
		await _ticks(2)
		for node_name: String in native_auras:
			var node := fighter.get_node_or_null(node_name) as GPUParticles2D
			_check("%s native %s off dead" % [char_key, node_name], node != null and not node.emitting)
		fighter.respawn_to(fighter.global_position)
		await _ticks(2)
		for node_name: String in native_auras:
			var node := fighter.get_node_or_null(node_name) as GPUParticles2D
			_check("%s native %s resumed respawn" % [char_key, node_name], node != null and node.emitting)

	if expect_aura:
		_check("%s aura attached+active" % char_key, fx.has_aura(fighter) and fx.is_aura_active(fighter))
		fighter.change_state(FighterBase.State.DEAD)
		await _ticks(2)
		_check("%s aura off dead" % char_key, not fx.is_aura_active(fighter))
		fighter.respawn_to(fighter.global_position)
		await _ticks(2)
		_check("%s aura resumed respawn" % char_key, fx.is_aura_active(fighter))
	else:
		_check("%s no aura" % char_key, not fx.has_aura(fighter))

	events.clear()
	controls.jump_just_pressed = true
	await _ticks(1)
	controls.jump_just_pressed = false
	await _ticks(18)
	controls.jump_just_pressed = true
	await _ticks(1)
	controls.jump_just_pressed = false
	await _ticks(5)
	_check("%s double jump Lift" % char_key, events == ["Lift"] and get_tree().get_nodes_in_group("double_jump_effect").is_empty())

	await _ticks(68)
	controls.move_axis = 1
	controls.dodge_just_pressed = true
	await _ticks(1)
	controls.dodge_just_pressed = false
	await _ticks(5)
	_check("%s dash" % char_key, events == ["Lift", "Dash"])
	controls.move_axis = 0
	await _ticks(45)

	target.respawn_to(Vector2(700, 545))
	fighter.respawn_to(Vector2(644, 545))
	fighter.set_facing(1)
	await _ticks(2)
	for i in 3:
		fighter.global_position = target.global_position - Vector2(56, 0)
		fighter.set_facing(1)
		controls.attack_just_pressed = true
		await _ticks(1)
		controls.attack_just_pressed = false
		var waited := 0
		while events.count("Impact") < i + 1 and waited < 40:
			await _ticks(1)
			waited += 1
		if i < 2:
			await _ticks(4)
	_check("%s 3-hit Impact" % char_key, events.count("Impact") == 3)

	await _ticks(65)
	target.change_state(FighterBase.State.BLOCK)
	stage._on_hit_landed(target, CombatData.new(), fighter)
	_check("%s guard fallback" % char_key, events.count("Impact") == 3 and get_tree().get_nodes_in_group("hit_impact_effect").size() == 1)

	await _ticks(55)
	var exp := 1 if expect_aura else 0
	_check("%s idle count=%d" % [char_key, exp], fx.get_child_count() == exp)

	stage.queue_free()
	await _ticks(3)

func _test_boss_matchup() -> void:
	current_prefix = "VFX_Fallen"
	events.clear()
	GameManager.game_mode = "versus"
	GameManager.active_players = [
		{"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": "sunkibo"},
		{"player_id": 2, "device_type": "ai_bot", "device_id": -1, "character": "the_first_fallen"},
	]
	var stage: BaseStage = preload("res://src/stages/TempleRuinStage.tscn").instantiate()
	add_child(stage)
	var fx: FighterEffects = stage.get_node("FighterEffects")
	fx.child_entered_tree.connect(_record)

	var p1: FighterBase = stage.fighters[0]
	var boss: TheFirstFallen = stage.fighters[1]
	boss.is_boss_ai = false
	await _ticks(168)
	while not boss.input_enabled:
		await _ticks(1)
	await _ticks(2)

	_check("matchup zero legacy particles", _count_legacy_particles(p1) == 0 and _count_legacy_particles(boss) == 0)
	_check("matchup dual aura active", fx.has_aura(p1) and fx.is_aura_active(p1) and fx.has_aura(boss) and fx.is_aura_active(boss))

	boss.change_state(FighterBase.State.DEAD)
	await _ticks(2)
	_check("boss aura off dead", not fx.is_aura_active(boss))
	boss.respawn_to(boss.global_position)
	await _ticks(2)
	_check("boss aura resumed", fx.is_aura_active(boss))

	events.clear()
	fx.impact(boss, boss.global_position + Vector2(60, -55), 1, Vector2.RIGHT)
	boss.jumped.emit(true)
	boss.change_state(FighterBase.State.DASH)
	boss.trigger_ring_out()
	boss.trigger_phase_2_transformation()
	await _ticks(4)
	fx.impact(boss, boss.global_position + Vector2(60, -55), 3, Vector2.RIGHT)
	await _ticks(2)
	_check("boss all cues fired",
		events.count("P1Impact") == 1
		and events.count("Lift") == 1
		and events.count("Dash") == 1
		and events.count("Warp") == 2
		and events.count("Phase2Burst") == 1
		and events.count("P2Impact") == 1)

	await _ticks(95)
	_check("matchup idle count=2 (Sunkibo+Boss Aura)", fx.get_child_count() == 2)

	stage.queue_free()
	await _ticks(3)

func _record(child: Node) -> void:
	if child.is_class("EffekseerEmitter2D"):
		var effect: Resource = child.get("effect")
		var base := effect.resource_path.get_file().get_basename()
		if base.begins_with(current_prefix):
			var short_name := base.trim_prefix(current_prefix)
			if short_name != "Aura":
				events.append(short_name)

func _check(label: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", label)
	failed = failed or not ok

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
