class_name SettingsManager
extends Node

## Centralized Settings & Controller Configuration Manager for FALLEN
## Persists Audio (volume + non-destructive mute), Display (Fullscreen/Windowed, 16:9 Resolution, VSync),
## Controls (isolated P1/P2 Keyboard & P1/P2 Controller bindings with conflict validation),
## and Gameplay options in `user://game_settings.cfg` without ever touching `user://campaign_save.json`.

signal settings_changed(category: String)
signal save_failed
signal bindings_changed(profile_id: String)
signal controller_status_changed(device_id: int, connected: bool, device_name: String)
signal active_input_device_changed(kind: String, device_id: int)

const SETTINGS_PATH: String = "user://game_settings.cfg"

const PROFILE_KB_P1 := "keyboard_wasd"
const PROFILE_KB_P2 := "keyboard_arrows"
const PROFILE_JOY_P1 := "joypad_p1"
const PROFILE_JOY_P2 := "joypad_p2"

const KB_ACTIONS: Array[String] = ["move_left", "move_right", "jump", "down", "attack", "dodge"]
const JOY_ACTIONS: Array[String] = ["jump", "attack", "dodge"]

const SUPPORTED_RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080)
]

const DEFAULT_AUDIO := {
	"Master": 1.0,
	"BGM": 0.85,
	"SFX": 1.0
}

const DEFAULT_KB_P1 := {
	"move_left": KEY_A,
	"move_right": KEY_D,
	"jump": KEY_W,
	"down": KEY_S,
	"attack": KEY_F,
	"dodge": KEY_SHIFT
}

const DEFAULT_KB_P2 := {
	"move_left": KEY_J,
	"move_right": KEY_L,
	"jump": KEY_I,
	"down": KEY_K,
	"attack": KEY_H,
	"dodge": KEY_U
}

const DEFAULT_JOY_P1 := {
	"jump": JOY_BUTTON_A,
	"attack": JOY_BUTTON_X,
	"dodge": JOY_BUTTON_RIGHT_SHOULDER
}

const DEFAULT_JOY_P2 := {
	"jump": JOY_BUTTON_A,
	"attack": JOY_BUTTON_X,
	"dodge": JOY_BUTTON_RIGHT_SHOULDER
}

const RESERVED_KEYS: Array[int] = [
	KEY_T, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_UNKNOWN,
	KEY_ESCAPE,
	KEY_TAB,
	KEY_R,
	KEY_ENTER,
	KEY_KP_ENTER,
	KEY_SPACE,
	KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6,
	KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12,
	KEY_PRINT, KEY_PAUSE, KEY_META
]

const ALLOWED_JOY_BUTTONS: Array[int] = [
	JOY_BUTTON_A,
	JOY_BUTTON_B,
	JOY_BUTTON_X,
	JOY_BUTTON_Y,
	JOY_BUTTON_LEFT_SHOULDER,
	JOY_BUTTON_RIGHT_SHOULDER,
	JOY_BUTTON_LEFT_STICK,
	JOY_BUTTON_RIGHT_STICK
]

const STOCK_CHOICES: Array[int] = [1, 2, 3, 5]
const TIMER_CHOICES: Array[int] = [99, 120, 150, -1]

# Runtime state
var _volumes: Dictionary = DEFAULT_AUDIO.duplicate()
var _muted: Dictionary = {"Master": false, "BGM": false, "SFX": false}

var fullscreen: bool = true
var resolution: Vector2i = Vector2i(1280, 720)
var vsync_enabled: bool = true

var default_vs_stocks: int = 3
var default_vs_time_limit: int = 99
var training_auto_regen: bool = true

var _kb_bindings: Dictionary = {
	PROFILE_KB_P1: DEFAULT_KB_P1.duplicate(),
	PROFILE_KB_P2: DEFAULT_KB_P2.duplicate()
}

var _joy_bindings: Dictionary = {
	PROFILE_JOY_P1: DEFAULT_JOY_P1.duplicate(),
	PROFILE_JOY_P2: DEFAULT_JOY_P2.duplicate()
}

var active_input_kind: String = "keyboard" # "keyboard" or "joypad"
var active_joypad_id: int = -1
var last_disconnected_joypad_id: int = -1
var _syncing_audio: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)

	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		active_joypad_id = int(pads[0])

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_signal("bus_volume_changed") and not am.bus_volume_changed.is_connected(_on_external_audio_bus_changed):
		am.bus_volume_changed.connect(_on_external_audio_bus_changed)

	load_all_settings(true)

