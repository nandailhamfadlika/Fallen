extends Node

# Global game state manager across scenes

const PLAYER_COLORS = [
	Color(0.2, 0.85, 1.0),   # P1 Cyan
	Color(1.0, 0.35, 0.2),   # P2 Red / Orange
	Color(0.27, 0.88, 0.36), # P3 Lime Green
	Color(0.82, 0.38, 0.98)  # P4 Violet / Purple
]

const PVP_CHARACTER_IDS = ["aron", "om_hami", "kemet", "butler", "mike", "muslan", "rin", "sunkibo"]

# Daftar pemain aktif dalam match (2 sampai 4 pemain)
# Tiap entry: { "player_id": int, "device_type": String, "device_id": int, "character": String, "color": Color }
var active_players: Array[Dictionary] = [
	{"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": "aron", "color": PLAYER_COLORS[0]},
	{"player_id": 2, "device_type": "keyboard_arrows", "device_id": -1, "character": "om_hami", "color": PLAYER_COLORS[1]}
]

# Backwards compatibility getter/setter
var p1_character: String:
	get:
		if active_players.size() > 0:
			return active_players[0].get("character", "aron")
		return "aron"
	set(val):
		if active_players.size() > 0:
			active_players[0]["character"] = val
		else:
			active_players.append({"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": val, "color": PLAYER_COLORS[0]})

var p2_character: String:
	get:
		if active_players.size() > 1:
			return active_players[1].get("character", "om_hami")
		return "om_hami"
	set(val):
		if active_players.size() > 1:
			active_players[1]["character"] = val
		elif active_players.size() == 1:
			active_players.append({"player_id": 2, "device_type": "keyboard_arrows", "device_id": -1, "character": val, "color": PLAYER_COLORS[1]})

var game_mode: String = "pvp" # "pvp", "training", "tutorial", or "campaign"
var versus_submode: String = "pvp" # "pvp" (Player vs Player) or "vs_com" (Player vs COM)
var vs_ai_difficulty: String = "medium" # "easy", "medium" (Normal), "hard"
var selected_stage: String = "temple_ruin":
	set(value):
		# Legacy saves used the static version of Ruined Academy.
		selected_stage = "ruined_school" if value == "throne_platform" else value

var practice_controls := preload("res://src/core/PracticeControls.gd").new()
const SettingsManagerScript = preload("res://src/core/SettingsManager.gd")
var settings_manager: Node = null
var training_auto_regen: bool = true

func is_vs_com_mode() -> bool:
	return game_mode == "pvp" and versus_submode == "vs_com"

func get_difficulty_display_name(diff_key: String = "") -> String:
	var key := (vs_ai_difficulty if diff_key.is_empty() else diff_key).strip_edges().to_lower()
	match key:
		"easy":
			return "EASY"
		"hard":
			return "HARD"
		_:
			return "NORMAL"

func setup_versus_pvp() -> void:
	game_mode = "pvp"
	versus_submode = "pvp"
	go_to_character_select()

func setup_versus_com(default_diff: String = "") -> void:
	game_mode = "pvp"
	versus_submode = "vs_com"
	if not default_diff.is_empty():
		var norm := default_diff.strip_edges().to_lower()
		vs_ai_difficulty = "medium" if norm == "normal" else norm
	go_to_character_select()

# Waktu ronde pertarungan: 99, 120, 150 detik (atau -1 untuk infinite / latihan)
const TIME_LIMIT_OPTIONS = [99, 120, 150, -1]
var round_time_limit: int = 99

# Opsi nyawa / soul stocks (1, 2, 3, 5) - Default: 3
const STOCK_OPTIONS = [1, 2, 3, 5]
var round_stocks: int = 3

func cycle_time_limit() -> int:
	var idx = TIME_LIMIT_OPTIONS.find(round_time_limit)
	if idx == -1:
		round_time_limit = 99
	else:
		round_time_limit = TIME_LIMIT_OPTIONS[(idx + 1) % TIME_LIMIT_OPTIONS.size()]
	return round_time_limit

