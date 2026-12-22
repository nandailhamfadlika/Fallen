class_name Sunkibo
extends FighterBase

@onready var attack_hitbox: Hitbox = $AttackHitbox
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var celestial_aura: GPUParticles2D = get_node_or_null("CelestialGoldAura")
@onready var gold_sparks: GPUParticles2D = get_node_or_null("GoldSparks")

var combo_step: int = 0
var is_air_combo: bool = false
var has_buffered_attack: bool = false
var can_chain_combo: bool = false

func get_sfx_char_id() -> String:
	return "sunkibo"

func _ready() -> void:
	fighter_name = "Sunkibo"
	max_hp = 240.0
	speed = 315.0
	jump_velocity = -545.0
	supports_block = true
	super._ready()
	if attack_hitbox:
		attack_hitbox.attacker_node = self
		attack_hitbox.monitoring = false
	if celestial_aura:
		celestial_aura.emitting = true
	if gold_sparks:
		gold_sparks.emitting = true

func _handle_state_physics(delta: float) -> void:
	if current_state == State.DEAD or current_state == State.VICTORY:
		return

	var move_input = get_move_input()
	var jump_just_pressed = is_jump_just_pressed()
	var attack_just_pressed = is_attack_just_pressed()
	var dodge_just_pressed = is_dodge_just_pressed()
	var dodge_held = is_dodge_held()

	if process_dash_state(delta, move_input):
		return

	if process_block_state(delta, move_input, dodge_held):
		return

	# Handle attacking state
	if current_state == State.ATTACK:
		if is_air_combo:
			process_air_combo_physics(delta)
		else:
			velocity.x = move_toward(velocity.x, 0, 1000.0 * delta)
		if attack_just_pressed:
			if can_chain_combo:
				_advance_combo()
			else:
				has_buffered_attack = true
		return

	# Handle hurt state
	if current_state == State.HURT:
		velocity.x = move_toward(velocity.x, 0, 500.0 * delta)
		return

	if try_trigger_dash_or_block(move_input, dodge_just_pressed, dodge_held, 610.0):
		return

	# Attack trigger from neutral (ground or mid-air)
	if attack_just_pressed:
		if is_on_floor():
			start_combo()
		else:
			start_air_combo()
		return

	# Wall slide
	if current_state == State.WALL_SLIDE:
		var wall_normal_x = get_wall_normal().x
		if sprite and wall_normal_x != 0:
			# Dinding di kanan (wall_normal_x < 0): raw sprite bertumpu ke kanan -> flip_h = false
			# Dinding di kiri (wall_normal_x > 0): balik sprite ke kiri -> flip_h = true
			sprite.flip_h = (wall_normal_x > 0)
			sprite.position.x = 6.0 if (wall_normal_x < 0) else -6.0
		if jump_just_pressed:
			var jump_dir = wall_normal_x if wall_normal_x != 0 else 1.0
			velocity.x = jump_dir * wall_jump_impulse.x
			velocity.y = wall_jump_impulse.y
			if sprite:
				sprite.position.x = 0
			set_facing(int(jump_dir))
			change_state(State.JUMP)
			return
		return

	# Normal jump & double jump
	if jump_just_pressed:
		if is_on_floor():
			velocity.y = jump_velocity
			change_state(State.JUMP)
			jumped.emit(false)
			return
		elif air_jumps_left > 0:
			velocity.y = jump_velocity * 0.95
			air_jumps_left -= 1
			change_state(State.JUMP)
			jumped.emit(true)
			return

	# Movement left/right
	if move_input != 0:
		velocity.x = move_toward(velocity.x, move_input * speed, 2000.0 * delta)
		set_facing(sign(move_input))
		if is_on_floor() and velocity.y >= 0 and current_state != State.RUN:
			change_state(State.RUN)
	else:
		velocity.x = move_toward(velocity.x, 0, 1500.0 * delta)
		if is_on_floor() and velocity.y >= 0 and current_state != State.IDLE:
			change_state(State.IDLE)

	# In-air transitions
	if not is_on_floor() and current_state != State.WALL_SLIDE:
		if velocity.y > 0 and current_state != State.FALL:
			change_state(State.FALL)

func _on_enter_state(new_state: State) -> void:
	if new_state != State.WALL_SLIDE:
		if sprite:
			sprite.position.x = 0
		set_facing(facing_direction)

	if not anim_player:
		return

	match new_state:
		State.IDLE:
			anim_player.play("idle")
			if celestial_aura:
				celestial_aura.emitting = true
			if gold_sparks:
				gold_sparks.emitting = true
		State.RUN:
			anim_player.play("run")
		State.JUMP:
			anim_player.play("jump")
		State.FALL:
			anim_player.play("fall")
		State.WALL_SLIDE:
			anim_player.play("wall_slide")
		State.HURT:
			anim_player.play("hurt")
		State.BLOCK:
			_is_block_hit = false
			_block_impact_timer = 0.0
			anim_player.play("block")
		State.DASH:
			anim_player.play("dash")
		State.DEAD:
			anim_player.play("death")
			if celestial_aura:
				celestial_aura.emitting = false
			if gold_sparks:
				gold_sparks.emitting = false
		State.VICTORY:
			anim_player.play("victory")
			if celestial_aura:
				celestial_aura.emitting = true
			if gold_sparks:
				gold_sparks.emitting = true

