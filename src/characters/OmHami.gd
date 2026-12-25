class_name OmHami
extends FighterBase

# Om Hami: Mid-range Cane Zoner & Heavy Street Brawler
# Long reach poke -> Low cane sweep -> Heavy smoke smash finisher!

var combo_step: int = 1
var is_air_combo: bool = false
var can_chain_combo: bool = false
var has_buffered_attack: bool = false

@onready var attack_hitbox: Hitbox = $AttackHitbox
@onready var smoke_particles: GPUParticles2D = get_node_or_null("SmokeParticles")

func get_sfx_char_id() -> String:
	return "hami"

func _ready() -> void:
	fighter_name = "Om Hami"
	max_hp = 275.0
	speed = 250.0
	jump_velocity = -500.0
	supports_block = true
	super._ready()
	
	if attack_hitbox:
		attack_hitbox.attacker_node = self
		attack_hitbox.monitoring = false

	if smoke_particles:
		if smoke_particles.process_material:
			smoke_particles.process_material = smoke_particles.process_material.duplicate()
		smoke_particles.emitting = true

	if anim_player:
		anim_player.animation_finished.connect(_on_animation_finished)

func _on_animation_finished(anim_name: StringName) -> void:
	if (anim_name.begins_with("combo_") or anim_name.begins_with("air_combo_")) and current_state == State.ATTACK:
		finish_combo_animation()

func set_facing(dir: int) -> void:
	super.set_facing(dir)
	if attack_hitbox:
		attack_hitbox.position.x = abs(attack_hitbox.position.x) * facing_direction
	if smoke_particles:
		smoke_particles.position.x = abs(smoke_particles.position.x) * facing_direction
		if smoke_particles.process_material is ParticleProcessMaterial:
			(smoke_particles.process_material as ParticleProcessMaterial).direction.x = 0.5 * facing_direction

func _handle_state_physics(delta: float) -> void:
	if current_state == State.DEAD or current_state == State.VICTORY:
		return

	var move_dir = get_move_input()
	var jump_just_pressed = is_jump_just_pressed()
	var attack_just_pressed = is_attack_just_pressed()
	var dodge_just_pressed = is_dodge_just_pressed()
	var dodge_held = is_dodge_held()

	if process_dash_state(delta, move_dir):
		return

	if process_block_state(delta, move_dir, dodge_held):
		return

	# Attacking state
	if current_state == State.ATTACK:
		if is_air_combo:
			process_air_combo_physics(delta)
		else:
			velocity.x = move_toward(velocity.x, 0, 800.0 * delta)
		if attack_just_pressed:
			if can_chain_combo:
				_advance_combo()
			else:
				has_buffered_attack = true
		return

	# Hurt state
	if current_state == State.HURT:
		velocity.x = move_toward(velocity.x, 0, 450.0 * delta)
		return

	if try_trigger_dash_or_block(move_dir, dodge_just_pressed, dodge_held, 540.0):
		return

	# Attack trigger from neutral (ground or mid-air)
	if attack_just_pressed:
		if is_on_floor():
			start_combo()
		else:
			start_air_combo()
		return

	# Wall slide jump
	if current_state == State.WALL_SLIDE:
		var wall_normal_x = get_wall_normal().x
		if sprite and wall_normal_x != 0:
			# Dinding di kanan (wall_normal_x < 0): raw sprite bertumpu ke kanan -> flip_h = false
			# Dinding di kiri (wall_normal_x > 0): balik sprite ke kiri -> flip_h = true
			sprite.flip_h = (wall_normal_x > 0)
			sprite.position.x = 4.0 if (wall_normal_x < 0) else -4.0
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

	# Jump handling
	if jump_just_pressed:
		if is_on_floor():
			velocity.y = jump_velocity
			change_state(State.JUMP)
			jumped.emit(false)
			return
		elif air_jumps_left > 0:
			velocity.y = jump_velocity * 0.9
			air_jumps_left -= 1
			change_state(State.JUMP)
			jumped.emit(true)
			return

	# Horizontal movement
	if move_dir != 0.0:
		velocity.x = move_dir * speed
		set_facing(int(sign(move_dir)))
		if is_on_floor() and current_state != State.RUN:
			change_state(State.RUN)
	else:
		velocity.x = move_toward(velocity.x, 0, 1200.0 * delta)
		if is_on_floor() and current_state != State.IDLE:
			change_state(State.IDLE)

	# In-air transitions
	if not is_on_floor() and current_state != State.WALL_SLIDE:
		if velocity.y > 0 and current_state != State.FALL:
			change_state(State.FALL)