func set_time_limit(seconds: int) -> void:
	if seconds in TIME_LIMIT_OPTIONS or seconds <= 0:
		round_time_limit = -1 if seconds <= 0 else seconds
	else:
		round_time_limit = 99

func get_time_limit_text() -> String:
	if round_time_limit <= 0:
		return "INFINITY"
	return "%d SECONDS" % round_time_limit

func set_stocks(stocks: int) -> void:
	if stocks in STOCK_OPTIONS:
		round_stocks = stocks
	else:
		round_stocks = 3

func cycle_stocks() -> int:
	var idx = STOCK_OPTIONS.find(round_stocks)
	if idx == -1:
		round_stocks = 3
	else:
		round_stocks = STOCK_OPTIONS[(idx + 1) % STOCK_OPTIONS.size()]
	return round_stocks

func get_stocks_text() -> String:
	if round_stocks == 1:
		return "1 SOUL (SUDDEN KO)"
	return "%d SOULS" % round_stocks

const STAGES = {
	"temple_ruin": "res://src/stages/TempleRuinStage.tscn",
	"ruined_school": "res://src/stages/RuinedSchoolStage.tscn",
	"throne_room": "res://src/stages/ThroneRoomStage.tscn",
	"grand_velvet_lounge": "res://src/stages/GrandVelvetLoungeStage.tscn",
	"mad_lab": "res://src/stages/MadLabStage.tscn",
	"magic_waterfall": "res://src/stages/MagicWaterfallStage.tscn",
	"wild_west": "res://src/stages/WildWestStage.tscn",
	"heaven_secret": "res://src/stages/HeavenSecretStage.tscn",
	"rooftop": "res://src/stages/RooftopStage.tscn"
}

func _ready() -> void:
	_setup_app_icon()
	_register_universal_ui_inputs()
	Input.joy_connection_changed.connect(practice_controls.on_connection_changed)
	call_deferred("ensure_settings_manager")

func ensure_settings_manager() -> Node:
	if settings_manager and is_instance_valid(settings_manager):
		return settings_manager
	var root := get_tree().root
	var existing := root.get_node_or_null("SettingsManager")
	if existing:
		settings_manager = existing
		return settings_manager
	var sm_node := Node.new()
	sm_node.name = "SettingsManager"
	sm_node.set_script(SettingsManagerScript)
	if root.is_node_ready():
		root.add_child(sm_node)
	else:
		root.add_child.call_deferred(sm_node)
	settings_manager = sm_node
	return settings_manager

func _register_universal_ui_inputs() -> void:
	# Directions: WASD, IJKL, Arrows (built-in), D-Pad, Left Stick
	_ensure_ui_key("ui_up", KEY_W)
	_ensure_ui_key("ui_up", KEY_I)
	_ensure_ui_joy_button("ui_up", JOY_BUTTON_DPAD_UP)
	_ensure_ui_joy_axis("ui_up", JOY_AXIS_LEFT_Y, -1.0)

	_ensure_ui_key("ui_down", KEY_S)
	_ensure_ui_key("ui_down", KEY_K)
	_ensure_ui_joy_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_ensure_ui_joy_axis("ui_down", JOY_AXIS_LEFT_Y, 1.0)

	_ensure_ui_key("ui_left", KEY_A)
	_ensure_ui_key("ui_left", KEY_J)
	_ensure_ui_joy_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_ensure_ui_joy_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)

	_ensure_ui_key("ui_right", KEY_D)
	_ensure_ui_key("ui_right", KEY_L)
	_ensure_ui_joy_button("ui_right", JOY_BUTTON_DPAD_RIGHT)
	_ensure_ui_joy_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)

	# Confirm: Enter/Space (built-in) + F (WASD) + H (IJKL) + ONLY bottom gamepad button (PS Cross / Xbox A)
	_ensure_ui_key("ui_accept", KEY_F)
	_ensure_ui_key("ui_accept", KEY_H)
	_strip_other_joypad_buttons("ui_accept", JOY_BUTTON_A)
	_ensure_ui_joy_button("ui_accept", JOY_BUTTON_A)

	# Cancel / Back: Escape (built-in) + right gamepad button (PS Circle / Xbox B)
	_ensure_ui_joy_button("ui_cancel", JOY_BUTTON_B)

