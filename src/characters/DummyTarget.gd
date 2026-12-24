class_name DummyTarget
extends FighterBase

enum Behavior { IDLE, BLOCK, JUMP, ATTACK }

const JAB_INTERVAL := 1.2
const JUMP_INTERVAL := 1.2
@onready var attack_hitbox: Hitbox = $AttackHitbox
var opponent: FighterBase
var behavior := Behavior.IDLE
var _action_delay := 0.0

@onready var hp_label: Label = $HPLabel
@onready var name_label: Label = $NameLabel

var respawn_position: Vector2 = Vector2.ZERO

# Use the same recovery rate as TutorialOverlay after the combo window closes.
const RECOVERY_HP_PER_SECOND := 95.0
var _last_hp: float
var _recovery_delay := 0.0

func _ready() -> void:
	fighter_name = "Training Dummy"
	player_id = 0
	max_hp = 500.0
	super._ready()
	supports_block = true
	attack_hitbox.attacker_node = self
	base_modulate = Color(1.0, 0.8, 0.4)
	if sprite:
		sprite.modulate = base_modulate
	respawn_position = global_position
	_last_hp = current_hp
	set_process(false)
	if GameManager.game_mode == "training":
		GameManager.ensure_settings_manager().settings_changed.connect(_on_training_settings_changed)
	hp_changed.connect(_on_hp_changed)
	_update_labels()

func set_behavior(next: Behavior) -> void:
	if behavior == next:
		return
	behavior = next
	_action_delay = 0.0
	# A menu change may cancel a jab or guard, never hitstun or a jump.
	if current_state in [State.BLOCK, State.ATTACK]:
		change_state(State.IDLE if is_on_floor() else State.FALL)

func _handle_state_physics(delta: float) -> void:
	var active := input_enabled and is_instance_valid(opponent) and opponent.current_state != State.DEAD
	if current_state == State.BLOCK:
		if active and not _is_block_hit:
			set_facing(int(signf(opponent.global_position.x - global_position.x)))
		process_block_state(delta, 0.0, active and behavior == Behavior.BLOCK and is_on_floor())
		return
	velocity.x = move_toward(velocity.x, 0.0, (800.0 if is_on_floor() else 200.0) * delta)
	if current_state in [State.HURT, State.DEAD, State.VICTORY]:
		return
	_action_delay = maxf(0.0, _action_delay - delta)
	if current_state == State.ATTACK or not is_on_floor():
		return
	if current_state != State.IDLE:
		change_state(State.IDLE)
	if not active or behavior == Behavior.IDLE or _action_delay > 0.0:
		return
	set_facing(int(signf(opponent.global_position.x - global_position.x)))
	match behavior:
		Behavior.BLOCK:
			start_block_stance()
		Behavior.JUMP:
			_action_delay = JUMP_INTERVAL
			velocity.y = jump_velocity
			change_state(State.JUMP)
			jumped.emit(false)
		Behavior.ATTACK:
			_action_delay = JAB_INTERVAL
			change_state(State.ATTACK)

# Animation callbacks use the normal Hitbox pipeline, including its per-swing guard.
func _enable_jab() -> void:
	if current_state == State.ATTACK and behavior == Behavior.ATTACK and input_enabled:
		attack_hitbox.enable_hitbox()

func _disable_jab() -> void:
	attack_hitbox.disable_hitbox()

func _finish_jab() -> void:
	if current_state == State.ATTACK:
		change_state(State.IDLE if is_on_floor() else State.FALL)

func _on_enter_state(new_state: State) -> void:
	if not anim_player:
		return
	match new_state:
		State.IDLE:
			anim_player.play("idle")
		State.BLOCK:
			anim_player.play("block")
		State.ATTACK:
			anim_player.play("combo_jab")
		State.JUMP:
			anim_player.play("jump")
		State.FALL:
			anim_player.play("fall")
		State.HURT:
			anim_player.play("hurt")
		State.DEAD:
			anim_player.play("hurt")

func _on_training_settings_changed(category: String) -> void:
	if category in ["gameplay", "all"]:
		_sync_recovery_processing()

func _sync_recovery_processing() -> void:
	# The post-hit window keeps elapsing while OFF. Once it ends, wait for a signal.
	set_process(GameManager.game_mode == "training" and current_hp > 0.0 and current_hp < max_hp
			and (_recovery_delay > 0.0 or GameManager.training_auto_regen))

func _on_hp_changed(cur: float, maximum: float) -> void:
	if cur <= 0.0 or cur >= maximum:
		_recovery_delay = 0.0
	elif cur < _last_hp:
		_recovery_delay = HUD.COMBO_WINDOW_SECONDS
	_last_hp = cur
	_sync_recovery_processing()
	_update_labels()

func _process(delta: float) -> void:
	if _recovery_delay > 0.0:
		_recovery_delay = maxf(0.0, _recovery_delay - delta)
		if _recovery_delay == 0.0:
			_sync_recovery_processing()
		return
	if not GameManager.training_auto_regen or current_state in [State.HURT, State.DEAD, State.VICTORY]:
		return
	current_hp = minf(max_hp, current_hp + RECOVERY_HP_PER_SECOND * delta)
	hp_changed.emit(current_hp, max_hp)

func _play_hurt_sfx(_data: CombatData) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("dummy_hit", 0.08)

func _update_labels() -> void:
	if hp_label:
		hp_label.text = "HP: %.1f%%" % (current_hp / max_hp * 100.0)
		# Color changes from green -> yellow -> red
		var ratio = current_hp / max_hp
		if ratio > 0.6:
			hp_label.modulate = Color(0.2, 1.0, 0.3)
		elif ratio > 0.3:
			hp_label.modulate = Color(1.0, 0.9, 0.2)
		else:
			hp_label.modulate = Color(1.0, 0.25, 0.25)

func respawn() -> void:
	_action_delay = 0.0
	current_state = State.IDLE
	global_position = respawn_position
	velocity = Vector2.ZERO
	current_hp = max_hp
	change_state(State.IDLE)
	hp_changed.emit(current_hp, max_hp)
	_update_labels()
	if sprite:
		sprite.modulate = Color(1.0, 0.8, 0.4) # Warm dummy tint
