extends Node2D

var _direction: Vector2 = Vector2.RIGHT
var _strong: bool = false
var _elapsed: float = 0.0
var _duration: float = 0.13

func setup(world_position: Vector2, direction: Vector2, strong_impact: bool) -> void:
	global_position = world_position
	_direction = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	_strong = strong_impact
	_duration = 0.18 if _strong else 0.12
	add_to_group("hit_impact_effect")
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var progress := clampf(_elapsed / _duration, 0.0, 1.0)
	var fade := 1.0 - progress
	var radius := (18.0 if _strong else 11.0) * (0.72 + progress * 0.7)
	var ray_count := 10 if _strong else 6
	var warm := Color(1.0, 0.78, 0.31, fade)
	var core := Color(1.0, 0.96, 0.78, fade)
	var slash_length := (38.0 if _strong else 24.0) * (1.0 - progress * 0.25)
	var slash_width := 5.0 if _strong else 3.0
	var slash := PackedVector2Array([
		Vector2(-slash_length * 0.55, -slash_width),
		Vector2(slash_length * 0.45, -slash_width * 0.25),
		Vector2(slash_length * 0.65, 0.0),
		Vector2(slash_length * 0.45, slash_width * 0.25),
		Vector2(-slash_length * 0.55, slash_width)
	])
	var rotation_transform := Transform2D(_direction.angle(), Vector2.ZERO)
	var rotated_slash := PackedVector2Array()
	for point in slash:
		rotated_slash.append(rotation_transform * point)
	draw_colored_polygon(rotated_slash, warm)

	for index in range(ray_count):
		var angle := TAU * float(index) / float(ray_count) + _direction.angle()
		var ray_dir := Vector2(cos(angle), sin(angle))
		var inner := ray_dir * (radius * 0.42)
		var outer := ray_dir * (radius + (8.0 if _strong else 3.0))
		draw_line(inner, outer, core if index % 2 == 0 else warm, 2.2 if _strong else 1.5, true)

	draw_arc(Vector2.ZERO, radius * 0.48, 0.0, TAU, 12, core, 2.0 if _strong else 1.2, true)