func _ensure_ui_key(action: StringName, physical_key: Key) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and (ev.physical_keycode == physical_key or ev.keycode == physical_key):
			return
	var key_ev := InputEventKey.new()
	key_ev.physical_keycode = physical_key
	InputMap.action_add_event(action, key_ev)

func _ensure_ui_joy_button(action: StringName, btn_idx: JoyButton) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and ev.button_index == btn_idx and ev.device == -1:
			return
	var joy_ev := InputEventJoypadButton.new()
	joy_ev.device = -1
	joy_ev.button_index = btn_idx
	InputMap.action_add_event(action, joy_ev)

func _ensure_ui_joy_axis(action: StringName, axis: JoyAxis, axis_val: float) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_set_deadzone(action, 0.5)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion and ev.axis == axis and signf(ev.axis_value) == signf(axis_val):
			return
	var motion_ev := InputEventJoypadMotion.new()
	motion_ev.device = -1
	motion_ev.axis = axis
	motion_ev.axis_value = axis_val
	InputMap.action_add_event(action, motion_ev)

func _strip_other_joypad_buttons(action: StringName, keep_btn: JoyButton) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action).duplicate():
		if ev is InputEventJoypadButton and ev.button_index != keep_btn:
			InputMap.action_erase_event(action, ev)

func _setup_app_icon() -> void:
	var img: Image = null
	if ResourceLoader.exists("res://icon.png"):
		var res = load("res://icon.png")
		if res is Texture2D:
			img = res.get_image()
	if not img and FileAccess.file_exists("res://icon.png"):
		img = Image.load_from_file("res://icon.png")
	if img:
		DisplayServer.set_icon(img)

var target_stage_scene: String = ""

func load_stage_with_screen(stage_path: String) -> void:
	target_stage_scene = stage_path
	ResourceLoader.load_threaded_request(stage_path)
	get_tree().change_scene_to_file("res://src/ui/LoadingScreen.tscn")

func start_pvp_multi(players: Array[Dictionary]) -> bool:
	var validation_error := _validate_pvp_multi_roster(players)
	if validation_error != "":
		push_error("GameManager.start_pvp_multi rejected roster: %s" % validation_error)
		return false

	var validated_players: Array[Dictionary] = []
	var has_ai_opponent: bool = false
	for player in players:
		var validated_player: Dictionary = player.duplicate(true)
		validated_player.erase("is_joined")
		validated_player.erase("is_ready")
		if str(validated_player.get("device_type", "")) == "ai_bot":
			has_ai_opponent = true
			if validated_player.has("difficulty"):
				var d := str(validated_player["difficulty"]).strip_edges().to_lower()
				vs_ai_difficulty = "medium" if d == "normal" else d
		validated_players.append(validated_player)

	active_players = validated_players
	game_mode = "pvp"
	versus_submode = "vs_com" if has_ai_opponent else "pvp"
	# When coming from CharacterSelect, StageSelect will be opened next.
	# If called directly without StageSelect, launches the match.
	return true

