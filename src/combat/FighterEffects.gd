class_name FighterEffects
extends CanvasLayer
## World-space VFX manager for Effekseer combat effects and sustained fighter auras.
## Only gameplay signals can start or stop an effect.

const EMITTER := &"EffekseerEmitter2D"

const PROFILES := {
	"aron": {
		"root": "res://assets/vfx/aron/",
		"prefix": "VFX_Aron",
		"impact_sizes": [32.0, 39.0, 54.0],
		"dash_size": 57.0,
		"dash_offset": Vector2(22.0, -40.0),
		"lift_size": 51.0,
		"lift_offset": Vector2(0.0, 3.0),
	},
	"butler": {
		"root": "res://assets/vfx/butler/",
		"prefix": "VFX_Butler",
		"impact_sizes": [34.0, 42.0, 58.0],
		"dash_size": 56.0,
		"dash_offset": Vector2(20.0, -42.0),
		"lift_size": 50.0,
		"lift_offset": Vector2(0.0, 3.0),
	},
	"kemet": {
		"root": "res://assets/vfx/kemet/",
		"prefix": "VFX_Kemet",
		"impact_sizes": [35.0, 44.0, 60.0],
		"dash_size": 55.0,
		"dash_offset": Vector2(22.0, -36.0),
		"lift_size": 48.0,
		"lift_offset": Vector2(0.0, 2.0),
	},
	"rin": {
		"root": "res://assets/vfx/rin/",
		"prefix": "VFX_Rin",
		"impact_sizes": [35.0, 43.0, 60.0],
		"dash_size": 56.0,
		"dash_offset": Vector2(18.0, -42.0),
		"lift_size": 52.0,
		"lift_offset": Vector2(0.0, 3.0),
	},
	"mike": {
		"root": "res://assets/vfx/mike/",
		"prefix": "VFX_Mike",
		"impact_sizes": [34.0, 42.0, 58.0],
		"dash_size": 56.0,
		"dash_offset": Vector2(20.0, -40.0),
		"lift_size": 50.0,
		"lift_offset": Vector2(0.0, 3.0),
	},
	"muslan": {
		"root": "res://assets/vfx/muslan/",
		"prefix": "VFX_Muslan",
		"impact_sizes": [34.0, 42.0, 58.0],
		"dash_size": 56.0,
		"dash_offset": Vector2(20.0, -40.0),
		"lift_size": 50.0,
		"lift_offset": Vector2(0.0, 3.0),
	},
	"om_hami": {
		"root": "res://assets/vfx/om_hami/",
		"prefix": "VFX_OmHami",
		"impact_sizes": [35.0, 44.0, 60.0],
		"dash_size": 58.0,
		"dash_offset": Vector2(20.0, -40.0),
		"lift_size": 52.0,
		"lift_offset": Vector2(0.0, 3.0),
	},
	"sunkibo": {
		"root": "res://assets/vfx/sunkibo/",
		"prefix": "VFX_Sunkibo",
		"impact_sizes": [35.0, 44.0, 60.0],
		"dash_size": 56.0,
		"dash_offset": Vector2(20.0, -40.0),
		"lift_size": 52.0,
		"lift_offset": Vector2(0.0, 3.0),
		"aura": {
			"key": &"Aura",
			"size": 44.0,
			"offset": Vector2(0.0, -42.0),
			"follow_facing": false,
			"attack_speed": 1.6,
		},
	},
	"the_first_fallen": {
		"root": "res://assets/vfx/the_first_fallen/",
		"prefix": "VFX_Fallen",
		"impact_keys": [&"P1Impact", &"P2Impact"],
		"impact_sizes": [44.0, 54.0, 72.0],
		"dash_size": 68.0,
		"dash_offset": Vector2(0.0, -55.0),
		"lift_size": 60.0,
		"lift_offset": Vector2(0.0, 4.0),
		"extra_keys": [&"Phase2Burst", &"Warp"],
		"aura": {
			"key": &"Aura",
			"size": 58.0,
			"offset": Vector2(0.0, -58.0),
			"follow_facing": false,
			"attack_speed": 1.45,
		},
	},
}

const DEFAULT_KEYS := [&"Impact", &"Dash", &"Lift"]

var _effects: Dictionary = {}       # char_key -> { effect_key -> Resource }
var _anchors: Dictionary = {}       # emitter -> Transform2D
var _fighter_keys: Dictionary = {}  # fighter -> char_key
var _auras: Dictionary = {}         # fighter -> { emitter, config, active }


func _ready() -> void:
	# Effekseer 2D needs an unscaled canvas. Project world points below the HUD.
	process_priority = 100