func _input(event: InputEvent) -> void:
	observe_input_event(event)

func observe_input_event(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if active_input_kind != "keyboard":
			active_input_kind = "keyboard"
			active_input_device_changed.emit("keyboard", -1)
	elif event is InputEventJoypadButton and event.pressed:
		if active_input_kind != "joypad" or active_joypad_id != event.device:
			active_input_kind = "joypad"
			active_joypad_id = event.device
			last_disconnected_joypad_id = -1
			active_input_device_changed.emit("joypad", event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.40:
		if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT]:
			if active_input_kind != "joypad" or active_joypad_id != event.device:
				active_input_kind = "joypad"
				active_joypad_id = event.device
				last_disconnected_joypad_id = -1
				active_input_device_changed.emit("joypad", event.device)

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	var pad_name := Input.get_joy_name(device) if connected else ""
	if not connected:
		last_disconnected_joypad_id = device
		if active_input_kind == "joypad" and active_joypad_id == device:
			var remaining := Input.get_connected_joypads()
			if remaining.is_empty():
				active_input_kind = "keyboard"
				active_joypad_id = -1
				active_input_device_changed.emit("keyboard", -1)
			else:
				active_joypad_id = int(remaining[0])
				active_input_device_changed.emit("joypad", active_joypad_id)
	else:
		if last_disconnected_joypad_id == device:
			last_disconnected_joypad_id = -1
		# Connecting a pad does not make it the last device used.
	controller_status_changed.emit(device, connected, pad_name)

func get_connected_controllers_info() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id_val in Input.get_connected_joypads():
		var jid := int(id_val)
		var raw_name := Input.get_joy_name(jid).strip_edges()
		if raw_name.is_empty():
			raw_name = "Standard Gamepad"
		list.append({"device_id": jid, "name": raw_name})
	return list

# ==============================================================================
# PERSISTENCE: LOAD / SAVE / VALIDATE / RESET
# ==============================================================================

func load_all_settings(apply_runtime: bool = true) -> void:
	var previous_regen := training_auto_regen
	_volumes = DEFAULT_AUDIO.duplicate()
	_muted = {"Master": false, "BGM": false, "SFX": false}
	fullscreen = true
	resolution = Vector2i(1280, 720)
	vsync_enabled = true
	default_vs_stocks = 3
	default_vs_time_limit = 99
	training_auto_regen = true
	_kb_bindings[PROFILE_KB_P1] = DEFAULT_KB_P1.duplicate()
	_kb_bindings[PROFILE_KB_P2] = DEFAULT_KB_P2.duplicate()
	_joy_bindings[PROFILE_JOY_P1] = DEFAULT_JOY_P1.duplicate()
	_joy_bindings[PROFILE_JOY_P2] = DEFAULT_JOY_P2.duplicate()

	# Read existing AudioManager values first as baseline if game_settings.cfg has no [audio] yet
	var am := get_node_or_null("/root/AudioManager")
	if am:
		for bus_key: String in ["Master", "BGM", "SFX"]:
			_volumes[bus_key] = clampf(float(am.call("get_bus_volume_linear", StringName(bus_key))), 0.0, 1.0)

	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	if err == OK:
		# 1. Audio
		for bus_key: String in ["Master", "BGM", "SFX"]:
			var raw_v: Variant = cfg.get_value("audio", bus_key, _volumes[bus_key])
			if typeof(raw_v) in [TYPE_FLOAT, TYPE_INT]:
				var fv := float(raw_v)
				if not is_nan(fv) and not is_inf(fv):
					_volumes[bus_key] = clampf(fv, 0.0, 1.0)
			var raw_m: Variant = cfg.get_value("audio", bus_key + "_muted", false)
			if typeof(raw_m) == TYPE_BOOL:
				_muted[bus_key] = bool(raw_m)

		# 2. Display
		var raw_fs: Variant = cfg.get_value("display", "fullscreen", true)
		if typeof(raw_fs) == TYPE_BOOL:
			fullscreen = bool(raw_fs)
		var raw_vs: Variant = cfg.get_value("display", "vsync", true)
		if typeof(raw_vs) == TYPE_BOOL:
			vsync_enabled = bool(raw_vs)
		var rw: Variant = cfg.get_value("display", "width", 1280)
		var rh: Variant = cfg.get_value("display", "height", 720)
		if typeof(rw) == TYPE_INT and typeof(rh) == TYPE_INT:
			var candidate := Vector2i(int(rw), int(rh))
			if SUPPORTED_RESOLUTIONS.has(candidate):
				resolution = candidate

		# 3. Gameplay
		var raw_st: Variant = cfg.get_value("gameplay", "default_vs_stocks", 3)
		if typeof(raw_st) == TYPE_INT and STOCK_CHOICES.has(int(raw_st)):
			default_vs_stocks = int(raw_st)
		var raw_tm: Variant = cfg.get_value("gameplay", "default_vs_time_limit", 99)
		if typeof(raw_tm) == TYPE_INT and TIMER_CHOICES.has(int(raw_tm)):
			default_vs_time_limit = int(raw_tm)
		var raw_rg: Variant = cfg.get_value("gameplay", "training_auto_regen", true)
		if typeof(raw_rg) == TYPE_BOOL:
			training_auto_regen = bool(raw_rg)

		# 4. Keyboard & Controller Controls (validated for corruption & collisions!)
		_load_validated_kb_section(cfg, "controls_kb_p1", PROFILE_KB_P1, DEFAULT_KB_P1)
		_load_validated_kb_section(cfg, "controls_kb_p2", PROFILE_KB_P2, DEFAULT_KB_P2)
		_ensure_no_cross_keyboard_collision()
		_load_validated_joy_section(cfg, "controls_joy_p1", PROFILE_JOY_P1, DEFAULT_JOY_P1)
		_load_validated_joy_section(cfg, "controls_joy_p2", PROFILE_JOY_P2, DEFAULT_JOY_P2)

	if apply_runtime:
		apply_all_runtime_settings()
		# A live reload can wake a damaged dummy that stopped processing while OFF.
		if training_auto_regen != previous_regen:
			settings_changed.emit("gameplay")

func _load_validated_kb_section(cfg: ConfigFile, section: String, profile: String, defaults: Dictionary) -> void:
	if not cfg.has_section(section):
		_kb_bindings[profile] = defaults.duplicate()
		return
	var loaded: Dictionary = {}
	var used_keys: Dictionary = {}
	for act: String in KB_ACTIONS:
		var raw_k: Variant = cfg.get_value(section, act, defaults[act])
		if typeof(raw_k) == TYPE_INT:
			var k := int(raw_k)
			if _valid_key(k) and not used_keys.has(k):
				loaded[act] = k
				used_keys[k] = true
				continue
		# Corrupt or colliding value -> restore entire profile safely to defaults
		_kb_bindings[profile] = defaults.duplicate()
		return
	_kb_bindings[profile] = loaded

func _ensure_no_cross_keyboard_collision() -> void:
	var p1_map: Dictionary = _kb_bindings[PROFILE_KB_P1]
	var p2_map: Dictionary = _kb_bindings[PROFILE_KB_P2]
	var p1_used: Dictionary = {}
	for act: String in KB_ACTIONS:
		p1_used[int(p1_map[act])] = true
	for act: String in KB_ACTIONS:
		if p1_used.has(int(p2_map[act])):
			# Cross-profile corruption detected in config file -> reset both safely
			_kb_bindings[PROFILE_KB_P1] = DEFAULT_KB_P1.duplicate()
			_kb_bindings[PROFILE_KB_P2] = DEFAULT_KB_P2.duplicate()
			return

func _load_validated_joy_section(cfg: ConfigFile, section: String, profile: String, defaults: Dictionary) -> void:
	if not cfg.has_section(section):
		_joy_bindings[profile] = defaults.duplicate()
		return
	var loaded: Dictionary = {}
	var used_btns: Dictionary = {}
	for act: String in JOY_ACTIONS:
		var raw_b: Variant = cfg.get_value(section, act, defaults[act])
		if typeof(raw_b) == TYPE_INT:
			var b := int(raw_b)
			if ALLOWED_JOY_BUTTONS.has(b) and not used_btns.has(b):
				loaded[act] = b
				used_btns[b] = true
				continue
		_joy_bindings[profile] = defaults.duplicate()
		return
	_joy_bindings[profile] = loaded

func save_all_settings() -> bool:
	var cfg := ConfigFile.new()
	# Load first to preserve LocalizationManager's [localization] and [onboarding] keys!
	var load_err := cfg.load(SETTINGS_PATH)
	if load_err != OK and load_err != ERR_FILE_NOT_FOUND:
		push_error("Cannot safely update game_settings.cfg")
		save_failed.emit()
		return false

	for bus_key: String in ["Master", "BGM", "SFX"]:
		cfg.set_value("audio", bus_key, float(_volumes[bus_key]))
		cfg.set_value("audio", bus_key + "_muted", bool(_muted[bus_key]))

	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "vsync", vsync_enabled)
	cfg.set_value("display", "width", resolution.x)
	cfg.set_value("display", "height", resolution.y)

	cfg.set_value("gameplay", "default_vs_stocks", default_vs_stocks)
	cfg.set_value("gameplay", "default_vs_time_limit", default_vs_time_limit)
	cfg.set_value("gameplay", "training_auto_regen", training_auto_regen)

	for act: String in KB_ACTIONS:
		cfg.set_value("controls_kb_p1", act, int(_kb_bindings[PROFILE_KB_P1][act]))
		cfg.set_value("controls_kb_p2", act, int(_kb_bindings[PROFILE_KB_P2][act]))

	for act: String in JOY_ACTIONS:
		cfg.set_value("controls_joy_p1", act, int(_joy_bindings[PROFILE_JOY_P1][act]))
		cfg.set_value("controls_joy_p2", act, int(_joy_bindings[PROFILE_JOY_P2][act]))

	var save_err := cfg.save(SETTINGS_PATH)
	if save_err != OK or not _save_audio_cfg_unmuted_levels():
		save_failed.emit()
		return false
	return true

