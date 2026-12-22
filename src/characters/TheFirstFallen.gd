class_name TheFirstFallen
extends FighterBase

## The First Fallen - Final Boss Character for Fallen Campaign Mode
## Supports Phase 1 (Armored Sovereign with Greatsword) & Phase 2 (Monstrous Beast with Void Claws)
## Features massive HP, heavy poise (absorbs knockback), anti-ring-out immunity, and challenging AI.

signal phase_changed(new_phase: int)

enum BossPhase {
	PHASE_1_ARMORED,
	PHASE_2_BEAST
}

@export var current_phase: BossPhase = BossPhase.PHASE_1_ARMORED
@export var is_boss_ai: bool = true

@onready var attack_hitbox: Hitbox = $AttackHitbox
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var void_particles: GPUParticles2D = get_node_or_null("VoidParticles")

# Boss State & AI Variables
var target_player: CharacterBody2D = null
var ai_decision_timer: float = 0.0
var ai_reaction_timer: float = 0.0
var phase_transformed: bool = false
var _is_transforming_phase_2: bool = false
var _desired_move_dir: float = 0.0
var _attack_safety_timer: float = 0.0
var combo_step: int = 0
var can_chain_combo: bool = false
var has_buffered_attack: bool = false

# Poise and Weight resistance
var knockback_resistance: float = 0.45 # Moderate poise: receives 45%-55% knockback
var _recovery_teleport_cooldown: float = 0.0
var _ai_jump_cooldown: float = 0.0

func _ready() -> void:
	fighter_name = "The First Fallen"
	if player_id <= 1:
		player_id = 2
	
	super._ready()
	
	if attack_hitbox:
		attack_hitbox.attacker_node = self
		attack_hitbox.monitoring = false
		
	apply_phase(current_phase)

func apply_phase(phase: BossPhase) -> void:
	current_phase = phase
	if not sprite:
		sprite = get_node_or_null("Sprite2D")
	if not anim_player:
		anim_player = get_node_or_null("AnimationPlayer")
	if not collision_shape:
		collision_shape = get_node_or_null("CollisionShape2D")
	if not hurtbox:
		hurtbox = get_node_or_null("Hurtbox")
	if not attack_hitbox:
		attack_hitbox = get_node_or_null("AttackHitbox")

	if phase == BossPhase.PHASE_1_ARMORED:
		max_hp = 320.0
		current_hp = max_hp
		speed = 230.0
		jump_velocity = -540.0
		knockback_resistance = 0.45
		if sprite:
			sprite.scale = Vector2(0.35, 0.35)
			sprite.position = Vector2(0, -73)
		if collision_shape:
			collision_shape.shape.height = 110.0
			collision_shape.shape.radius = 26.0
			collision_shape.position = Vector2(0, -55)
		if hurtbox and hurtbox.get_node_or_null("CollisionShape2D"):
			var hs = hurtbox.get_node("CollisionShape2D")
			hs.shape.height = 116.0
			hs.shape.radius = 30.0
			hs.position = Vector2(0, -55)
	elif phase == BossPhase.PHASE_2_BEAST:
		max_hp = 350.0
		current_hp = max_hp
		speed = 305.0
		jump_velocity = -590.0
		knockback_resistance = 0.55 # Still heavy, but can be knocked back and juggled
		if sprite:
			sprite.scale = Vector2(0.38, 0.38)
			sprite.position = Vector2(0, -79)
		if collision_shape:
			collision_shape.shape.height = 120.0
			collision_shape.shape.radius = 30.0
			collision_shape.position = Vector2(0, -60)
		if hurtbox and hurtbox.get_node_or_null("CollisionShape2D"):
			var hs = hurtbox.get_node("CollisionShape2D")
			hs.shape.height = 126.0
			hs.shape.radius = 34.0
			hs.position = Vector2(0, -60)
			
	hp_changed.emit(current_hp, max_hp)
	phase_changed.emit(current_phase)
	play_phase_anim("idle")

func _get_stage() -> BaseStage:
	var p := get_parent()
	if p is BaseStage:
		return p as BaseStage
	var tree := get_tree()
	if tree and tree.current_scene is BaseStage:
		return tree.current_scene as BaseStage
	return null