func _process(_delta: float) -> void:
	var camera := get_viewport().get_canvas_transform()
	for emitter: Node2D in _anchors.keys():
		if is_instance_valid(emitter):
			emitter.transform = camera * _anchors[emitter]
		else:
			_anchors.erase(emitter)

	for fighter in _auras.keys():
		var data: Dictionary = _auras[fighter]
		var emitter: Node2D = data["emitter"]
		if not is_instance_valid(fighter) or not is_instance_valid(emitter):
			if is_instance_valid(emitter):
				emitter.queue_free()
			_auras.erase(fighter)
			continue
		var cfg: Dictionary = data["config"]
		var off: Vector2 = cfg.get("offset", Vector2.ZERO)
		if cfg.get("follow_facing", false):
			off.x *= float(fighter.facing_direction)
		var size: float = float(cfg.get("size", 40.0))
		var anchor := Transform2D(0.0, Vector2.ONE * size, 0.0, fighter.global_position + off)
		emitter.transform = camera * anchor
		if cfg.has("attack_speed"):
			var target_speed: float = float(cfg["attack_speed"]) if fighter.current_state == FighterBase.State.ATTACK else 1.0
			emitter.set("speed", target_speed)
		if data.get("active", false) and fighter.current_state != FighterBase.State.DEAD:
			if emitter.has_method("is_playing") and not bool(emitter.call("is_playing")):
				emitter.call("play")


func track(fighter: FighterBase, char_key: String) -> void:
	if not is_instance_valid(fighter) or char_key.is_empty():
		return
	if not PROFILES.has(char_key):
		return
	_fighter_keys[fighter] = char_key
	var profile: Dictionary = PROFILES[char_key]
	var loaded := _load_profile(char_key)

	if not fighter.state_changed.is_connected(_on_state.bind(fighter, char_key)):
		fighter.state_changed.connect(_on_state.bind(fighter, char_key))
	if not fighter.jumped.is_connected(_on_jump.bind(fighter, char_key)):
		fighter.jumped.connect(_on_jump.bind(fighter, char_key))

	if ClassDB.can_instantiate(EMITTER) and loaded.has(&"Lift"):
		fighter.has_effekseer_lift_vfx = true

	if fighter is TheFirstFallen:
		if not fighter.phase_2_shockwave_triggered.is_connected(_on_boss_phase2.bind(char_key)):
			fighter.phase_2_shockwave_triggered.connect(_on_boss_phase2.bind(char_key))
		if not fighter.void_warp_triggered.is_connected(_on_boss_warp.bind(char_key)):
			fighter.void_warp_triggered.connect(_on_boss_warp.bind(char_key))

	if ClassDB.can_instantiate(EMITTER) and profile.has("aura"):
		var aura_cfg: Dictionary = profile["aura"]
		var aura_key: StringName = aura_cfg.get("key", &"Aura")
		if loaded.has(aura_key):
			_attach_aura(fighter, char_key, aura_key, loaded[aura_key], aura_cfg)


func impact(attacker: FighterBase, point: Vector2, step: int, direction: Vector2) -> bool:
	if not is_instance_valid(attacker):
		return false
	var char_key: String = str(_fighter_keys.get(attacker, ""))
	if char_key.is_empty() or not PROFILES.has(char_key):
		return false
	var profile: Dictionary = PROFILES[char_key]
	var key: StringName = &"Impact"
	if attacker is TheFirstFallen:
		key = &"P2Impact" if attacker.current_phase == TheFirstFallen.BossPhase.PHASE_2_BEAST else &"P1Impact"
	var sizes: Array = profile.get("impact_sizes", [34.0, 42.0, 58.0])
	var idx := clampi(step, 1, sizes.size()) - 1
	var size: float = float(sizes[idx])
	return _emit(char_key, key, point, size, false, direction.angle(), 0.7)


func has_aura(fighter: FighterBase) -> bool:
	return _auras.has(fighter) and is_instance_valid(_auras[fighter]["emitter"])


func is_aura_active(fighter: FighterBase) -> bool:
	if not has_aura(fighter):
		return false
	return bool(_auras[fighter].get("active", false))


func get_aura_emitter(fighter: FighterBase) -> Node2D:
	if not has_aura(fighter):
		return null
	return _auras[fighter]["emitter"]


func _load_profile(char_key: String) -> Dictionary:
	if _effects.has(char_key):
		return _effects[char_key]
	var loaded: Dictionary = {}
	_effects[char_key] = loaded
	if not ClassDB.can_instantiate(EMITTER):
		return loaded
	var profile: Dictionary = PROFILES[char_key]
	var root: String = str(profile["root"])
	var prefix: String = str(profile["prefix"])
	var keys: Array = []
	if profile.has("impact_keys"):
		keys.append_array(profile["impact_keys"])
		keys.append(&"Dash")
		keys.append(&"Lift")
	else:
		keys.append_array(DEFAULT_KEYS)
	if profile.has("extra_keys"):
		keys.append_array(profile["extra_keys"])
	if profile.has("aura"):
		keys.append(profile["aura"].get("key", &"Aura"))

	for key: StringName in keys:
		var path := root + "%s%s.efkefc" % [prefix, String(key)]
		if ResourceLoader.exists(path):
			var res := load(path)
			if res:
				loaded[key] = res
	return loaded