func _save_audio_cfg_unmuted_levels() -> bool:
	# Keep AudioManager's user://audio_settings.cfg aligned with unmuted slider levels
	var acfg := ConfigFile.new()
	for bus_key: String in ["Master", "BGM", "SFX"]:
		acfg.set_value("audio", bus_key, float(_volumes[bus_key]))
	return acfg.save("user://audio_settings.cfg") == OK

func apply_all_runtime_settings() -> void:
	apply_audio_settings()
	apply_display_settings()
	apply_gameplay_settings()
	sync_godot_input_map()

# ==============================================================================
# A. AUDIO SETTINGS
# ==============================================================================

func get_bus_volume(bus_name: String) -> float:
	return float(_volumes.get(bus_name, 1.0))

func is_bus_muted(bus_name: String) -> bool:
	return bool(_muted.get(bus_name, false))

func set_bus_volume(bus_name: String, linear_val: float, persist: bool = true) -> void:
	if not _volumes.has(bus_name):
		return
	var clamped := clampf(linear_val, 0.0, 1.0)
	_volumes[bus_name] = clamped
	if clamped > 0.001 and bool(_muted.get(bus_name, false)):
		_muted[bus_name] = false
	_apply_single_bus(bus_name)
	if persist:
		save_all_settings()
	settings_changed.emit("audio")