func _physics_process(delta: float) -> void:
	if _is_transforming_phase_2:
		velocity = Vector2.ZERO
		return

	if current_state == State.DEAD:
		hitstun_timer = 0.0
		var brake: float = 1600.0 if is_on_floor() else 700.0
		velocity.x = move_toward(velocity.x, 0.0, brake * delta)
		if not is_on_floor():
			velocity.y += gravity * delta
			velocity.y = minf(velocity.y, 900.0)
		move_and_slide()
		return

	if current_state == State.VICTORY:
		hitstun_timer = 0.0
		velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
		if not is_on_floor():
			velocity.y += gravity * delta
			velocity.y = minf(velocity.y, 900.0)
		move_and_slide()
		return

	if is_on_floor():
		air_jumps_left = 1

	if _recovery_teleport_cooldown > 0.0:
		_recovery_teleport_cooldown = maxf(0.0, _recovery_teleport_cooldown - delta)
	if _ai_jump_cooldown > 0.0:
		_ai_jump_cooldown = maxf(0.0, _ai_jump_cooldown - delta)

	# Handle hitstop
	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		return

	# Handle hitstun & ensure HURT state always recovers cleanly
	if hitstun_timer > 0.0:
		hitstun_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 580.0 * delta)
		if hitstun_timer <= 0.0 and current_state == State.HURT:
			change_state(State.IDLE if is_on_floor() else State.FALL)
	elif current_state == State.HURT:
		change_state(State.IDLE if is_on_floor() else State.FALL)

	# Attack state safety recovery so boss never gets stuck mid-combo
	if current_state == State.ATTACK:
		_attack_safety_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
		if _attack_safety_timer <= 0.0:
			finish_combo_animation()

	# Anti-Ring-Out Floor clamp / recovery
	_enforce_arena_bounds()

	# Gravity
	if not is_on_floor():
		velocity.y += gravity * delta
		velocity.y = minf(velocity.y, 900.0)

	# AI Decision & Movement
	if is_boss_ai:
		if input_enabled:
			_process_boss_ai(delta)
		else:
			_desired_move_dir = 0.0
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)

	move_and_slide()

	if is_on_floor():
		air_jumps_left = 1

	# State transitions based on velocity
	if current_state != State.ATTACK and current_state != State.HURT and current_state != State.DEAD and current_state != State.VICTORY:
		if is_on_floor():
			if absf(velocity.x) > 15.0:
				if current_state != State.RUN:
					change_state(State.RUN)
			else:
				if current_state != State.IDLE:
					change_state(State.IDLE)
		else:
			if velocity.y > 0.0 and current_state != State.FALL and current_state != State.WALL_SLIDE:
				change_state(State.FALL)

func _enforce_arena_bounds() -> void:
	# Emergency fallback only if boss falls deep past the kill pit (y > 680)
	if global_position.y > 680.0 and _recovery_teleport_cooldown <= 0.0:
		_recovery_teleport_cooldown = 1.5
		global_position = Vector2(clamp(global_position.x, 380.0, 900.0), 340.0)
		velocity = Vector2(0.0, -120.0)
		air_jumps_left = 1
		disable_hitbox()
		change_state(State.FALL)
		_trigger_hit_flash()

func _has_floor_ahead(dir: float, look_ahead: float = 55.0) -> bool:
	var space := get_world_2d().direct_space_state
	if not space:
		return true
	var origin := global_position + Vector2(dir * look_ahead, -16.0)
	var end := origin + Vector2(0.0, 180.0)
	var query := PhysicsRayQueryParameters2D.create(origin, end, 1)
	var hit := space.intersect_ray(query)
	return not hit.is_empty()

func _handle_pit_recovery(delta: float) -> bool:
	var pos := global_position
	var off_stage_x := (pos.x < 250.0 or pos.x > 1030.0)
	var falling_into_pit := (not is_on_floor() and pos.y > 430.0 and not _has_floor_ahead(0.0, 0.0))
	if not off_stage_x and not falling_into_pit:
		return false

	var dir_to_center: float = 1.0 if pos.x < 640.0 else -1.0
	set_facing(int(dir_to_center))
	velocity.x = move_toward(velocity.x, dir_to_center * speed * 1.15, 1600.0 * delta)

	if is_on_wall() and _ai_jump_cooldown <= 0.0:
		velocity.y = wall_jump_impulse.y
		velocity.x = dir_to_center * wall_jump_impulse.x
		_ai_jump_cooldown = 0.3
		change_state(State.JUMP)
	elif not is_on_floor() and velocity.y > 20.0 and air_jumps_left > 0 and _ai_jump_cooldown <= 0.0:
		velocity.y = jump_velocity * 0.95
		air_jumps_left -= 1
		_ai_jump_cooldown = 0.35
		change_state(State.JUMP)
	return true