func start_combo() -> void:
	is_air_combo = false
	combo_step = 1
	has_buffered_attack = false
	can_chain_combo = false
	change_state(State.ATTACK)
	_play_combo_step(1)

func start_air_combo() -> void:
	is_air_combo = true
	combo_step = 1
	has_buffered_attack = false
	can_chain_combo = false
	change_state(State.ATTACK)
	_play_air_combo_step(1)

func _advance_combo() -> void:
	can_chain_combo = false
	has_buffered_attack = false
	combo_step += 1
	if combo_step > 3:
		combo_step = 1
	if is_air_combo:
		_play_air_combo_step(combo_step)
	else:
		_play_combo_step(combo_step)

func _play_combo_step(step: int) -> void:
	_play_attack_sfx(step)
	# Forward momentum step on staff strikes
	velocity.x = facing_direction * (160.0 if step < 3 else 230.0)

	# Dynamic particle surge on attacks
	if celestial_aura:
		celestial_aura.speed_scale = 1.35 + (step * 0.25)
	if gold_sparks:
		gold_sparks.speed_scale = 1.35 + (step * 0.25)

	match step:
		1:
			# Hit 1: Swift Staff Jab & Thrust
			attack_hitbox.damage = 7.0
			attack_hitbox.base_knockback = 200.0
			attack_hitbox.knockback_direction = Vector2(facing_direction, -0.2)
			attack_hitbox.hitstun_duration = 0.22
			anim_player.play("combo_jab")
		2:
			# Hit 2: 360° Staff Spin & Sweep
			attack_hitbox.damage = 10.0
			attack_hitbox.base_knockback = 290.0
			attack_hitbox.knockback_direction = Vector2(facing_direction * 0.85, -0.35)
			attack_hitbox.hitstun_duration = 0.26
			anim_player.play("combo_cross")
		3:
			# Hit 3: Heavenly Earthshaker Ground Slam
			attack_hitbox.damage = 21.0
			attack_hitbox.base_knockback = 580.0
			attack_hitbox.knockback_direction = Vector2(facing_direction * 0.7, -0.9)
			attack_hitbox.hitstun_duration = 0.42
			anim_player.play("combo_uppercut")

func enable_hitbox() -> void:
	if attack_hitbox:
		attack_hitbox.monitoring = true

func disable_hitbox() -> void:
	if attack_hitbox:
		attack_hitbox.monitoring = false

func open_combo_window() -> void:
	can_chain_combo = true
	if has_buffered_attack and combo_step < 3:
		_advance_combo()

func finish_combo_animation() -> void:
	disable_hitbox()
	can_chain_combo = false
	has_buffered_attack = false
	combo_step = 0
	is_air_combo = false
	if celestial_aura:
		celestial_aura.speed_scale = 1.0
	if gold_sparks:
		gold_sparks.speed_scale = 1.0
	if current_state == State.ATTACK:
		change_state(State.IDLE if is_on_floor() else State.FALL)

func _play_air_combo_step(step: int) -> void:
	_play_attack_sfx(step)
	velocity.y = min(velocity.y * 0.25, 40.0)
	velocity.x = facing_direction * 135.0
	if celestial_aura:
		celestial_aura.speed_scale = 1.35 + (step * 0.25)
	if gold_sparks:
		gold_sparks.speed_scale = 1.35 + (step * 0.25)
	match step:
		1:
			attack_hitbox.damage = 6.5
			attack_hitbox.base_knockback = 185.0
			attack_hitbox.knockback_direction = Vector2(facing_direction, -0.15)
			attack_hitbox.hitstun_duration = 0.22
			anim_player.play("air_combo_1")
		2:
			attack_hitbox.damage = 9.5
			attack_hitbox.base_knockback = 270.0
			attack_hitbox.knockback_direction = Vector2(facing_direction, -0.2)
			attack_hitbox.hitstun_duration = 0.26
			anim_player.play("air_combo_2")
		3:
			velocity.y = -60.0
			attack_hitbox.damage = 18.0
			attack_hitbox.base_knockback = 500.0
			attack_hitbox.knockback_direction = Vector2(facing_direction * 0.35, 0.95)
			attack_hitbox.hitstun_duration = 0.38
			anim_player.play("air_combo_3")

func open_air_combo_window() -> void:
	can_chain_combo = true
	is_air_combo = true
	if has_buffered_attack and combo_step < 3:
		_advance_combo()

func finish_air_combo_animation() -> void:
	finish_combo_animation()
