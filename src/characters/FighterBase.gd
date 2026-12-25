class_name FighterBase
extends CharacterBody2D

signal hp_changed(current_hp: float, max_hp: float)
signal state_changed(old_state: int, new_state: int)
signal fallen_out_of_bounds()
signal died(cause: String)
signal jumped(is_double_jump: bool)
signal platform_dropped_through()
signal attack_blocked(data: CombatData)

const DoubleJumpEffectScript = preload("res://src/combat/DoubleJumpEffect.gd")

enum State {
	IDLE,
	RUN,
	JUMP,
	FALL,
	WALL_SLIDE,
	ATTACK,
	HURT,
	DEAD,
	BLOCK,
	DASH,
	VICTORY
}

@export var fighter_name: String = "Fighter"
@export var player_id: int = 1 # 1 = P1, 2 = P2, 0 = Dummy
@export var max_hp: float = 250.0
@export var speed: float = 280.0
@export var jump_velocity: float = -520.0
@export var wall_slide_max_speed: float = 150.0
@export var wall_jump_impulse: Vector2 = Vector2(360.0, -480.0)

var current_hp: float = 250.0
var current_state: State = State.IDLE
var facing_direction: int = 1 # 1 = right, -1 = left
var air_jumps_left: int = 1
var hitstun_timer: float = 0.0
var hitstop_timer: float = 0.0
var is_invulnerable: bool = false
var has_effekseer_lift_vfx: bool = false

# Shared Dash & Block Defense Support (for fighters using base helpers)
var supports_block: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: float = 1.0
var _dash_active_speed: float = 580.0
var _block_impact_timer: float = 0.0
var _is_block_hit: bool = false

# Gravity values
var gravity: float = 1200.0
var fast_fall_gravity: float = 1800.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var hurtbox: Hurtbox = $Hurtbox

const PlayerInputScript = preload("res://src/core/PlayerInput.gd")
const FighterAIControllerScript = preload("res://src/core/FighterAIController.gd")

var base_modulate: Color = Color.WHITE
var player_input = null
var ai_controller = null
var input_enabled: bool = true

func set_device(device_type_str: String, dev_id: int = -1, custom_difficulty: String = "") -> void:
	if device_type_str == "ai_bot":
		var diff := custom_difficulty.strip_edges().to_lower()
		if diff == "normal":
			diff = "medium"
		if diff.is_empty():
			var gm = get_node_or_null("/root/GameManager")
			if gm:
				if gm.game_mode == "campaign" and "campaign_difficulty" in gm:
					diff = str(gm.campaign_difficulty)
				elif "vs_ai_difficulty" in gm:
					diff = str(gm.vs_ai_difficulty)
		if diff.is_empty():
			diff = "medium"
		ai_controller = FighterAIControllerScript.new(self, diff)
		player_input = ai_controller
		return

	ai_controller = null
	player_input = PlayerInputScript.new()
	player_input.player_slot = player_id
	match device_type_str:
		"keyboard_wasd":
			player_input.device_type = player_input.DeviceType.KEYBOARD_WASD
		"keyboard_arrows":
			player_input.device_type = player_input.DeviceType.KEYBOARD_ARROWS
		"joypad":
			player_input.device_type = player_input.DeviceType.JOYPAD
			player_input.joypad_id = dev_id
		_:
			player_input.device_type = player_input.DeviceType.KEYBOARD_WASD

func get_move_input() -> float:
	if not input_enabled:
		return 0.0
	if player_input:
		return player_input.move_axis
	if player_id == 1:
		return Input.get_axis("p1_move_left", "p1_move_right")
	elif player_id == 2:
		return Input.get_axis("p2_move_left", "p2_move_right")
	return 0.0

func is_jump_just_pressed() -> bool:
	if not input_enabled:
		return false
	if player_input:
		return player_input.jump_just_pressed
	if player_id == 1:
		return Input.is_action_just_pressed("p1_jump")
	elif player_id == 2:
		return Input.is_action_just_pressed("p2_jump")
	return false

func is_attack_just_pressed() -> bool:
	if not input_enabled:
		return false
	var pressed = false
	if player_input:
		pressed = player_input.attack_just_pressed
	elif player_id == 1:
		pressed = Input.is_action_just_pressed("p1_attack")
	elif player_id == 2:
		pressed = Input.is_action_just_pressed("p2_attack")
	if pressed and is_invulnerable:
		is_invulnerable = false
		if sprite:
			sprite.modulate = base_modulate
	return pressed