func _validate_pvp_multi_roster(players: Array[Dictionary]) -> String:
	if players.size() < 2 or players.size() > 4:
		return "player count must be between 2 and 4"

	var seen_player_ids: Dictionary = {}
	var seen_devices: Dictionary = {}
	var human_count: int = 0
	for player in players:
		var player_id_value: Variant = player.get("player_id", null)
		if typeof(player_id_value) != TYPE_INT:
			return "each player must have an integer player_id"
		var player_id := int(player_id_value)
		if player_id < 1 or player_id > 4:
			return "player_id must be between 1 and 4"
		if seen_player_ids.has(player_id):
			return "player_id %d is duplicated" % player_id
		seen_player_ids[player_id] = true

		var joined_value: Variant = player.get("is_joined", false)
		var ready_value: Variant = player.get("is_ready", false)
		if typeof(joined_value) != TYPE_BOOL or not joined_value:
			return "player %d is not marked joined" % player_id
		if typeof(ready_value) != TYPE_BOOL or not ready_value:
			return "player %d is not marked ready" % player_id

		var device_type_value: Variant = player.get("device_type", null)
		var device_id_value: Variant = player.get("device_id", null)
		if typeof(device_type_value) != TYPE_STRING or typeof(device_id_value) != TYPE_INT:
			return "player %d has invalid device data" % player_id
		var device_type := String(device_type_value)
		var device_id := int(device_id_value)
		match device_type:
			"keyboard_wasd":
				if device_id != -1:
					return "keyboard_wasd must have device_id -1"
				human_count += 1
			"keyboard_arrows":
				if device_id != -1:
					return "keyboard_arrows must have device_id -1"
				human_count += 1
			"joypad":
				if device_id < 0:
					return "joypad players must have a non-negative device_id"
				human_count += 1
			"ai_bot":
				if device_id != -1:
					return "ai_bot must have device_id -1"
			_:
				return "player %d has unsupported device_type '%s'" % [player_id, device_type]

		if device_type != "ai_bot":
			var device_key := "%s:%d" % [device_type, device_id]
			if seen_devices.has(device_key):
				return "device %s is assigned more than once" % device_key
			seen_devices[device_key] = true

		var character_value: Variant = player.get("character", null)
		if typeof(character_value) != TYPE_STRING or not PVP_CHARACTER_IDS.has(character_value):
			return "player %d has an invalid character" % player_id

		var color_value: Variant = player.get("color", null)
		if typeof(color_value) != TYPE_COLOR or color_value != PLAYER_COLORS[player_id - 1]:
			return "player %d has an invalid player color" % player_id

	if human_count < 1:
		return "at least one human player is required"
	return ""

func start_pvp(char_p1: String, char_p2: String) -> void:
	active_players = [
		{"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": char_p1, "color": PLAYER_COLORS[0]},
		{"player_id": 2, "device_type": "keyboard_arrows", "device_id": -1, "character": char_p2, "color": PLAYER_COLORS[1]}
	]
	game_mode = "pvp"
	var target = STAGES.get(selected_stage, STAGES["temple_ruin"])
	load_stage_with_screen(target)

func setup_training() -> void:
	game_mode = "training"
	get_tree().change_scene_to_file("res://src/ui/TrainingSelect.tscn")

func start_training(char_id: String = "", stage_id: String = "") -> void:
	var chosen_char := char_id if PVP_CHARACTER_IDS.has(char_id) else (p1_character if PVP_CHARACTER_IDS.has(p1_character) else "aron")
	if not stage_id.is_empty() and STAGES.has(stage_id):
		selected_stage = stage_id
	active_players = [
		{"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": chosen_char, "color": PLAYER_COLORS[0]},
		{"player_id": 2, "device_type": "keyboard_arrows", "device_id": -1, "character": "dummy", "color": PLAYER_COLORS[1]}
	]
	game_mode = "training"
	practice_controls.assign_player(active_players[0])
	var target = STAGES.get(selected_stage, STAGES["temple_ruin"])
	load_stage_with_screen(target)

func start_tutorial() -> void:
	selected_stage = "temple_ruin"
	active_players = [
		{"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": "aron", "color": PLAYER_COLORS[0]},
		{"player_id": 2, "device_type": "ai_bot", "device_id": -1, "character": "butler", "color": PLAYER_COLORS[1]}
	]
	game_mode = "tutorial"
	practice_controls.assign_player(active_players[0])
	var target: String = STAGES.get("temple_ruin", "res://src/stages/TempleRuinStage.tscn")
	load_stage_with_screen(target)

