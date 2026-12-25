extends Node
## Run headless at 60 physics ticks/s to verify Phase 3 Final Boss Effekseer VFX (TheFirstFallen).

var failed := false
var events: Array[String] = []

func _ready() -> void:
	GameManager.game_mode = "versus"
	GameManager.active_players = [
		{"player_id": 1, "device_type": "keyboard_wasd", "device_id": -1, "character": "aron"},
		{"player_id": 2, "device_type": "ai_bot", "device_id": -1, "character": "the_first_fallen"},
	]
	var stage: BaseStage = preload("res://src/stages/TempleRuinStage.tscn").instantiate()
	add_child(stage)
	var fx: FighterEffects = stage.get_node("FighterEffects")
	fx.child_entered_tree.connect(_record)

	var boss: TheFirstFallen = stage.fighters[1]
	boss.is_boss_ai = false
	await _ticks(168)
	while not boss.input_enabled:
		await _ticks(1)
	await _ticks(2)

	_check("boss no legacy VoidParticles", boss.get_node_or_null("VoidParticles") == null)
	_check("boss has_effekseer_lift_vfx", boss.has_effekseer_lift_vfx)
	_check("boss aura attached", fx.has_aura(boss))
	_check("boss aura active alive", fx.is_aura_active(boss))
	boss.change_state(FighterBase.State.DEAD)
	await _ticks(2)
	_check("boss aura inactive dead", not fx.is_aura_active(boss))
	boss.respawn_to(boss.global_position)
	await _ticks(2)
	_check("boss aura resumed respawn", fx.is_aura_active(boss))

	events.clear()
	# Phase 1 Impact
	fx.impact(boss, boss.global_position + Vector2(60, -55), 1, Vector2.RIGHT)
	await _ticks(2)
	_check("boss P1Impact", events.count("P1Impact") == 1)

	# Lift
	boss.jumped.emit(true)
	await _ticks(2)
	_check("boss Lift", events.count("Lift") == 1)
	_check("boss no fallback double jump", get_tree().get_nodes_in_group("double_jump_effect").is_empty())

	# Dash
	boss.change_state(FighterBase.State.DASH)
	await _ticks(2)
	_check("boss Dash", events.count("Dash") == 1)

	# Anti-ring-out Warp (departure + arrival = 2)
	boss.trigger_ring_out()
	await _ticks(2)
	_check("boss Warp x2", events.count("Warp") == 2)

	# Phase 2 transformation burst
	boss.trigger_phase_2_transformation()
	await _ticks(4)
	_check("boss phase 2 active", boss.current_phase == TheFirstFallen.BossPhase.PHASE_2_BEAST)
	_check("boss Phase2Burst", events.count("Phase2Burst") == 1)

	# Phase 2 Impact
	fx.impact(boss, boss.global_position + Vector2(60, -55), 3, Vector2.RIGHT)
	await _ticks(2)
	_check("boss P2Impact", events.count("P2Impact") == 1)

	# Wait for Phase2Burst TTL (1.4s = 84 ticks) + buffer
	await _ticks(95)
	_check("boss idle emitter count=1 (Boss Aura only)", fx.get_child_count() == 1)

	if is_instance_valid(stage):
		stage.queue_free()
	AudioManager.stop_all_audio(true)
	await _ticks(2)
	OS.delay_msec(120)
	await get_tree().process_frame
	await get_tree().process_frame
	print("PHASE3 BOSS FX ", events, " ", "FAIL" if failed else "OK")
	get_tree().quit(1 if failed else 0)

func _record(child: Node) -> void:
	if child.is_class("EffekseerEmitter2D"):
		var effect: Resource = child.get("effect")
		var base := effect.resource_path.get_file().get_basename()
		if base.begins_with("VFX_Fallen"):
			var short_name := base.trim_prefix("VFX_Fallen")
			if short_name != "Aura":
				events.append(short_name)

func _check(label: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", label)
	failed = failed or not ok

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