func is_dodge_just_pressed() -> bool:
	if not input_enabled:
		return false
	if player_input:
		return player_input.dodge_just_pressed
	if player_id == 1:
		return Input.is_action_just_pressed("p1_dodge")
	elif player_id == 2:
		return Input.is_action_just_pressed("p2_dodge")
	return false

func is_dodge_held() -> bool:
	if not input_enabled:
		return false
	if player_input:
		return player_input.dodge_held
	if player_id == 1:
		return Input.is_action_pressed("p1_dodge")
	elif player_id == 2:
		return Input.is_action_pressed("p2_dodge")
	return false

func is_down_just_pressed() -> bool:
	if not input_enabled:
		return false
	if player_input:
		return player_input.down_just_pressed
	if player_id == 1:
		return Input.is_action_just_pressed("p1_down")
	elif player_id == 2:
		return Input.is_action_just_pressed("p2_down")
	return false

func _ready() -> void:
	if not jumped.is_connected(_on_jump_visual_requested):
		jumped.connect(_on_jump_visual_requested)
	add_to_group("fighters")
	current_hp = max_hp
	collision_layer = 2 # Characters
	collision_mask = 1  # World (platforms & walls)
	if sprite:
		base_modulate = sprite.modulate
	set_facing(facing_direction)

func _on_jump_visual_requested(is_double_jump: bool) -> void:
	if not is_double_jump or has_effekseer_lift_vfx or not is_inside_tree():
		return
	var effect := Node2D.new()
	effect.set_script(DoubleJumpEffectScript)
	get_tree().current_scene.add_child(effect)
	effect.call("setup", global_position + Vector2(0.0, -28.0), facing_direction)

func _physics_process(delta: float) -> void:
	if player_input:
		player_input.update()

	if current_state != State.DEAD and current_state != State.VICTORY:
		if global_position.y < -380.0 or global_position.y > 850.0 or global_position.x < -280.0 or global_position.x > 1560.0:
			trigger_ring_out()
			return

	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = max(0.0, _dash_cooldown_timer - delta)
	if _block_impact_timer > 0.0:
		_block_impact_timer = max(0.0, _block_impact_timer - delta)

	if current_state == State.DEAD:
		hitstun_timer = 0.0
		_apply_gravity(delta)
		var brake: float = 1600.0 if is_on_floor() else 700.0
		velocity.x = move_toward(velocity.x, 0.0, brake * delta)
		move_and_slide()
		return

	if current_state == State.VICTORY:
		hitstun_timer = 0.0
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
		move_and_slide()
		return

	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		return

	if hitstun_timer > 0.0:
		hitstun_timer -= delta
		if hitstun_timer <= 0.0 and current_state == State.HURT:
			change_state(State.FALL if not is_on_floor() else State.IDLE)

	_apply_gravity(delta)
	if current_state not in [State.DEAD, State.HURT, State.ATTACK, State.DASH, State.BLOCK]:
		if try_drop_through_platform():
			move_and_slide()
			return
	_handle_state_physics(delta)
	move_and_slide()
	_post_physics_checks()

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		if current_state == State.WALL_SLIDE:
			velocity.y = min(velocity.y + (gravity * 0.4 * delta), wall_slide_max_speed)
		else:
			var grav = fast_fall_gravity if velocity.y > 0 else gravity
			velocity.y += grav * delta

func _handle_state_physics(_delta: float) -> void:
	# Virtual method implemented by Aron and other fighters
	pass

func _post_physics_checks() -> void:
	if current_state == State.DEAD or current_state == State.VICTORY:
		return
	if is_on_floor():
		air_jumps_left = 1
		if current_state == State.FALL or current_state == State.WALL_SLIDE or current_state == State.JUMP:
			var am := get_node_or_null("/root/AudioManager")
			if am:
				am.play_sfx("land", 0.08)
			change_state(State.IDLE if abs(velocity.x) < 10 else State.RUN)

	# Check wall slide condition
	if not is_on_floor() and is_on_wall() and velocity.y > 0 and current_state != State.HURT and current_state != State.ATTACK and current_state != State.DASH and current_state != State.BLOCK:
		if current_state != State.WALL_SLIDE:
			change_state(State.WALL_SLIDE)
	elif current_state == State.WALL_SLIDE and not is_on_wall():
		change_state(State.FALL)