func _process_boss_ai(delta: float) -> void:
	# Acquire or validate target
	if not is_instance_valid(target_player) or target_player.current_state == State.DEAD:
		var fighters = get_tree().get_nodes_in_group("fighters")
		for f in fighters:
			if f != self and f is FighterBase and f.current_state != State.DEAD:
				target_player = f
				break

	if not is_instance_valid(target_player):
		velocity.x = move_toward(velocity.x, 0, 1000.0 * delta)
		return

	# If currently attacking or in hitstun, don't override physics direction
	if current_state == State.ATTACK or current_state == State.HURT:
		return

	# Priority 1: Pit & off-stage recovery so boss never loops falling
	if _handle_pit_recovery(delta):
		return

	var to_target = target_player.global_position - global_position
	var dist_x = to_target.x
	var abs_dist_x = abs(dist_x)
	var dist_y = to_target.y
	var face_dir = 1 if dist_x >= 0 else -1

	set_facing(face_dir)

	# Priority 2: Edge guard - don't walk or lunge off the platform edge!
	if is_on_floor() and not _has_floor_ahead(float(face_dir), 52.0):
		var target_is_offstage := target_player.global_position.y > 500.0 or target_player.global_position.x < 240.0 or target_player.global_position.x > 1040.0
		if target_is_offstage or abs_dist_x > 115.0:
			var center_dir: float = 1.0 if global_position.x < 640.0 else -1.0
			_desired_move_dir = center_dir * 0.6
			velocity.x = move_toward(velocity.x, _desired_move_dir * speed, 1200.0 * delta)
			return
		else:
			_desired_move_dir = 0.0
			velocity.x = 0.0
			if ai_decision_timer <= 0.0:
				ai_decision_timer = 0.35
				start_combo()
			return

	ai_decision_timer -= delta
	ai_reaction_timer -= delta

	# React to player jumping above (only if safe floor below)
	if dist_y < -70.0 and abs_dist_x < 130.0 and is_on_floor() and ai_reaction_timer <= 0.0 and _has_floor_ahead(float(face_dir), 40.0):
		ai_reaction_timer = 0.75
		velocity.y = jump_velocity
		change_state(State.JUMP)
		get_tree().create_timer(0.18).timeout.connect(func():
			if is_inside_tree() and not _is_transforming_phase_2 and current_state != State.DEAD and current_state != State.HURT:
				start_combo()
		)
		return

	# AI Decision intervals
	if ai_decision_timer <= 0.0:
		ai_decision_timer = randf_range(0.26, 0.48) if current_phase == BossPhase.PHASE_1_ARMORED else randf_range(0.16, 0.32)

		# Range 1: Far (> 240px) -> Close in with sprint / leap
		if abs_dist_x > 240.0:
			_desired_move_dir = float(face_dir)
			if is_on_floor() and _has_floor_ahead(float(face_dir), 90.0) and randf() < (0.20 if current_phase == BossPhase.PHASE_1_ARMORED else 0.35):
				velocity.y = jump_velocity * 0.9
				change_state(State.JUMP)

		# Range 2: Mid Range (115px to 240px) -> Lunge attack or gap close
		elif abs_dist_x > 115.0:
			var aggressive_chance = 0.65 if current_phase == BossPhase.PHASE_2_BEAST else 0.45
			if randf() < aggressive_chance and _has_floor_ahead(float(face_dir), 75.0):
				_desired_move_dir = float(face_dir)
				velocity.x = face_dir * speed * 1.1
				start_combo()
				return
			else:
				_desired_move_dir = float(face_dir)

		# Range 3: Close Range (<= 115px) -> Combo or spacing backstep
		else:
			if randf() < 0.78:
				_desired_move_dir = 0.0
				start_combo()
				return
			else:
				var back_dir: float = float(-face_dir)
				if _has_floor_ahead(back_dir, 55.0):
					_desired_move_dir = back_dir * 0.85
				else:
					_desired_move_dir = 0.0

	# Continuously apply horizontal chase/spacing movement between decision ticks
	if current_state != State.ATTACK and current_state != State.HURT:
		velocity.x = move_toward(velocity.x, _desired_move_dir * speed, 1550.0 * delta)

func start_combo() -> void:
	if current_state == State.ATTACK or current_state == State.HURT or current_state == State.DEAD:
		return
		
	combo_step = 1
	has_buffered_attack = false
	can_chain_combo = false
	change_state(State.ATTACK)
	_play_combo_step(1)