func go_to_character_select() -> void:
	get_tree().change_scene_to_file("res://src/ui/CharacterSelect.tscn")

func go_to_campaign_character_select() -> void:
	get_tree().change_scene_to_file("res://src/ui/CampaignCharacterSelect.tscn")

func go_to_stage_select() -> void:
	get_tree().change_scene_to_file("res://src/ui/StageSelect.tscn")

func launch_match() -> void:
	var target = STAGES.get(selected_stage, STAGES["temple_ruin"])
	load_stage_with_screen(target)

func go_to_main_menu() -> void:
	# A rematch reloads its stage directly. Only leaving the run releases its roster.
	get_tree().paused = false
	active_players = []
	game_mode = "pvp"
	versus_submode = "pvp"
	vs_ai_difficulty = "medium"
	selected_stage = "temple_ruin"
	target_stage_scene = ""
	var sm_cfg := get_tree().root.get_node_or_null("SettingsManager")
	round_time_limit = int(sm_cfg.get("default_vs_time_limit")) if sm_cfg else 99
	round_stocks = int(sm_cfg.get("default_vs_stocks")) if sm_cfg else 3
	campaign_stage_index = 0
	campaign_difficulty = "medium"
	campaign_claimants = []
	campaign_stages = []
	campaign_story_mode = "prologue"
	campaign_cutscene_replay_only = false
	campaign_last_match_reward = {}
	campaign_player_device_type = "keyboard_wasd"
	campaign_player_device_id = -1
	get_tree().change_scene_to_file("res://src/ui/MainMenu.tscn")

# ==============================================================================
# CAMPAIGN / STORY MODE
# ==============================================================================

const ProgressionData = preload("res://src/core/CampaignProgressionData.gd")

const CAMPAIGN_TIME_LIMIT: int = 120
const CAMPAIGN_STOCKS: int = 3
const CAMPAIGN_TOTAL_STAGES: int = 8 # 7 Claimants + 1 Final Boss

var campaign_difficulty: String = "medium" # "easy", "medium", "hard"
var campaign_stage_index: int = 0
var campaign_claimants: Array[String] = []
var campaign_stages: Array[String] = []
var campaign_player_device_type: String = "keyboard_wasd"
var campaign_player_device_id: int = -1
var campaign_story_mode: String = "prologue" # "prologue", "facing_the_fallen", "epilogue"
var campaign_cutscene_replay_only: bool = false
var campaign_last_match_reward: Dictionary = {}

func setup_campaign(difficulty: String = "") -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if difficulty.is_empty():
		campaign_difficulty = sm.get_last_campaign_difficulty() if sm and sm.has_method("get_last_campaign_difficulty") else "medium"
	else:
		campaign_difficulty = difficulty
		if sm and sm.has_method("set_last_campaign_difficulty"):
			sm.set_last_campaign_difficulty(campaign_difficulty)
	round_time_limit = CAMPAIGN_TIME_LIMIT
	round_stocks = CAMPAIGN_STOCKS
	game_mode = "campaign"
	campaign_cutscene_replay_only = false
	go_to_campaign_character_select()

func go_to_campaign_level_select(hero_id: String = "") -> void:
	game_mode = "campaign"
	campaign_cutscene_replay_only = false
	if not hero_id.is_empty():
		p1_character = hero_id
		var sm: Node = get_node_or_null("/root/SaveManager")
		if sm and sm.has_method("set_last_campaign_hero"):
			sm.set_last_campaign_hero(hero_id)
	get_tree().change_scene_to_file("res://src/ui/CampaignLevelSelect.tscn")