func set_bus_muted(bus_name: String, muted: bool, persist: bool = true) -> void:
	if not _muted.has(bus_name):
		return
	_muted[bus_name] = muted
	_apply_single_bus(bus_name)
	if persist:
		save_all_settings()
	settings_changed.emit("audio")

func _apply_single_bus(bus_name: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	var effective := 0.0 if bool(_muted.get(bus_name, false)) else float(_volumes.get(bus_name, 1.0))
	_syncing_audio = true
	if am and am.has_method("set_bus_volume_linear"):
		am.call("set_bus_volume_linear", StringName(bus_name), effective, false)
	else:
		var idx := AudioServer.get_bus_index(StringName(bus_name))
		if idx != -1:
			AudioServer.set_bus_mute(idx, effective <= 0.001)
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(effective, 0.001)))
	_syncing_audio = false

func apply_audio_settings() -> void:
	for bus_key: String in ["Master", "BGM", "SFX"]:
		_apply_single_bus(bus_key)

func _on_external_audio_bus_changed(bus_name: StringName, linear: float) -> void:
	if _syncing_audio:
		return
	var key := String(bus_name)
	if _volumes.has(key):
		_volumes[key] = clampf(linear, 0.0, 1.0)
		_muted[key] = (linear <= 0.001)
		save_all_settings()
		settings_changed.emit("audio")

# ==============================================================================
# B. DISPLAY SETTINGS
# ==============================================================================