func change_state(new_state: State) -> void:
	if (current_state == State.DEAD or current_state == State.VICTORY) and new_state != State.IDLE and new_state != State.FALL:
		return
	var old_state = current_state
	current_state = new_state

	# Prevent ghost/phantom hitboxes: always turn off AttackHitbox whenever leaving State.ATTACK
	if new_state != State.ATTACK:
		var attack_hb := get_node_or_null("AttackHitbox") as Area2D
		if attack_hb:
			if attack_hb.has_method("disable_hitbox"):
				attack_hb.call("disable_hitbox")
			else:
				attack_hb.monitoring = false

	# Brawlhalla-style dynamic layer priority so active attackers always render in front of stacked defenders
	match new_state:
		State.VICTORY:
			z_index = 4
		State.ATTACK:
			z_index = 3
		State.BLOCK, State.HURT, State.DEAD:
			z_index = 0
		_:
			z_index = 1

	state_changed.emit(old_state, new_state)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		if new_state == State.JUMP:
			am.play_sfx("jump", 0.05)
		elif new_state == State.DASH:
			am.play_sfx("dash", 0.05)
		elif new_state == State.WALL_SLIDE:
			am.play_sfx("wall_slide", 0.05)
	_on_enter_state(new_state)

func respawn_to(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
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

func grant_spawn_invulnerability(duration: float = 1.5) -> void:
	is_invulnerable = true
	if sprite:
		var tween = create_tween().set_loops(int(duration / 0.24))
		tween.tween_property(sprite, "modulate:a", 0.35, 0.12)
		tween.tween_property(sprite, "modulate:a", 1.0, 0.12)
	await get_tree().create_timer(duration).timeout
	is_invulnerable = false
	if sprite:
		sprite.modulate = base_modulate

func _on_enter_state(_new_state: State) -> void:
	# Virtual method for animation updates
	pass

func set_facing(dir: int) -> void:
	if dir == 0:
		return
	facing_direction = dir
	if sprite:
		sprite.flip_h = (facing_direction < 0)
	var attack_hb = get_node_or_null("AttackHitbox")
	if attack_hb:
		if attack_hb.has_method("set_facing_dir"):
			attack_hb.call("set_facing_dir", facing_direction)
		else:
			attack_hb.position.x = abs(attack_hb.position.x) * facing_direction

func play_victory_pose() -> void:
	if current_state == State.DEAD:
		return
	input_enabled = false
	hitstun_timer = 0.0
	hitstop_timer = 0.0
	is_invulnerable = true
	velocity.x = 0.0
	if sprite:
		sprite.modulate = base_modulate
	if current_state != State.VICTORY:
		change_state(State.VICTORY)

func take_damage(data: CombatData) -> void:
	if current_state == State.DEAD or current_state == State.VICTORY or is_invulnerable:
		return

	if supports_block and current_state == State.BLOCK:
		var blocked_damage: float = data.damage * 0.25
		current_hp = max(0.0, current_hp - blocked_damage)
		hp_changed.emit(current_hp, max_hp)

		velocity = _compute_block_knockback(data)
		hitstop_timer = data.hitstop_duration * 0.5
		_block_impact_timer = 0.24
		_is_block_hit = true
		attack_blocked.emit(data)
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("block_hit", 0.06)
		if anim_player:
			anim_player.play("block_impact")

		if sprite:
			sprite.modulate = Color(1.5, 2.0, 3.0, 1.0)
			var tween = create_tween()
			tween.tween_property(sprite, "modulate", base_modulate, 0.12)

		if current_hp <= 0.0:
			velocity = Vector2(clampf(velocity.x, -150.0, 150.0), clampf(velocity.y, -110.0, 0.0))
			hitstun_timer = 0.0
			change_state(State.DEAD)
			died.emit("KO")
		return

	current_hp = max(0.0, current_hp - data.damage)
	hp_changed.emit(current_hp, max_hp)

	# Knockback scaling formula based on lost HP
	var hp_loss_ratio: float = 1.0 - (current_hp / max_hp)
	var knockback_multiplier: float = 1.0 + (hp_loss_ratio * 1.6)
	var final_knockback: float = data.base_knockback * knockback_multiplier
	
	velocity = data.knockback_direction * final_knockback
	hitstun_timer = data.hitstun_duration
	hitstop_timer = data.hitstop_duration

	# Hit flash effect
	_trigger_hit_flash()
	_play_hurt_sfx(data)

	if current_hp <= 0.0:
		velocity = Vector2(clampf(velocity.x, -150.0, 150.0), clampf(velocity.y, -110.0, 0.0))
		hitstun_timer = 0.0
		change_state(State.DEAD)
		died.emit("KO")
	else:
		change_state(State.HURT)

func get_sfx_char_id() -> String:
	return ""

func _play_attack_sfx(step: int) -> void:
	var sfx_id := get_sfx_char_id()
	if sfx_id.is_empty():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_char_attack(sfx_id, step)

func _play_hurt_sfx(data: CombatData) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if not am:
		return
	var is_heavy: bool = data.damage >= 14.0 or data.base_knockback >= 400.0
	am.play_sfx("hit_heavy" if is_heavy else "hit_light", 0.06)
	var sfx_id := get_sfx_char_id()
	if not sfx_id.is_empty():
		am.play_char_hurt(sfx_id)

func _trigger_hit_flash() -> void:
	if sprite:
		sprite.modulate = Color(3.0, 3.0, 3.0, 1.0) # Flash bright white
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", base_modulate, 0.15)

func trigger_ring_out() -> void:
	if current_state != State.DEAD:
		change_state(State.DEAD)
		fallen_out_of_bounds.emit()
		died.emit("RING_OUT")

# =============================================================================
# SHARED DASH, BLOCK & AIR COMBO HELPERS
# =============================================================================
func start_dash_move(direction: float, dash_spd: float = 580.0, dash_dur: float = 0.22, dash_cd: float = 2.0) -> void:
	_dash_direction = direction
	_dash_active_speed = dash_spd
	set_facing(int(direction))
	_dash_timer = dash_dur
	_dash_cooldown_timer = dash_cd
	change_state(State.DASH)

func start_block_stance() -> void:
	if current_state != State.BLOCK:
		_is_block_hit = false
		_block_impact_timer = 0.0
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("block", 0.05)
		change_state(State.BLOCK)

func process_dash_state(delta: float, move_input: float) -> bool:
	if current_state != State.DASH:
		return false
	_dash_timer -= delta
	velocity.x = _dash_direction * _dash_active_speed
	velocity.y = 0.0
	if _dash_timer <= 0.0:
		if is_on_floor():
			change_state(State.RUN if move_input != 0.0 else State.IDLE)
		else:
			change_state(State.FALL)
	return true

func _compute_block_knockback(data: CombatData) -> Vector2:
	var hp_loss_ratio: float = 1.0 - (current_hp / max_hp)
	var block_kb_scale: float = 0.55 * (1.0 + hp_loss_ratio * 0.6)
	var kb_vec: Vector2 = data.knockback_direction * (data.base_knockback * block_kb_scale)
	if abs(kb_vec.x) < 150.0 and data.knockback_direction.x != 0.0:
		kb_vec.x = sign(data.knockback_direction.x) * 150.0
	return kb_vec

func process_block_state(delta: float, move_input: float, dodge_held: bool) -> bool:
	if current_state != State.BLOCK:
		return false
	var friction: float = 420.0 if _is_block_hit else 1600.0
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	if not dodge_held:
		_is_block_hit = false
		_block_impact_timer = 0.0
		change_state(State.IDLE if is_on_floor() else State.FALL)
		return true
	if _is_block_hit and _block_impact_timer <= 0.0:
		_is_block_hit = false
		if anim_player and anim_player.current_animation != "block":
			anim_player.play("block")
	if not _is_block_hit and move_input != 0.0:
		set_facing(sign(move_input))
	return true

func try_trigger_dash_or_block(move_input: float, dodge_just_pressed: bool, dodge_held: bool, dash_spd: float = 580.0) -> bool:
	if dodge_just_pressed and move_input != 0.0 and _dash_cooldown_timer <= 0.0:
		start_dash_move(sign(move_input), dash_spd)
		return true
	elif dodge_held:
		start_block_stance()
		return true
	return false

func process_air_combo_physics(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 450.0 * delta)
	velocity.y = move_toward(velocity.y, 60.0, 300.0 * delta)

func try_drop_through_platform() -> bool:
	if not is_on_floor() or not is_down_just_pressed():
		return false
	var col := KinematicCollision2D.new()
	if test_move(global_transform, Vector2(0.0, 4.0), col):
		var col_obj := col.get_collider() as CollisionObject2D
		if col_obj:
			var owner_id: int = col_obj.shape_find_owner(col.get_collider_shape_index())
			if owner_id != -1 and col_obj.is_shape_owner_one_way_collision_enabled(owner_id):
				position.y += 3.0
				velocity.y = max(velocity.y, 140.0)
				change_state(State.FALL)
				platform_dropped_through.emit()
				return true
	return false
