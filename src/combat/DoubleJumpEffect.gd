extends Node2D

const DURATION: float = 0.28

var _elapsed: float = 0.0
var _facing: int = 1

func setup(world_position: Vector2, facing_direction: int) -> void:
	top_level = true
	global_position = world_position
	_facing = -1 if facing_direction < 0 else 1
	add_to_group("double_jump_effect")
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var progress: float = clampf(_elapsed / DURATION, 0.0, 1.0)
	var fade: float = 1.0 - progress
	var rise: float = progress * 14.0
	var center: Vector2 = Vector2(0.0, rise)
	var radius: float = 8.0 + progress * 19.0
	var ring_color := Color(0.18, 0.82, 1.0, fade * 0.9)
	draw_arc(center, radius, 0.0, TAU, 20, ring_color, 2.5 * fade + 0.5, true)
	draw_arc(center, radius * 0.58, 0.0, TAU, 16, Color(0.9, 0.98, 1.0, fade * 0.78), 1.5, true)
	var flash_points := PackedVector2Array([
		Vector2(0.0, -radius * 1.15),
		Vector2(radius * 0.22, -radius * 0.2),
		Vector2(radius * 1.1, 0.0),
		Vector2(radius * 0.22, radius * 0.2),
		Vector2(0.0, radius * 0.85),
		Vector2(-radius * 0.22, radius * 0.2),
		Vector2(-radius * 0.88, 0.0),
		Vector2(-radius * 0.22, -radius * 0.2)
	])
	var transformed := PackedVector2Array()
	for point: Vector2 in flash_points:
		transformed.append(Vector2(center.x + point.x * float(_facing), center.y + point.y))
	draw_colored_polygon(transformed, Color(0.55, 0.92, 1.0, fade * 0.48))
	var shard_alpha: float = fade * 0.85
	for index in range(6):
		var direction_angle: float = TAU * float(index) / 6.0 - PI * 0.5
		var direction := Vector2(cos(direction_angle) * float(_facing), sin(direction_angle))
		var start: Vector2 = center + direction * (radius * 0.62)
		var finish: Vector2 = center + direction * (radius + 5.0 + progress * 8.0)
		draw_line(start, finish, Color(0.93, 0.99, 1.0, shard_alpha), 2.0 * fade + 0.5, true)