func _advance_combo() -> void:
	can_chain_combo = false
	has_buffered_attack = false
	combo_step += 1
	if combo_step > 3:
		finish_combo_animation()
		return
	_play_combo_step(combo_step)

func _play_combo_step(step: int) -> void:
	_attack_safety_timer = 0.85
	var step_speed = 130.0 if current_phase == BossPhase.PHASE_1_ARMORED else 210.0
	if step == 3:
		step_speed *= 1.35
	if is_on_floor() and not _has_floor_ahead(float(facing_direction), 55.0):
		step_speed = 0.0
	velocity.x = facing_direction * step_speed

	var am := get_node_or_null("/root/AudioManager")
	if am:
		if current_phase == BossPhase.PHASE_1_ARMORED:
			am.play_sfx("fallen_greatsword", 0.06)
		else:
			am.play_sfx("fallen_void_claw", 0.06)

	match step:
		1:
			# Hit 1
			if current_phase == BossPhase.PHASE_1_ARMORED:
				attack_hitbox.damage = 12.0
				attack_hitbox.base_knockback = 240.0
				attack_hitbox.knockback_direction = Vector2(facing_direction, -0.2)
				attack_hitbox.hitstun_duration = 0.22
				_configure_hitbox(Vector2(65 * facing_direction, -55), Vector2(100, 60))
				play_phase_anim("combo_1")
			else:
				attack_hitbox.damage = 14.0
				attack_hitbox.base_knockback = 280.0
				attack_hitbox.knockback_direction = Vector2(facing_direction, -0.25)
				attack_hitbox.hitstun_duration = 0.24
				_configure_hitbox(Vector2(60 * facing_direction, -60), Vector2(110, 70))
				play_phase_anim("combo_1")
		2:
			# Hit 2
			if current_phase == BossPhase.PHASE_1_ARMORED:
				attack_hitbox.damage = 16.0
				attack_hitbox.base_knockback = 320.0
				attack_hitbox.knockback_direction = Vector2(facing_direction, -0.3)
				attack_hitbox.hitstun_duration = 0.26
				_configure_hitbox(Vector2(75 * facing_direction, -60), Vector2(120, 75))
				play_phase_anim("combo_2")
			else:
				attack_hitbox.damage = 18.0
				attack_hitbox.base_knockback = 360.0
				attack_hitbox.knockback_direction = Vector2(facing_direction, -0.35)
				attack_hitbox.hitstun_duration = 0.28
				_configure_hitbox(Vector2(70 * facing_direction, -65), Vector2(125, 80))
				play_phase_anim("combo_2")
		3:
			# Hit 3 - Finisher
			if current_phase == BossPhase.PHASE_1_ARMORED:
				attack_hitbox.damage = 24.0
				attack_hitbox.base_knockback = 500.0
				attack_hitbox.knockback_direction = Vector2(facing_direction * 0.7, -0.75)
				attack_hitbox.hitstun_duration = 0.36
				_configure_hitbox(Vector2(85 * facing_direction, -65), Vector2(140, 95))
				play_phase_anim("combo_3")
			else:
				attack_hitbox.damage = 28.0
				attack_hitbox.base_knockback = 560.0
				attack_hitbox.knockback_direction = Vector2(facing_direction * 0.65, -0.85)
				attack_hitbox.hitstun_duration = 0.40
				_configure_hitbox(Vector2(90 * facing_direction, -70), Vector2(150, 105))
				play_phase_anim("combo_3")

func _configure_hitbox(pos: Vector2, sz: Vector2) -> void:
	if attack_hitbox:
		if attack_hitbox.has_method("set_custom_box"):
			attack_hitbox.call("set_custom_box", pos, sz, facing_direction)
		else:
			attack_hitbox.position = pos
			var shape_node = attack_hitbox.get_node_or_null("CollisionShape2D")
			if shape_node and shape_node.shape is RectangleShape2D:
				shape_node.shape.size = sz

func enable_hitbox() -> void:
	if attack_hitbox:
		attack_hitbox.monitoring = true

func disable_hitbox() -> void:
	if attack_hitbox:
		attack_hitbox.monitoring = false

func open_combo_window() -> void:
	can_chain_combo = true
	if is_boss_ai and combo_step < 3:
		var chain_prob := 0.55 if current_phase == BossPhase.PHASE_1_ARMORED else 0.70
		if is_instance_valid(target_player) and abs(target_player.global_position.x - global_position.x) < 200.0 and target_player.global_position.y < 520.0:
			if (not is_on_floor() or _has_floor_ahead(float(facing_direction), 55.0)) and randf() < chain_prob:
				_advance_combo()