func set_display_config(is_fullscreen: bool, target_res: Vector2i, use_vsync: bool, persist: bool = true) -> void:
	fullscreen = is_fullscreen
	if SUPPORTED_RESOLUTIONS.has(target_res):
		resolution = target_res
	vsync_enabled = use_vsync
	apply_display_settings()
	if persist:
		save_all_settings()
	settings_changed.emit("display")

func apply_display_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	)
	if fullscreen:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		var screen_idx := DisplayServer.window_get_current_screen()
		var usable_rect := DisplayServer.screen_get_usable_rect(screen_idx)
		var target := resolution
		if usable_rect.size.x > 0 and usable_rect.size.y > 0:
			var scale_factor := minf(1.0, minf(float(usable_rect.size.x) / target.x, float(usable_rect.size.y) / target.y))
			target = Vector2i(Vector2(target) * scale_factor)
		DisplayServer.window_set_size(target)
		if usable_rect.size.x > 0 and usable_rect.size.y > 0:
			var pos := usable_rect.position + (usable_rect.size - target) / 2
			pos.x = maxi(pos.x, usable_rect.position.x)
			pos.y = maxi(pos.y, usable_rect.position.y)
			DisplayServer.window_set_position(pos)

# ==============================================================================
# C. CONTROLS & REBINDING (WITH CONFLICT VALIDATION)
# ==============================================================================

func _valid_key(k: int) -> bool:
	return k > 0 and k < KEY_UNKNOWN and not RESERVED_KEYS.has(k) and not OS.get_keycode_string(k as Key).is_empty()

func key_label(profile: String, action: String) -> String:
	return format_key_name(get_keyboard_binding(profile, action))

func direction_label(profile: String) -> String:
	var parts := PackedStringArray()
	for action in ["jump", "move_left", "down", "move_right"]:
		parts.append(key_label(profile, action))
	return "".join(parts) if "".join(parts).length() == 4 else "/".join(parts)

func get_keyboard_binding(profile: String, action: String) -> int:
	var p: Dictionary = _kb_bindings.get(profile, DEFAULT_KB_P1)
	return int(p.get(action, DEFAULT_KB_P1.get(action, KEY_F)))

func get_keyboard_profile_map(profile: String) -> Dictionary:
	return (_kb_bindings.get(profile, DEFAULT_KB_P1) as Dictionary).duplicate()

func get_joypad_binding(profile: String, action: String) -> int:
	var p: Dictionary = _joy_bindings.get(profile, DEFAULT_JOY_P1)
	return int(p.get(action, DEFAULT_JOY_P1.get(action, JOY_BUTTON_A)))

func get_joypad_profile_map(profile: String) -> Dictionary:
	return (_joy_bindings.get(profile, DEFAULT_JOY_P1) as Dictionary).duplicate()

func rebind_keyboard_action(profile: String, action: String, physical_key: int, persist: bool = true) -> Dictionary:
	if not _kb_bindings.has(profile) or not KB_ACTIONS.has(action):
		return {"ok": false, "reason": "invalid_target"}
	if not _valid_key(physical_key):
		return {"ok": false, "reason": "reserved", "key_name": format_key_name(physical_key)}

	var cur_map: Dictionary = _kb_bindings[profile]
	if int(cur_map.get(action, -1)) == physical_key:
		return {"ok": true, "unchanged": true}

	# 1. Same-player conflict check
	for other_act: String in KB_ACTIONS:
		if other_act != action and int(cur_map[other_act]) == physical_key:
			return {
				"ok": false,
				"reason": "conflict_same_player",
				"conflict_profile": profile,
				"conflict_action": other_act,
				"key_name": format_key_name(physical_key)
			}

	# 2. Cross-player keyboard conflict check (P1 Keyboard vs P2 Keyboard share physical keyboard)
	var other_profile := PROFILE_KB_P2 if profile == PROFILE_KB_P1 else PROFILE_KB_P1
	var other_map: Dictionary = _kb_bindings[other_profile]
	for other_act: String in KB_ACTIONS:
		if int(other_map[other_act]) == physical_key:
			return {
				"ok": false,
				"reason": "conflict_other_player",
				"conflict_profile": other_profile,
				"conflict_action": other_act,
				"key_name": format_key_name(physical_key)
			}

	cur_map[action] = physical_key
	sync_godot_input_map()
	if persist:
		save_all_settings()
	bindings_changed.emit(profile)
	settings_changed.emit("controls")
	return {"ok": true}

