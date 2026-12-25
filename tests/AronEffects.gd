extends Node
## Run this scene directly at 60 physics ticks/s. Doesn't change the normal main scene.
class Controls extends PlayerInput:
	func update() -> void:
		pass

var failed := false
var controls := Controls.new()
var stage: BaseStage
var events: Array[String] = []

func _ready() -> void:
	GameManager.game_mode = "training"
	stage = preload("res://src/stages/TempleRuinStage.tscn").instantiate()
	add_child(stage)
	stage.get_node("FighterEffects").child_entered_tree.connect(_record)
	var aron: Aron = stage.fighters[0]
	var target: DummyTarget = stage.fighters[1]
	aron.player_input = controls
	await _ticks(168)
	while not aron.input_enabled:
		await _ticks(1)
	await _ticks(2)
	var fx: FighterEffects = stage.get_node("FighterEffects")
	var aron_aura := aron.get_node_or_null("AuraParticles") as GPUParticles2D
	_check("native AuraParticles active", aron_aura != null and aron_aura.emitting)
	_check("no effekseer aron aura", not fx.has_aura(aron))
	controls.jump_just_pressed = true
	await _ticks(1)
	controls.jump_just_pressed = false
	await _ticks(18)
	_check("first jump", events.is_empty())
	controls.jump_just_pressed = true
	await _ticks(1)
	controls.jump_just_pressed = false
	await _ticks(5)
	_check("double jump", events == ["Lift"])
	_check("no fallback double jump", get_tree().get_nodes_in_group("double_jump_effect").is_empty())
	await _capture("lift")
	await _ticks(68)
	controls.move_axis = 1
	controls.dodge_just_pressed = true
	await _ticks(1)
	controls.dodge_just_pressed = false
	await _ticks(5)
	_check("dash", events == ["Lift", "Dash"])
	await _capture("dash")
	controls.move_axis = 0
	await _ticks(39)
	aron.position = target.position - Vector2(220, 0)
	controls.attack_just_pressed = true
	await _ticks(1)
	controls.attack_just_pressed = false
	await _ticks(20)
	_check("miss", events.size() == 2)
	aron.position = target.position - Vector2(66, 0)
	for i in 3:
		controls.attack_just_pressed = true
		await _ticks(1)
		controls.attack_just_pressed = false
		await _ticks(9)
		_check("hit %d" % (i+1), events.count("Impact") == i+1)
		await _capture("hit%d" % (i+1))
	_check("35 damage", target.current_hp == 465)
	await _ticks(65)
	_check("cleanup", get_tree().get_nodes_in_group("hit_impact_effect").is_empty())
	# Reposition without touching collision shapes. Start falling just above the dummy.
	target.respawn_to(Vector2(640, 545))
	aron.respawn_to(Vector2(702, 518))
	aron.set_facing(-1)
	await _ticks(2)
	for i in 3:
		controls.attack_just_pressed = true
		await _ticks(1)
		controls.attack_just_pressed = false
		await _ticks(10)
		_check("air hit %d" % (i+1), events.count("Impact") == i+4)
	_check("32 damage", target.current_hp == 468)
	await _ticks(60)
	# Exercise only the stage's VFX routing. The training dummy cannot guard by itself.
	target.change_state(FighterBase.State.BLOCK)
	stage._on_hit_landed(target, CombatData.new(), aron)
	_check("guard fallback", events.count("Impact") == 6 and get_tree().get_nodes_in_group("hit_impact_effect").size() == 1)
	controls.move_axis = -1
	controls.dodge_just_pressed = true
	await _ticks(1)
	controls.dodge_just_pressed = false
	await _ticks(3)
	_check("left dash", events.count("Dash") == 2)
	await _capture("left")
	controls.move_axis = 0
	await _ticks(50)
	_check("idle emitter count=0", stage.get_node("FighterEffects").get_child_count() == 0)
	if is_instance_valid(stage):
		stage.queue_free()
	AudioManager.stop_all_audio(true)
	await _ticks(2)
	OS.delay_msec(120)
	await get_tree().process_frame
	await get_tree().process_frame
	print("ARON FX ", events, " ", "FAIL" if failed else "OK")
	get_tree().quit(1 if failed else 0)

func _record(child: Node) -> void:
	if child.is_class("EffekseerEmitter2D"):
		var effect: Resource = child.get("effect")
		var short_name := effect.resource_path.get_file().get_basename().trim_prefix("VFX_Aron")
		if short_name != "Aura":
			events.append(short_name)

func _check(label: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", label)
	failed = failed or not ok

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.godot/aron_" + label + ".png")
		await get_tree().physics_frame