func finish_combo_animation() -> void:
	disable_hitbox()
	can_chain_combo = false
	has_buffered_attack = false
	combo_step = 0
	if current_state == State.ATTACK:
		change_state(State.IDLE if is_on_floor() else State.FALL)

func trigger_phase_2_transformation() -> void:
	phase_transformed = true
	_is_transforming_phase_2 = true
	is_invulnerable = true
	disable_hitbox()
	_desired_move_dir = 0.0
	velocity = Vector2.ZERO
	hitstun_timer = 0.0
	hitstop_timer = 0.0
	play_phase_anim("hurt")

	var stage := _get_stage()
	if stage:
		if stage.hud:
			stage.hud.update_fighter_stocks(player_id, 0, stage.max_stocks)
		stage.set_boss_cutscene_paused(true)

	var gm = get_node_or_null("/root/GameManager")
	var is_campaign = gm and gm.game_mode == "campaign"
	var p1_char = gm.p1_character if gm else "aron"

	if is_campaign:
		_play_phase_2_cutscene(p1_char, func():
			_execute_phase_2_shockwave()
		)
	else:
		_execute_phase_2_shockwave()

func _play_phase_2_cutscene(p1_char: String, on_complete: Callable) -> void:
	var tree = get_tree()
	if not tree:
		on_complete.call()
		return

	var vn_scene = load("res://src/ui/cutscenes/VisualNovelPlayer.tscn")
	if not vn_scene:
		on_complete.call()
		return

	var canvas = CanvasLayer.new()
	canvas.layer = 120
	tree.root.add_child(canvas)

	var vn_inst: VisualNovelPlayer = vn_scene.instantiate()
	vn_inst.auto_start = false
	canvas.add_child(vn_inst)

	vn_inst.play_first_fallen_evolve(p1_char, func():
		canvas.queue_free()
		on_complete.call()
	)

func _execute_phase_2_shockwave() -> void:
	var stage := _get_stage()
	if stage:
		var main_plat: Dictionary = stage._get_main_platform()
		if not main_plat.is_empty():
			var safe_x: float = clampf(global_position.x, float(main_plat.get("safe_left", 400.0)), float(main_plat.get("safe_right", 880.0)))
			var floor_y: float = float(main_plat.get("top_y", 486.0))
			global_position = Vector2(safe_x, minf(global_position.y, floor_y))
	velocity = Vector2.ZERO
	if sprite:
		sprite.modulate = Color.WHITE

	apply_phase(BossPhase.PHASE_2_BEAST)

	# Reset boss to 3 full Soul Stocks + reset round timer to 120s for Phase 2!
	if stage:
		stage.reset_boss_for_phase_2(self)

	# Camera shake impact
	var cam = get_viewport().get_camera_2d() if get_viewport() else null
	if cam and cam.has_method("request_event_shake"):
		cam.request_event_shake(26.0, 0.12)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("fallen_phase2_roar")

	# Show Phase 2 Banner on HUD if available
	var tree = get_tree()
	if tree:
		var hud = stage.hud if stage else tree.get_first_node_in_group("hud")
		if hud and hud.has_method("show_banner"):
			hud.show_banner("PHASE 2 UNLEASHED!", "BEAST OF THE VOID AWAKENS!")
			tree.create_timer(1.8).timeout.connect(func():
				if is_instance_valid(hud) and hud.has_method("hide_banner"):
					if not stage or not stage.match_over:
						hud.hide_banner()
			)

	# Dramatic Transformation flash & shockwave
	var tw = create_tween()
	tw.tween_property(sprite, "modulate", Color(4.0, 0.3, 0.6, 1.0), 0.35)
	tw.tween_callback(func():
		var f_list = get_tree().get_nodes_in_group("fighters") if get_tree() else []
		for f in f_list:
			if f != self and f is FighterBase:
				var push_dir = sign(f.global_position.x - global_position.x)
				if push_dir == 0: push_dir = -1
				f.velocity = Vector2(push_dir * 620.0, -340.0)
	)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.4)
	tw.tween_callback(func():
		_is_transforming_phase_2 = false
		is_invulnerable = false
		change_state(State.IDLE if is_on_floor() else State.FALL)
	)