func _on_enter_state(new_state: State) -> void:
	if smoke_particles:
		smoke_particles.emitting = (new_state != State.DEAD)
	if new_state != State.WALL_SLIDE:
		if sprite:
			sprite.position.x = 0
		set_facing(facing_direction)
	else:
		var wall_normal_x = get_wall_normal().x
		if sprite and wall_normal_x != 0:
			sprite.flip_h = (wall_normal_x > 0)
			sprite.position.x = 4.0 if (wall_normal_x < 0) else -4.0
	if not anim_player:
		return

	match new_state:
		State.IDLE:
			anim_player.play("idle")
		State.RUN:
			anim_player.play("walk")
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
		State.VICTORY:
			anim_player.play("victory")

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
	if not attack_hitbox:
		return
	_play_attack_sfx(step)

	var forward_x = float(facing_direction)

	match step:
		1:
			# Long-range cane thrust
			attack_hitbox.damage = 10.0
			attack_hitbox.base_knockback = 280.0
			attack_hitbox.knockback_direction = Vector2(forward_x * 0.9, -0.4).normalized()
			attack_hitbox.hitstun_duration = 0.25
			attack_hitbox.hitstop_duration = 0.06
			anim_player.play("combo_thrust")
		2:
			# Low cane sweep
			attack_hitbox.damage = 14.0
			attack_hitbox.base_knockback = 340.0
			attack_hitbox.knockback_direction = Vector2(forward_x * 0.85, -0.5).normalized()
			attack_hitbox.hitstun_duration = 0.28
			attack_hitbox.hitstop_duration = 0.08
			anim_player.play("combo_sweep")
		3:
			# Devastating smoke explosion cane smash
			attack_hitbox.damage = 24.0
			attack_hitbox.base_knockback = 600.0
			attack_hitbox.knockback_direction = Vector2(forward_x * 0.7, -0.7).normalized()
			attack_hitbox.hitstun_duration = 0.40
			attack_hitbox.hitstop_duration = 0.12
			if smoke_particles:
				smoke_particles.amount = 84
			anim_player.play("combo_smash")

func enable_hitbox() -> void:
	if attack_hitbox:
		attack_hitbox.monitoring = true

func disable_hitbox() -> void:
	if attack_hitbox:
		attack_hitbox.monitoring = false

func open_combo_window() -> void:
	can_chain_combo = true
	if has_buffered_attack:
		_advance_combo()

func finish_combo_animation() -> void:
	disable_hitbox()
	can_chain_combo = false
	has_buffered_attack = false
	combo_step = 1
	is_air_combo = false
	if smoke_particles:
		smoke_particles.amount = 46
	if current_state == State.ATTACK:
		change_state(State.IDLE if is_on_floor() else State.FALL)

func _play_air_combo_step(step: int) -> void:
	if not attack_hitbox:
		return
	_play_attack_sfx(step)
	velocity.y = min(velocity.y * 0.25, 40.0)
	velocity.x = facing_direction * 100.0
	var forward_x = float(facing_direction)
	match step:
		1:
			attack_hitbox.damage = 8.5
			attack_hitbox.base_knockback = 210.0
			attack_hitbox.knockback_direction = Vector2(forward_x, -0.15).normalized()
			attack_hitbox.hitstun_duration = 0.23
			attack_hitbox.hitstop_duration = 0.06
			anim_player.play("air_combo_1")
		2:
			attack_hitbox.damage = 12.0
			attack_hitbox.base_knockback = 290.0
			attack_hitbox.knockback_direction = Vector2(forward_x, -0.2).normalized()
			attack_hitbox.hitstun_duration = 0.27
			attack_hitbox.hitstop_duration = 0.08
			anim_player.play("air_combo_2")
		3:
			velocity.y = -60.0
			attack_hitbox.damage = 20.0
			attack_hitbox.base_knockback = 520.0
			attack_hitbox.knockback_direction = Vector2(forward_x * 0.35, 0.95).normalized()
			attack_hitbox.hitstun_duration = 0.38
			attack_hitbox.hitstop_duration = 0.11
			anim_player.play("air_combo_3")

func open_air_combo_window() -> void:
	can_chain_combo = true
	is_air_combo = true
	if has_buffered_attack and combo_step < 3:
		_advance_combo()

func finish_air_combo_animation() -> void:
	finish_combo_animation()
