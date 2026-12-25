extends Node
## Run headless at 60 physics ticks/s to verify Phase 2 Effekseer fighters (Mike, Muslan, Om Hami, Sunkibo).

class Controls extends PlayerInput:
	func update() -> void:
		pass

const PHASE2_CHARS := [
	{"key": "mike", "prefix": "VFX_Mike", "has_aura": false, "legacy_nodes": [], "native_aura_nodes": []},
	{"key": "muslan", "prefix": "VFX_Muslan", "has_aura": false, "legacy_nodes": [], "native_aura_nodes": []},
	{"key": "om_hami", "prefix": "VFX_OmHami", "has_aura": false, "legacy_nodes": [], "native_aura_nodes": ["SmokeParticles"]},
	{"key": "sunkibo", "prefix": "VFX_Sunkibo", "has_aura": true, "legacy_nodes": ["CelestialGoldAura", "GoldSparks"], "native_aura_nodes": []},
]

var failed := false
var events: Array[String] = []
var current_prefix := ""

func _ready() -> void:
	for cfg in PHASE2_CHARS:
		await _test_fighter(cfg)
	AudioManager.stop_all_audio(true)
	await _ticks(2)
	OS.delay_msec(120)
	await get_tree().process_frame
	await get_tree().process_frame
	print("PHASE2 FX ", "FAIL" if failed else "OK")
	get_tree().quit(1 if failed else 0)

func _test_fighter(cfg: Dictionary) -> void:
	var char_key: String = cfg["key"]
	current_prefix = cfg["prefix"]
	var expect_aura: bool = cfg["has_aura"]
	var legacy_nodes: Array = cfg["legacy_nodes"]
	var native_aura_nodes: Array = cfg["native_aura_nodes"]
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

	for node_name: String in legacy_nodes:
		_check("%s no legacy %s" % [char_key, node_name], fighter.get_node_or_null(node_name) == null)

	for node_name: String in native_aura_nodes:
		var node := fighter.get_node_or_null(node_name) as GPUParticles2D
		_check("%s native %s active alive" % [char_key, node_name], node != null and node.emitting)
	if not native_aura_nodes.is_empty():
		fighter.change_state(FighterBase.State.DEAD)
		await _ticks(2)
		for node_name: String in native_aura_nodes:
			var node := fighter.get_node_or_null(node_name) as GPUParticles2D
			_check("%s native %s off dead" % [char_key, node_name], node != null and not node.emitting)
		fighter.respawn_to(fighter.global_position)
		await _ticks(2)
		for node_name: String in native_aura_nodes:
			var node := fighter.get_node_or_null(node_name) as GPUParticles2D
			_check("%s native %s resumed respawn" % [char_key, node_name], node != null and node.emitting)

	_check("%s has_effekseer_lift_vfx" % char_key, fighter.has_effekseer_lift_vfx)

	if expect_aura:
		_check("%s aura attached" % char_key, fx.has_aura(fighter))
		_check("%s aura active alive" % char_key, fx.is_aura_active(fighter))
		fighter.change_state(FighterBase.State.DEAD)
		await _ticks(2)
		_check("%s aura inactive dead" % char_key, not fx.is_aura_active(fighter))
		fighter.respawn_to(fighter.global_position)
		await _ticks(2)
		_check("%s aura resumed respawn" % char_key, fx.is_aura_active(fighter))
	else:
		_check("%s no aura" % char_key, not fx.has_aura(fighter))

	# Double jump -> Lift
	events.clear()
	controls.jump_just_pressed = true
	await _ticks(1)
	controls.jump_just_pressed = false
	await _ticks(18)
	_check("%s first jump no lift" % char_key, events.is_empty())
	controls.jump_just_pressed = true
	await _ticks(1)
	controls.jump_just_pressed = false
	await _ticks(5)
	_check("%s double jump Lift" % char_key, events == ["Lift"])
	_check("%s no fallback double jump" % char_key, get_tree().get_nodes_in_group("double_jump_effect").is_empty())

	await _ticks(68)
	# Dash -> Dash
	controls.move_axis = 1
	controls.dodge_just_pressed = true
	await _ticks(1)
	controls.dodge_just_pressed = false
	await _ticks(5)
	_check("%s dash" % char_key, events == ["Lift", "Dash"])
	controls.move_axis = 0
	await _ticks(45)

	# 3-hit ground combo -> 3 Impacts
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
		_check("%s hit %d Impact" % [char_key, i + 1], events.count("Impact") == i + 1)
		if i < 2:
			await _ticks(4)

	await _ticks(65)
	_check("%s impact cleanup" % char_key, get_tree().get_nodes_in_group("hit_impact_effect").is_empty())

	# Guard fallback
	target.change_state(FighterBase.State.BLOCK)
	stage._on_hit_landed(target, CombatData.new(), fighter)
	_check("%s guard fallback" % char_key, events.count("Impact") == 3 and get_tree().get_nodes_in_group("hit_impact_effect").size() == 1)

	await _ticks(55)
	var expected_children := 1 if expect_aura else 0
	_check("%s idle emitter count=%d" % [char_key, expected_children], fx.get_child_count() == expected_children)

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