func take_damage(data: CombatData) -> void:
	if current_state == State.DEAD or current_state == State.VICTORY or is_invulnerable or _is_transforming_phase_2:
		return

	current_hp = maxf(0.0, current_hp - data.damage)
	hp_changed.emit(current_hp, max_hp)
	_trigger_hit_flash()
	_play_hurt_sfx(data)

	# Moderate Poise: Receives scaled knockback & hitstun so boss feels responsive
	var hp_loss_ratio: float = 1.0 - (current_hp / max_hp)
	var knockback_multiplier: float = 1.0 + (hp_loss_ratio * 0.8)
	var knockback_force: float = data.base_knockback * knockback_resistance * knockback_multiplier
	velocity = data.knockback_direction * knockback_force

	hitstun_timer = clampf(data.hitstun_duration * 0.85, 0.16, 0.34)
	hitstop_timer = data.hitstop_duration

	if current_hp <= 0.0:
		var stage := _get_stage()
		var remaining_stocks: int = stage.get_fighter_stocks(player_id) if stage else 1

		# Phase 1 only transforms into Phase 2 when ALL 3 Phase-1 stocks are depleted!
		if current_phase == BossPhase.PHASE_1_ARMORED and not phase_transformed and remaining_stocks <= 1:
			current_hp = 0.0
			hp_changed.emit(0.0, max_hp)
			trigger_phase_2_transformation()
			return
		else:
			disable_hitbox()
			velocity = Vector2(clampf(velocity.x, -130.0, 130.0), clampf(velocity.y, -80.0, 0.0))
			hitstun_timer = 0.0
			change_state(State.DEAD)
			died.emit("KO")
			return

	# Interrupt windup/recovery if hitbox isn't actively swinging, otherwise stagger from neutral
	if current_state != State.ATTACK or (attack_hitbox and not attack_hitbox.monitoring):
		disable_hitbox()
		change_state(State.HURT)

func respawn_to(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_desired_move_dir = 0.0
	combo_step = 0
	can_chain_combo = false
	has_buffered_attack = false
	disable_hitbox()
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
	input_enabled = true
	hitstun_timer = 0.0
	hitstop_timer = 0.0
	air_jumps_left = 1
	if sprite:
		sprite.modulate = base_modulate
	set_facing(facing_direction)
	current_state = State.IDLE
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("respawn", 0.05)
	change_state(State.FALL)

func set_facing(dir: int) -> void:
	if dir != 0:
		facing_direction = dir
		_update_facing_nodes(dir)

func _update_facing_nodes(dir: int) -> void:
	if sprite:
		sprite.flip_h = (dir < 0)
	if attack_hitbox:
		if attack_hitbox.has_method("set_facing_dir"):
			attack_hitbox.call("set_facing_dir", dir)
		else:
			attack_hitbox.position.x = abs(attack_hitbox.position.x) * dir
	if void_particles:
		void_particles.position.x = abs(void_particles.position.x) * dir

func play_phase_anim(anim_name: String) -> void:
	if not anim_player:
		return
	var prefix = "p1_" if current_phase == BossPhase.PHASE_1_ARMORED else "p2_"
	var actual_name = anim_name
	if anim_name == "run" and current_phase == BossPhase.PHASE_2_BEAST:
		actual_name = "walk"
	var full_anim_key = prefix + actual_name
	if anim_player.has_animation(full_anim_key):
		anim_player.play(full_anim_key)

func _on_enter_state(new_state: State) -> void:
	match new_state:
		State.IDLE:
			play_phase_anim("idle")
		State.RUN:
			play_phase_anim("run")
		State.JUMP:
			play_phase_anim("jump")
		State.FALL:
			play_phase_anim("fall")
		State.WALL_SLIDE:
			play_phase_anim("wall_slide")
		State.HURT:
			play_phase_anim("hurt")
		State.DEAD:
			if current_phase == BossPhase.PHASE_2_BEAST and anim_player and anim_player.has_animation("p2_death"):
				play_phase_anim("death")
			else:
				play_phase_anim("hurt")
		State.VICTORY:
			play_phase_anim("victory")

# Anti-Ring-Out Override: Boss CANNOT be rung out or die from falling out of bounds
func trigger_ring_out() -> void:
	if current_state == State.DEAD or _is_transforming_phase_2:
		return
	# Ignore ring-out death! Teleport back to stage center with clean velocity & cooldown
	_recovery_teleport_cooldown = 1.5
	global_position = Vector2(clamp(global_position.x, 400.0, 880.0), 340.0)
	velocity = Vector2(0.0, -120.0)
	air_jumps_left = 1
	disable_hitbox()
	change_state(State.FALL)
	_trigger_hit_flash()