func rebind_joypad_action(profile: String, action: String, joy_button: int, persist: bool = true) -> Dictionary:
	if not _joy_bindings.has(profile) or not JOY_ACTIONS.has(action):
		return {"ok": false, "reason": "invalid_target"}
	if not ALLOWED_JOY_BUTTONS.has(joy_button):
		return {"ok": false, "reason": "reserved", "button_name": format_joy_button_name(joy_button)}

	var cur_map: Dictionary = _joy_bindings[profile]
	if int(cur_map.get(action, -1)) == joy_button:
		return {"ok": true, "unchanged": true}

	# Conflict check ONLY within the same controller profile (P1 Controller never conflicts with P2 Controller!)
	for other_act: String in JOY_ACTIONS:
		if other_act != action and int(cur_map[other_act]) == joy_button:
			return {
				"ok": false,
				"reason": "conflict_same_controller",
				"conflict_profile": profile,
				"conflict_action": other_act,
				"button_name": format_joy_button_name(joy_button)
			}

	cur_map[action] = joy_button
	sync_godot_input_map()
	if persist:
		save_all_settings()
	bindings_changed.emit(profile)
	settings_changed.emit("controls")
	return {"ok": true}

func reset_control_profile(profile: String, persist: bool = true) -> Dictionary:
	match profile:
		PROFILE_KB_P1:
			# Verify P2 hasn't claimed one of P1's default keys; if so, report or reset cleanly
			var p2_used := {}
			for a: String in KB_ACTIONS:
				p2_used[int(_kb_bindings[PROFILE_KB_P2][a])] = a
			for a: String in KB_ACTIONS:
				var def_k: int = int(DEFAULT_KB_P1[a])
				if p2_used.has(def_k):
					return {"ok": false, "reason": "conflict_other_player", "conflict_profile": PROFILE_KB_P2, "conflict_action": str(p2_used[def_k]), "key_name": format_key_name(def_k)}
			_kb_bindings[PROFILE_KB_P1] = DEFAULT_KB_P1.duplicate()
		PROFILE_KB_P2:
			var p1_used := {}
			for a: String in KB_ACTIONS:
				p1_used[int(_kb_bindings[PROFILE_KB_P1][a])] = a
			for a: String in KB_ACTIONS:
				var def_k: int = int(DEFAULT_KB_P2[a])
				if p1_used.has(def_k):
					return {"ok": false, "reason": "conflict_other_player", "conflict_profile": PROFILE_KB_P1, "conflict_action": str(p1_used[def_k]), "key_name": format_key_name(def_k)}
			_kb_bindings[PROFILE_KB_P2] = DEFAULT_KB_P2.duplicate()
		PROFILE_JOY_P1:
			_joy_bindings[PROFILE_JOY_P1] = DEFAULT_JOY_P1.duplicate()
		PROFILE_JOY_P2:
			_joy_bindings[PROFILE_JOY_P2] = DEFAULT_JOY_P2.duplicate()
		_:
			return {"ok": false, "reason": "invalid_target"}

	sync_godot_input_map()
	if persist:
		save_all_settings()
	bindings_changed.emit(profile)
	settings_changed.emit("controls")
	return {"ok": true}

