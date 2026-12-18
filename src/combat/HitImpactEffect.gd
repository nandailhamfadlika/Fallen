extends Node2D

var _direction: Vector2 = Vector2.RIGHT
var _strong: bool = false
var _elapsed: float = 0.0
var _duration: float = 0.13
var _accent_color: Color = Color(1.0, 0.78, 0.31)
var _is_blocked: bool = false


func setup(
	world_position: Vector2,
	direction: Vector2,
	strong_impact: bool,
	accent_color: Color = Color(1.0, 0.78, 0.31),
	is_blocked: bool = false
) -> void:
	global_position = world_position
	_direction = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	_strong = strong_impact
	_accent_color = accent_color
	_is_blocked = is_blocked
	_duration = 0.16 if _is_blocked else (0.19 if _strong else 0.13)
	z_index = 10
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

	if _is_blocked:
		# Guard shield ring in ice-cyan + attacker-tinted sparks so blocked hits are unmistakable
		var shield_radius := 16.0 + progress * 14.0
		var shield_col := Color(0.45, 0.88, 1.0, fade * 0.95)
		var spark_col := Color(_accent_color.r, _accent_color.g, _accent_color.b, fade * 0.85)
		draw_arc(Vector2.ZERO, shield_radius, 0.0, TAU, 20, shield_col, 2.8, true)
		draw_arc(Vector2.ZERO, shield_radius * 0.62, 0.0, TAU, 16, Color(0.85, 0.97, 1.0, fade), 1.6, true)
		for i in range(6):
			var ang := _direction.angle() + (float(i) - 2.5) * 0.38
			var r_dir := Vector2(cos(ang), sin(ang))
			draw_line(r_dir * (shield_radius * 0.7), r_dir * (shield_radius + 7.0), spark_col, 1.8, true)
		return

	var radius := (20.0 if _strong else 13.0) * (0.72 + progress * 0.72)
	var ray_count := 10 if _strong else 6
	var warm := Color(_accent_color.r, _accent_color.g, _accent_color.b, fade)
	var core_base := _accent_color.lightened(0.68)
	var core := Color(core_base.r, core_base.g, core_base.b, fade)
	var slash_length := (42.0 if _strong else 27.0) * (1.0 - progress * 0.25)
	var slash_width := 5.5 if _strong else 3.5
	var slash := PackedVector2Array([
		Vector2(-slash_length * 0.55, -slash_width),
		Vector2(slash_length * 0.45, -slash_width * 0.25),
		Vector2(slash_length * 0.68, 0.0),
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
		var outer := ray_dir * (radius + (9.0 if _strong else 4.0))
		draw_line(inner, outer, core if index % 2 == 0 else warm, 2.4 if _strong else 1.7, true)

	draw_arc(Vector2.ZERO, radius * 0.50, 0.0, TAU, 14, core, 2.2 if _strong else 1.4, true)
