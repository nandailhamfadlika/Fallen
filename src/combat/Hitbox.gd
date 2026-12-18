class_name Hitbox
extends Area2D

signal hit_landed(target, combat_data)

@export var damage: float = 10.0
@export var base_knockback: float = 350.0
@export var knockback_direction: Vector2 = Vector2(1.0, -0.3)
@export var hitstun_duration: float = 0.22
@export var hitstop_duration: float = 0.08

const STACKED_BACK_OVERLAP: float = -10.0

var attacker_node = null
var _base_center_x: float = 0.0
var _normalized_shape: bool = false
var _hit_targets: Array[Node] = []
var _anim_connected: bool = false


func _ready() -> void:
	collision_layer = 4  # Layer 3: Hitboxes
	collision_mask = 8   # Layer 4: Hurtboxes
	monitoring = false   # Never start active until an attack swing explicitly enables it
	monitorable = true
	_normalize_for_stacked_and_flip()
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)


func _normalize_for_stacked_and_flip() -> void:
	if _normalized_shape:
		return
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not shape_node or not (shape_node.shape is RectangleShape2D):
		_base_center_x = absf(position.x)
		_normalized_shape = true
		return

	# Duplicate shape so per-instance resizing never mutates shared resources
	var rect := (shape_node.shape as RectangleShape2D).duplicate() as RectangleShape2D
	shape_node.shape = rect

	# Preserve original forward reach while extending back edge to STACKED_BACK_OVERLAP (-10px)
	# so stacked fighters overlapping on the same X coordinate reliably connect.
	var combined_x: float = absf(position.x) + absf(shape_node.position.x)
	var combined_y: float = position.y + shape_node.position.y
	var front_reach: float = combined_x + rect.size.x * 0.5
	var back_edge: float = STACKED_BACK_OVERLAP
	if front_reach > back_edge + 8.0:
		rect.size.x = front_reach - back_edge
		_base_center_x = (front_reach + back_edge) * 0.5
	else:
		_base_center_x = combined_x

	position = Vector2(_base_center_x, combined_y)
	shape_node.position = Vector2.ZERO
	_normalized_shape = true

	if attacker_node and "facing_direction" in attacker_node:
		set_facing_dir(int(attacker_node.facing_direction))


func set_facing_dir(dir: int) -> void:
	if dir == 0:
		return
	if not _normalized_shape:
		_normalize_for_stacked_and_flip()
	position.x = _base_center_x * float(signi(dir))


func set_custom_box(center_offset: Vector2, box_size: Vector2, facing_dir: int) -> void:
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node and shape_node.shape is RectangleShape2D:
		if not _normalized_shape:
			shape_node.shape = (shape_node.shape as RectangleShape2D).duplicate()
			_normalized_shape = true
		var rect := shape_node.shape as RectangleShape2D
		var raw_center_x: float = absf(center_offset.x)
		var front_reach: float = raw_center_x + box_size.x * 0.5
		var back_edge: float = -14.0
		rect.size = Vector2(maxf(box_size.x, front_reach - back_edge), box_size.y)
		_base_center_x = (front_reach + back_edge) * 0.5
		shape_node.position = Vector2.ZERO
		var s_dir: int = 1 if facing_dir >= 0 else -1
		position = Vector2(_base_center_x * float(s_dir), center_offset.y)


func _physics_process(_delta: float) -> void:
	_ensure_anim_signal()

	# Hard safety guard against phantom/ghost hitboxes:
	# If attacker left State.ATTACK (5) for ANY reason (HURT, BLOCK, IDLE, DASH, DEAD), kill monitoring immediately!
	if not _is_attacker_actively_attacking():
		if monitoring:
			monitoring = false
		if not _hit_targets.is_empty():
			_hit_targets.clear()
		return

	if not monitoring:
		if not _hit_targets.is_empty():
			_hit_targets.clear()
		return

	# Poll already-overlapping Hurtboxes so stacked fighters (dx ~ 0) connect on the very first active frame
	for area in get_overlapping_areas():
		_try_hit_area(area)


func _ensure_anim_signal() -> void:
	if _anim_connected or not is_instance_valid(attacker_node) or not ("anim_player" in attacker_node):
		return
	var ap: AnimationPlayer = attacker_node.anim_player
	if ap:
		if not ap.current_animation_changed.is_connected(_on_attacker_anim_changed):
			ap.current_animation_changed.connect(_on_attacker_anim_changed)
		_anim_connected = true


func _on_attacker_anim_changed(_new_anim: String) -> void:
	# Synchronously reset per-swing targets and turn off any leftover active hitbox from an interrupted prior step
	_hit_targets.clear()
	if monitoring:
		monitoring = false


func _is_attacker_actively_attacking() -> bool:
	if not is_instance_valid(attacker_node):
		return false
	if "current_state" in attacker_node and "State" in attacker_node:
		return attacker_node.current_state == attacker_node.State.ATTACK
	return false


func _on_area_entered(area: Area2D) -> void:
	_try_hit_area(area)


func _try_hit_area(area: Area2D) -> void:
	if not monitoring or not _is_attacker_actively_attacking():
		return
	if not (area is Hurtbox) or area.owner == null or area.owner == attacker_node:
		return
	if _hit_targets.has(area.owner):
		return

	_hit_targets.append(area.owner)

	var dir: Vector2 = knockback_direction
	if attacker_node and "facing_direction" in attacker_node:
		dir.x = absf(dir.x) * float(attacker_node.facing_direction)

	var data := CombatData.new(damage, base_knockback, dir, hitstun_duration, hitstop_duration, attacker_node)
	area.take_hit(data)
	hit_landed.emit(area.owner, data)


func enable_hitbox() -> void:
	_hit_targets.clear()
	monitoring = true


func disable_hitbox() -> void:
	monitoring = false
	_hit_targets.clear()