func _sync_deterministic_hero_journey(hero_id: String) -> void:
	var rounds: Array[Dictionary] = ProgressionData.get_hero_rounds(hero_id)
	campaign_claimants.clear()
	campaign_stages.clear()
	for i in range(rounds.size() - 1):
		campaign_claimants.append(str(rounds[i].get("opponent_id", "om_hami")))
		campaign_stages.append(str(rounds[i].get("stage_id", "temple_ruin")))

func launch_campaign_round_battle(hero_id: String, round_idx: int) -> void:
	var clamped_round := clampi(round_idx, 1, CAMPAIGN_TOTAL_STAGES)
	var chosen_hero := hero_id if not hero_id.is_empty() else p1_character
	_sync_deterministic_hero_journey(chosen_hero)
	var round_data: Dictionary = ProgressionData.get_hero_round(chosen_hero, clamped_round)
	var opp_char := str(round_data.get("opponent_id", "the_first_fallen"))
	var stage_key := str(round_data.get("stage_id", "throne_room"))

	game_mode = "campaign"
	campaign_cutscene_replay_only = false
	campaign_stage_index = clamped_round
	p1_character = chosen_hero
	p2_character = opp_char
	selected_stage = stage_key
	round_time_limit = CAMPAIGN_TIME_LIMIT
	round_stocks = CAMPAIGN_STOCKS

	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm:
		sm.save_campaign_progress(
			p1_character,
			campaign_difficulty,
			campaign_stage_index,
			campaign_claimants,
			campaign_stages,
			campaign_player_device_type,
			campaign_player_device_id
		)

	active_players = [
		{
			"player_id": 1,
			"device_type": campaign_player_device_type,
			"device_id": campaign_player_device_id,
			"character": p1_character,
			"color": PLAYER_COLORS[0]
		},
		{
			"player_id": 2,
			"device_type": "ai_bot",
			"device_id": -1,
			"character": opp_char,
			"color": PLAYER_COLORS[1],
			"is_ai": true,
			"difficulty": campaign_difficulty
		}
	]
	launch_match()

func start_campaign_round(hero_id: String, round_idx: int, difficulty: String = "", force_cutscene: bool = false) -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	var chosen_hero := hero_id if not hero_id.is_empty() else p1_character
	var clamped_round := clampi(round_idx, 1, CAMPAIGN_TOTAL_STAGES)

	p1_character = chosen_hero
	if not difficulty.is_empty():
		campaign_difficulty = difficulty
		if sm and sm.has_method("set_last_campaign_difficulty"):
			sm.set_last_campaign_difficulty(campaign_difficulty)
	elif sm and sm.has_method("get_last_campaign_difficulty"):
		campaign_difficulty = sm.get_last_campaign_difficulty()

	if sm and sm.has_method("set_last_campaign_hero"):
		sm.set_last_campaign_hero(chosen_hero)

	campaign_stage_index = clamped_round
	campaign_cutscene_replay_only = false
	round_time_limit = CAMPAIGN_TIME_LIMIT
	round_stocks = CAMPAIGN_STOCKS
	game_mode = "campaign"
	_sync_deterministic_hero_journey(chosen_hero)

	var prologue_seen: bool = sm.is_cutscene_seen(chosen_hero, "prologue") if sm and sm.has_method("is_cutscene_seen") else false
	var preboss_seen: bool = sm.is_cutscene_seen(chosen_hero, "preboss") if sm and sm.has_method("is_cutscene_seen") else false

	if clamped_round == 1 and (force_cutscene or not prologue_seen):
		campaign_story_mode = "prologue"
		active_players = [
			{"player_id": 1, "device_type": campaign_player_device_type, "device_id": campaign_player_device_id, "character": p1_character, "color": PLAYER_COLORS[0]}
		]
		load_stage_with_screen("res://src/ui/cutscenes/CampaignStoryScene.tscn")
	elif clamped_round == CAMPAIGN_TOTAL_STAGES and (force_cutscene or not preboss_seen):
		campaign_story_mode = "facing_the_fallen"
		active_players = [
			{
				"player_id": 1,
				"device_type": campaign_player_device_type,
				"device_id": campaign_player_device_id,
				"character": p1_character,
				"color": PLAYER_COLORS[0]
			},
			{
				"player_id": 2,
				"device_type": "ai_bot",
				"device_id": -1,
				"character": "mystery_challenger",
				"color": Color(0.72, 0.24, 0.92)
			}
		]
		load_stage_with_screen("res://src/ui/cutscenes/CampaignStoryScene.tscn")
	else:
		launch_campaign_round_battle(chosen_hero, clamped_round)