func _attach_aura(fighter: FighterBase, char_key: String, key: StringName, res: Resource, cfg: Dictionary) -> void:
	var emitter := ClassDB.instantiate(EMITTER) as Node2D
	emitter.set("autoplay", false)
	emitter.set("autofree", false)
	emitter.set("effect", res)
	emitter.name = "%s%s" % [char_key.capitalize().replace(" ", ""), String(key)]
	var off: Vector2 = cfg.get("offset", Vector2.ZERO)
	if cfg.get("follow_facing", false):
		off.x *= float(fighter.facing_direction)
	var size: float = float(cfg.get("size", 40.0))
	var anchor := Transform2D(0.0, Vector2.ONE * size, 0.0, fighter.global_position + off)
	emitter.transform = get_viewport().get_canvas_transform() * anchor
	add_child(emitter)
	emitter.call("play")
	_auras[fighter] = {
		"emitter": emitter,
		"config": cfg,
		"active": true,
	}
	fighter.tree_exiting.connect(_on_aura_fighter_exiting.bind(fighter), CONNECT_ONE_SHOT)


func _on_aura_fighter_exiting(fighter: FighterBase) -> void:
	if _auras.has(fighter):
		var em: Node2D = _auras[fighter]["emitter"]
		_auras.erase(fighter)
		if is_instance_valid(em):
			em.queue_free()


func _on_emitter_exiting(emitter: Node2D) -> void:
	_anchors.erase(emitter)


func _on_state(previous: int, current: int, fighter: FighterBase, char_key: String) -> void:
	if not is_instance_valid(fighter):
		return
	var profile: Dictionary = PROFILES.get(char_key, {})
	if current == FighterBase.State.DASH and previous != current:
		var offset: Vector2 = profile.get("dash_offset", Vector2(22.0, -40.0))
		var center := fighter.global_position + Vector2(offset.x * float(fighter.facing_direction), offset.y)
		var size: float = float(profile.get("dash_size", 56.0))
		_emit(char_key, &"Dash", center, size, fighter.facing_direction < 0, 0.0, 0.65)

	if _auras.has(fighter):
		var data: Dictionary = _auras[fighter]
		var emitter: Node2D = data["emitter"]
		if is_instance_valid(emitter):
			if current == FighterBase.State.DEAD and previous != FighterBase.State.DEAD:
				data["active"] = false
				if emitter.has_method("stop_root"):
					emitter.call("stop_root")
				elif emitter.has_method("stop"):
					emitter.call("stop")
			elif current != FighterBase.State.DEAD and not bool(data.get("active", false)):
				data["active"] = true
				emitter.call("play")


func _on_jump(second: bool, fighter: FighterBase, char_key: String) -> void:
	if not second or not is_instance_valid(fighter):
		return
	var profile: Dictionary = PROFILES.get(char_key, {})
	var offset: Vector2 = profile.get("lift_offset", Vector2(0.0, 3.0))
	var size: float = float(profile.get("lift_size", 50.0))
	_emit(char_key, &"Lift", fighter.global_position + offset, size, false, 0.0, 0.7)


func _on_boss_phase2(origin: Vector2, char_key: String) -> void:
	_emit(char_key, &"Phase2Burst", origin, 88.0, false, 0.0, 1.4)


func _on_boss_warp(origin: Vector2, char_key: String) -> void:
	_emit(char_key, &"Warp", origin, 64.0, false, 0.0, 0.9)


func _emit(char_key: String, key: StringName, point: Vector2, size: float, mirror := false, angle := 0.0, ttl := 0.65) -> bool:
	var loaded: Dictionary = _effects.get(char_key, {})
	var res: Resource = loaded.get(key)
	if not res or not ClassDB.can_instantiate(EMITTER):
		return false
	var emitter := ClassDB.instantiate(EMITTER) as Node2D
	emitter.set("autoplay", false)
	emitter.set("autofree", true)
	emitter.set("effect", res)
	emitter.set("flip_h", mirror)
	var anchor := Transform2D(angle, Vector2.ONE * size, 0.0, point)
	_anchors[emitter] = anchor
	emitter.transform = get_viewport().get_canvas_transform() * anchor
	emitter.tree_exiting.connect(_on_emitter_exiting.bind(emitter), CONNECT_ONE_SHOT)
	emitter.name = "%s%s" % [char_key.capitalize().replace(" ", ""), String(key)]
	add_child(emitter)
	if key == &"Impact" or key == &"P1Impact" or key == &"P2Impact":
		emitter.add_to_group("hit_impact_effect")
	emitter.call("play")
	# A headless viewport has no render callback to finish the native effect.
	var ttl_tw := emitter.create_tween()
	ttl_tw.tween_interval(ttl)
	ttl_tw.tween_callback(emitter.queue_free)
	return true