func sync_godot_input_map() -> void:
	var p1_kb: Dictionary = _kb_bindings[PROFILE_KB_P1]
	var p2_kb: Dictionary = _kb_bindings[PROFILE_KB_P2]
	var p1_joy: Dictionary = _joy_bindings[PROFILE_JOY_P1]

	_replace_action_bindings(&"p1_move_left", [int(p1_kb["move_left"])], [JOY_BUTTON_DPAD_LEFT], [JOY_AXIS_LEFT_X, -1.0])
	_replace_action_bindings(&"p1_move_right", [int(p1_kb["move_right"])], [JOY_BUTTON_DPAD_RIGHT], [JOY_AXIS_LEFT_X, 1.0])
	_replace_action_bindings(&"p1_jump", [int(p1_kb["jump"]), KEY_SPACE], [int(p1_joy["jump"])], [])
	_replace_action_bindings(&"p1_up", [int(p1_kb["jump"])], [JOY_BUTTON_DPAD_UP], [JOY_AXIS_LEFT_Y, -1.0])
	_replace_action_bindings(&"p1_down", [int(p1_kb["down"])], [JOY_BUTTON_DPAD_DOWN], [JOY_AXIS_LEFT_Y, 1.0])
	_replace_action_bindings(&"p1_attack", [int(p1_kb["attack"])], [int(p1_joy["attack"])], [])
	_replace_action_bindings(&"p1_dodge", [int(p1_kb["dodge"])], [int(p1_joy["dodge"])], [])

	_replace_action_bindings(&"p2_move_left", [int(p2_kb["move_left"])], [], [])
	_replace_action_bindings(&"p2_move_right", [int(p2_kb["move_right"])], [], [])
	_replace_action_bindings(&"p2_jump", [int(p2_kb["jump"])], [], [])
	_replace_action_bindings(&"p2_up", [int(p2_kb["jump"])], [], [])
	_replace_action_bindings(&"p2_down", [int(p2_kb["down"])], [], [])
	_replace_action_bindings(&"p2_attack", [int(p2_kb["attack"])], [], [])
	_replace_action_bindings(&"p2_dodge", [int(p2_kb["dodge"])], [], [])

	# Keep universal UI navigation actions aligned with built-in arrows/enter/gamepad + active P1/P2 keys
	_sync_ui_action_keys(&"ui_left", [KEY_LEFT, int(p1_kb["move_left"]), int(p2_kb["move_left"])])
	_sync_ui_action_keys(&"ui_right", [KEY_RIGHT, int(p1_kb["move_right"]), int(p2_kb["move_right"])])
	_sync_ui_action_keys(&"ui_up", [KEY_UP, int(p1_kb["jump"]), int(p2_kb["jump"])])
	_sync_ui_action_keys(&"ui_down", [KEY_DOWN, int(p1_kb["down"]), int(p2_kb["down"])])
	_sync_ui_action_keys(&"ui_accept", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, int(p1_kb["attack"]), int(p2_kb["attack"])])

func _sync_ui_action_keys(action: StringName, desired_keys: Array) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action).duplicate():
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	var added := {}
	for k_val in desired_keys:
		var k := int(k_val)
		if k <= 0 or added.has(k):
			continue
		added[k] = true
		var kev := InputEventKey.new()
		kev.physical_keycode = k as Key
		InputMap.action_add_event(action, kev)

func _replace_action_bindings(action: StringName, keys: Array, joy_btns: Array, axis_pair: Array) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	for k_val in keys:
		var kev := InputEventKey.new()
		kev.physical_keycode = int(k_val) as Key
		InputMap.action_add_event(action, kev)
	for b_val in joy_btns:
		var jev := InputEventJoypadButton.new()
		jev.device = 0
		jev.button_index = int(b_val) as JoyButton
		InputMap.action_add_event(action, jev)
	if axis_pair.size() == 2:
		var mev := InputEventJoypadMotion.new()
		mev.device = 0
		mev.axis = int(axis_pair[0]) as JoyAxis
		mev.axis_value = float(axis_pair[1])
		InputMap.action_add_event(action, mev)

# ==============================================================================
# D. GAMEPLAY SETTINGS & FULL RESET
# ==============================================================================

func set_default_vs_stocks(stocks: int, persist: bool = true) -> void:
	if not STOCK_CHOICES.has(stocks):
		return
	default_vs_stocks = stocks
	var gm := get_node_or_null("/root/GameManager")
	if gm and _can_apply_vs_defaults():
		gm.call("set_stocks", stocks)
	if persist:
		save_all_settings()
	settings_changed.emit("gameplay")

func set_default_vs_time_limit(seconds: int, persist: bool = true) -> void:
	var norm := -1 if seconds <= 0 else seconds
	if not TIMER_CHOICES.has(norm):
		return
	default_vs_time_limit = norm
	var gm := get_node_or_null("/root/GameManager")
	if gm and _can_apply_vs_defaults():
		gm.call("set_time_limit", norm)
	if persist:
		save_all_settings()
	settings_changed.emit("gameplay")

func set_training_auto_regen(enabled: bool, persist: bool = true) -> void:
	training_auto_regen = enabled
	var gm := get_node_or_null("/root/GameManager")
	if gm:
		gm.set("training_auto_regen", enabled)
	if persist:
		save_all_settings()
	settings_changed.emit("gameplay")

func _can_apply_vs_defaults() -> bool:
	# Changing preferences during pause must not change a rematch.
	var scene := get_tree().current_scene
	return not scene or scene.scene_file_path in ["res://src/ui/MainMenu.tscn", "res://src/ui/OpeningVideoScene.tscn", "res://src/ui/TitleScreen.tscn"]