func play_campaign_cutscene_replay(hero_id: String, mode: String) -> void:
	game_mode = "campaign"
	p1_character = hero_id if not hero_id.is_empty() else p1_character
	campaign_story_mode = mode
	campaign_cutscene_replay_only = true
	active_players = [
		{"player_id": 1, "device_type": campaign_player_device_type, "device_id": campaign_player_device_id, "character": p1_character, "color": PLAYER_COLORS[0]}
	]
	load_stage_with_screen("res://src/ui/cutscenes/CampaignStoryScene.tscn")

func start_campaign(chosen_char: String = "aron", dev_type: String = "keyboard_wasd", dev_id: int = -1) -> void:
	campaign_player_device_type = dev_type
	campaign_player_device_id = dev_id
	start_campaign_round(chosen_char, 1, campaign_difficulty, false)

func start_campaign_stage(stage_idx: int) -> void:
	launch_campaign_round_battle(p1_character, stage_idx)

func resume_saved_campaign() -> bool:
	var sm = get_node_or_null("/root/SaveManager")
	if not sm or not sm.has_active_campaign():
		return false

	var save_data: Dictionary = sm.get_active_campaign()
	p1_character = save_data.get("hero_id", "aron")
	campaign_difficulty = save_data.get("difficulty", "medium")
	campaign_stage_index = clampi(int(save_data.get("stage_index", 1)), 1, CAMPAIGN_TOTAL_STAGES)
	campaign_player_device_type = save_data.get("device_type", "keyboard_wasd")
	campaign_player_device_id = int(save_data.get("device_id", -1))

	_sync_deterministic_hero_journey(p1_character)
	round_time_limit = CAMPAIGN_TIME_LIMIT
	round_stocks = CAMPAIGN_STOCKS
	game_mode = "campaign"

	launch_campaign_round_battle(p1_character, campaign_stage_index)
	return true

# Backwards compatibility alias
func start_campaign_stage_1() -> void:
	start_campaign_stage(1)

func advance_campaign_stage() -> void:
	var next_idx := campaign_stage_index + 1
	if next_idx <= CAMPAIGN_TOTAL_STAGES:
		start_campaign_round(p1_character, next_idx, campaign_difficulty)
	else:
		var sm: Node = get_node_or_null("/root/SaveManager")
		var epilogue_seen: bool = sm.is_cutscene_seen(p1_character, "epilogue") if sm and sm.has_method("is_cutscene_seen") else false
		if not epilogue_seen:
			go_to_campaign_victory()
		else:
			go_to_campaign_level_select(p1_character)

func retry_campaign_stage() -> void:
	launch_campaign_round_battle(p1_character, campaign_stage_index)

func go_to_campaign_victory() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm:
		if sm.has_method("mark_hero_completed"):
			sm.call("mark_hero_completed", p1_character)
		sm.call("clear_campaign_save")
	campaign_story_mode = "epilogue"
	campaign_cutscene_replay_only = false
	active_players = [
		{
			"player_id": 1,
			"device_type": campaign_player_device_type,
			"device_id": campaign_player_device_id,
			"character": p1_character,
			"color": PLAYER_COLORS[0]
		}
	]
	load_stage_with_screen("res://src/ui/cutscenes/CampaignStoryScene.tscn")
