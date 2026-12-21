extends Node2D

const LIGHT_DURATION: float = 0.14
const HEAVY_DURATION: float = 0.18
const MAX_SHARDS_LIGHT: int = 5
const MAX_SHARDS_HEAVY: int = 9

var _direction: Vector2 = Vector2.RIGHT
var _strong: bool = false
var _elapsed: float = 0.0
var _duration: float = LIGHT_DURATION
var _accent_color: Color = Color(1.0, 0.78, 0.31)
var _is_blocked: bool = false
var _particle_angles: PackedFloat32Array = PackedFloat32Array()
var _particle_speeds: PackedFloat32Array = PackedFloat32Array()
var _particle_sizes: PackedFloat32Array = PackedFloat32Array()
var _particle_warmth: PackedFloat32Array = PackedFloat32Array()


func setup(
	world_position: Vector2,
	direction: Vector2,
	strong_impact: bool,
	accent_color: Color = Color(1.0, 0.78, 0.31),
	is_blocked: bool = false
) -> void:
	global_position = world_position
	top_level = true
	_direction = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	_strong = strong_impact
	_accent_color = accent_color
	_is_blocked = is_blocked
	_duration = 0.16 if _is_blocked else (HEAVY_DURATION if _strong else LIGHT_DURATION)
	if not _is_blocked:
		_build_shards()
	add_to_group("hit_impact_effect")
	set_process(true)
	queue_redraw()

func _build_shards() -> void:
	_particle_angles.clear()
	_particle_speeds.clear()
	_particle_sizes.clear()
	_particle_warmth.clear()
	var random := RandomNumberGenerator.new()
	random.randomize()
	var count: int = MAX_SHARDS_HEAVY if _strong else MAX_SHARDS_LIGHT
	for index in range(count):
		var spread: float = TAU * float(index) / float(count)
		_particle_angles.append(_direction.angle() + spread + random.randf_range(-0.24, 0.24))
		_particle_speeds.append(random.randf_range(90.0, 145.0) if _strong else random.randf_range(55.0, 92.0))
		_particle_sizes.append(random.randf_range(2.5, 4.2) if _strong else random.randf_range(1.8, 3.2))
		_particle_warmth.append(random.randf_range(0.0, 1.0))


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var progress: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - progress, 2.0)
	var flash_fade: float = 1.0 - clampf(progress / 0.42, 0.0, 1.0)
	var slash_fade: float = 1.0 - clampf(progress / 0.82, 0.0, 1.0)

	if _is_blocked:
		var shield_radius: float = 16.0 + progress * 14.0
		var shield_col := Color(0.45, 0.88, 1.0, (1.0 - progress) * 0.95)
		var spark_col := Color(_accent_color.r, _accent_color.g, _accent_color.b, (1.0 - progress) * 0.85)
		draw_arc(Vector2.ZERO, shield_radius, 0.0, TAU, 20, shield_col, 2.8, true)
		draw_arc(Vector2.ZERO, shield_radius * 0.62, 0.0, TAU, 16, Color(0.85, 0.97, 1.0, 1.0 - progress), 1.6, true)
		for i in range(6):
			var angle: float = _direction.angle() + (float(i) - 2.5) * 0.38
			var ray_direction := Vector2(cos(angle), sin(angle))
			draw_line(ray_direction * (shield_radius * 0.7), ray_direction * (shield_radius + 7.0), spark_col, 1.8, true)
		return

	var angle: float = _direction.angle()
	var slash_length: float = 38.0 if _strong else 26.0
	var slash_width: float = 5.5 if _strong else 3.5
	var cyan := Color(0.18, 0.78, 1.0, slash_fade)
	var blue := Color(0.16, 0.38, 1.0, slash_fade * 0.78)
	var white := Color(0.96, 1.0, 1.0, flash_fade)
	_draw_slash(slash_length * (0.9 + eased * 0.1), slash_width * 1.45, angle, blue)
	_draw_slash(slash_length * (0.82 + eased * 0.18), slash_width, angle, cyan)
	_draw_slash(slash_length * 0.74, slash_width * 0.26, angle, white)

	var burst_radius: float = (13.0 if _strong else 8.5) * (0.68 + eased * 0.42)
	var burst_points: int = 10 if _strong else 6
	draw_colored_polygon(_make_star(burst_radius, burst_radius * 0.43, burst_points, angle), Color(0.36, 0.83, 1.0, flash_fade * (1.0 if _strong else 0.68)))
	draw_colored_polygon(_make_star(burst_radius * 0.52, burst_radius * 0.18, 8, angle), white)
	draw_circle(Vector2.ZERO, (2.6 if _strong else 1.8) * flash_fade, Color.WHITE)
	_draw_shards(progress, eased)

func _draw_slash(length: float, width: float, angle: float, color: Color) -> void:
	var blade := PackedVector2Array([
		Vector2(-length * 0.58, -width * 0.34),
		Vector2(length * 0.28, -width * 0.2),
		Vector2(length * 0.62, 0.0),
		Vector2(length * 0.22, width * 0.2),
		Vector2(-length * 0.48, width * 0.34),
		Vector2(-length * 0.2, 0.0)
	])
	draw_colored_polygon(_transform_points(blade, Transform2D(angle, Vector2.ZERO)), color)

func _draw_shards(progress: float, eased: float) -> void:
	for index in range(_particle_angles.size()):
		var ray := Vector2(cos(_particle_angles[index]), sin(_particle_angles[index]))
		var travel: float = _particle_speeds[index] * _duration * eased
		var center: Vector2 = ray * (3.0 + travel)
		var shard_size: float = _particle_sizes[index] * (1.0 - progress * 0.3)
		var alpha: float = 1.0 - clampf((progress - 0.22) / 0.78, 0.0, 1.0)
		var tail: Vector2 = center - ray * shard_size * (2.4 if _strong else 1.8)
		var shard_color := Color(0.24, 0.72, 1.0, alpha)
		if _particle_warmth[index] > 0.88:
			shard_color = Color(1.0, 0.72, 0.32, alpha * 0.9)
		elif index % 3 == 0:
			shard_color = Color(0.92, 0.98, 1.0, alpha)
		draw_line(tail, center, shard_color, shard_size * (0.8 if _strong else 0.65), true)
		var shard := PackedVector2Array([
			Vector2(shard_size * 1.7, 0.0),
			Vector2(-shard_size * 0.15, shard_size * 0.55),
			Vector2(-shard_size * 0.9, 0.0),
			Vector2(-shard_size * 0.15, -shard_size * 0.55)
		])
		draw_colored_polygon(_transform_points(shard, Transform2D(_particle_angles[index], center)), shard_color)

func _make_star(outer_radius: float, inner_radius: float, points: int, start_angle: float) -> PackedVector2Array:
	var vertices := PackedVector2Array()
	for index in range(points * 2):
		var radius: float = outer_radius if index % 2 == 0 else inner_radius
		var angle: float = start_angle + TAU * float(index) / float(points * 2)
		vertices.append(Vector2(cos(angle), sin(angle)) * radius)
	return vertices

func _transform_points(points: PackedVector2Array, transform: Transform2D) -> PackedVector2Array:
	var transformed := PackedVector2Array()
	for point in points:
		transformed.append(transform * point)
	return transformed