func apply_gameplay_settings() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm:
		gm.set("training_auto_regen", training_auto_regen)
		if _can_apply_vs_defaults():
			gm.call("set_stocks", default_vs_stocks)
			gm.call("set_time_limit", default_vs_time_limit)

func reset_all_settings() -> void:
	_volumes = DEFAULT_AUDIO.duplicate()
	_muted = {"Master": false, "BGM": false, "SFX": false}
	fullscreen = true
	resolution = Vector2i(1280, 720)
	vsync_enabled = true
	default_vs_stocks = 3
	default_vs_time_limit = 99
	training_auto_regen = true
	_kb_bindings[PROFILE_KB_P1] = DEFAULT_KB_P1.duplicate()
	_kb_bindings[PROFILE_KB_P2] = DEFAULT_KB_P2.duplicate()
	_joy_bindings[PROFILE_JOY_P1] = DEFAULT_JOY_P1.duplicate()
	_joy_bindings[PROFILE_JOY_P2] = DEFAULT_JOY_P2.duplicate()

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("set_locale"):
		lm.call("set_locale", "en", true)

	apply_all_runtime_settings()
	save_all_settings()
	for prof in [PROFILE_KB_P1, PROFILE_KB_P2, PROFILE_JOY_P1, PROFILE_JOY_P2]:
		bindings_changed.emit(prof)
	settings_changed.emit("all")

# ==============================================================================
# DISPLAY FORMATTING HELPERS
# ==============================================================================

static func format_key_name(keycode: int) -> String:
	if keycode <= 0:
		return "UNBOUND"
	match keycode:
		KEY_SHIFT: return "SHIFT"
		KEY_CTRL: return "CTRL"
		KEY_ALT: return "ALT"
		KEY_SPACE: return "SPACE"
		KEY_ENTER, KEY_KP_ENTER: return "ENTER"
		KEY_ESCAPE: return "ESC"
		KEY_UP: return "UP ARROW"
		KEY_DOWN: return "DOWN ARROW"
		KEY_LEFT: return "LEFT ARROW"
		KEY_RIGHT: return "RIGHT ARROW"
		KEY_SEMICOLON: return ";"
		KEY_APOSTROPHE: return "'"
		KEY_COMMA: return ","
		KEY_PERIOD: return "."
		KEY_SLASH: return "/"
		KEY_BACKSLASH: return "\\"
		KEY_BRACKETLEFT: return "["
		KEY_BRACKETRIGHT: return "]"
		KEY_MINUS: return "-"
		KEY_EQUAL: return "="
	var s := OS.get_keycode_string(keycode as Key).strip_edges().to_upper()
	return s if not s.is_empty() else ("KEY %d" % keycode)

static func format_joy_button_name(btn_idx: int) -> String:
	match btn_idx:
		JOY_BUTTON_A: return "A / CROSS"
		JOY_BUTTON_B: return "B / CIRCLE"
		JOY_BUTTON_X: return "X / SQUARE"
		JOY_BUTTON_Y: return "Y / TRIANGLE"
		JOY_BUTTON_LEFT_SHOULDER: return "LB / L1"
		JOY_BUTTON_RIGHT_SHOULDER: return "RB / R1"
		JOY_BUTTON_LEFT_STICK: return "L3 (LEFT STICK)"
		JOY_BUTTON_RIGHT_STICK: return "R3 (RIGHT STICK)"
		JOY_BUTTON_START: return "START / OPTIONS"
		JOY_BUTTON_BACK: return "BACK / SHARE"
		JOY_BUTTON_DPAD_UP: return "D-PAD UP"
		JOY_BUTTON_DPAD_DOWN: return "D-PAD DOWN"
		JOY_BUTTON_DPAD_LEFT: return "D-PAD LEFT"
		JOY_BUTTON_DPAD_RIGHT: return "D-PAD RIGHT"
	return "BUTTON %d" % btn_idx

static func get_action_display_name(action: String, is_id: bool) -> String:
	match action:
		"move_left": return "GERAK KIRI" if is_id else "MOVE LEFT"
		"move_right": return "GERAK KANAN" if is_id else "MOVE RIGHT"
		"jump": return "LOMPAT / ATAS" if is_id else "JUMP / UP"
		"down": return "TURUN / JONGKOK" if is_id else "CROUCH / DROP"
		"attack": return "SERANG" if is_id else "ATTACK"
		"dodge": return "TANGKIS / DASH" if is_id else "BLOCK / DASH"
	return action.to_upper()
