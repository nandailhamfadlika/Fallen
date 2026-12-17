class_name ParallaxStageHelper
extends RefCounted

## Shared helper for multi-depth camera parallax, drifting clouds/mist,
## flickering glows, and thematic GPUParticles2D across Fallen stages.

const PARALLAX_GAIN := Vector2(0.22, 0.12)
const MAX_PARALLAX_OFFSET := Vector2(42.0, 22.0)
const PARALLAX_SMOOTH_SPEED := 8.5

var _camera: Camera2D
var _stage_center: Vector2 = Vector2(640.0, 360.0)
var _time: float = 0.0

var _parallax_entries: Array[Dictionary] = []
var _drift_entries: Array[Dictionary] = []
var _sway_entries: Array[Dictionary] = []
var _flicker_entries: Array[Dictionary] = []

var _soft_dot_tex: Texture2D
var _streak_tex: Texture2D

func _init(camera: Camera2D, stage_center: Vector2 = Vector2(640.0, 360.0)) -> void:
	_camera = camera
	_stage_center = stage_center
	_soft_dot_tex = create_radial_texture(16, Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0))
	_streak_tex = _create_streak_texture(4, 24)

func add_parallax_layer(node: Node2D, factor: float) -> void:
	if not node:
		return
	_parallax_entries.append({
		"node": node,
		"factor": factor,
		"base_pos": node.position,
		"current_offset": Vector2.ZERO
	})

func add_drifting_layer(node: Node2D, amplitude: Vector2, speed: float, phase: float = 0.0) -> void:
	if not node:
		return
	_drift_entries.append({
		"node": node,
		"base_pos": node.position,
		"amplitude": amplitude,
		"speed": speed,
		"phase": phase
	})

func add_sway_layer(node: Node2D, angle_deg: float, speed: float, phase: float = 0.0) -> void:
	if not node:
		return
	_sway_entries.append({
		"node": node,
		"base_rot": node.rotation,
		"amp_rad": deg_to_rad(angle_deg),
		"speed": speed,
		"phase": phase
	})

func add_flicker_glow(parent_node: Node2D, local_pos: Vector2, glow_scale: float, inner_col: Color, outer_col: Color, base_alpha: float = 0.55) -> void:
	if not parent_node:
		return
	var glow := Sprite2D.new()
	glow.texture = create_radial_texture(64, inner_col, outer_col)
	glow.position = local_pos
	glow.scale = Vector2.ONE * glow_scale
	glow.modulate = Color(1.0, 1.0, 1.0, base_alpha)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	parent_node.add_child(glow)

	_flicker_entries.append({
		"node": glow,
		"base_scale": glow_scale,
		"base_alpha": base_alpha,
		"speed": randf_range(4.0, 7.0),
		"phase": randf_range(0.0, TAU)
	})

func create_particles(
	parent_node: Node2D,
	local_pos: Vector2,
	amount: int,
	lifetime: float,
	box_extents: Vector3,
	direction: Vector3,
	spread: float,
	speed_min: float,
	speed_max: float,
	gravity_vec: Vector3,
	scale_min: float,
	scale_max: float,
	color: Color,
	additive: bool = false,
	use_streak: bool = false
) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.position = local_pos
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = min(lifetime * 0.6, 2.0)
	p.texture = _streak_tex if use_streak else _soft_dot_tex

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = box_extents
	pmat.direction = direction
	pmat.spread = spread
	pmat.initial_velocity_min = speed_min
	pmat.initial_velocity_max = speed_max
	pmat.gravity = gravity_vec
	pmat.scale_min = scale_min
	pmat.scale_max = scale_max
	pmat.color = color
	p.process_material = pmat

	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = mat

	if parent_node:
		parent_node.add_child(p)
	return p

func update(delta: float) -> void:
	_time += delta
	var cam_delta := Vector2.ZERO
	if _camera and is_instance_valid(_camera):
		cam_delta = _camera.global_position - _stage_center

	# Map of node -> drift offset so parallax + drift combine cleanly if both apply
	var drift_offsets := {}
	for d in _drift_entries:
		var node: Node2D = d["node"]
		if not is_instance_valid(node):
			continue
		var dx: float = sin(_time * d["speed"] + d["phase"]) * d["amplitude"].x
		var dy: float = cos(_time * d["speed"] * 0.7 + d["phase"]) * d["amplitude"].y
		drift_offsets[node] = Vector2(dx, dy)
		node.position = d["base_pos"] + Vector2(dx, dy)

	var smooth_t: float = 1.0 - exp(-PARALLAX_SMOOTH_SPEED * delta)
	for entry in _parallax_entries:
		var node: Node2D = entry["node"]
		if not is_instance_valid(node):
			continue
		var strength: float = 1.0 - entry["factor"]
		var raw_x: float = -cam_delta.x * strength * PARALLAX_GAIN.x
		var raw_y: float = -cam_delta.y * strength * PARALLAX_GAIN.y
		# Soft asymptotic easing instead of a hard clamp wall
		var target_offset := Vector2(
			MAX_PARALLAX_OFFSET.x * (raw_x / (absf(raw_x) + MAX_PARALLAX_OFFSET.x)),
			MAX_PARALLAX_OFFSET.y * (raw_y / (absf(raw_y) + MAX_PARALLAX_OFFSET.y))
		)
		var cur_offset: Vector2 = entry["current_offset"].lerp(target_offset, smooth_t)
		entry["current_offset"] = cur_offset
		var extra: Vector2 = drift_offsets.get(node, Vector2.ZERO)
		node.position = entry["base_pos"] + cur_offset + extra

	for sw in _sway_entries:
		var node: Node2D = sw["node"]
		if is_instance_valid(node):
			node.rotation = sw["base_rot"] + sin(_time * sw["speed"] + sw["phase"]) * sw["amp_rad"]

	for fl in _flicker_entries:
		var node: Sprite2D = fl["node"]
		if not is_instance_valid(node):
			continue
		var wave: float = sin(_time * fl["speed"] + fl["phase"]) * 0.5 + sin(_time * fl["speed"] * 1.73 + fl["phase"]) * 0.5
		node.modulate.a = clamp(fl["base_alpha"] + wave * 0.14, 0.2, 0.95)
		var s: float = fl["base_scale"] * (1.0 + wave * 0.07)
		node.scale = Vector2(s, s)

func create_radial_texture(sz: int, inner_col: Color, outer_col: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, inner_col)
	grad.set_color(1, outer_col)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = sz
	tex.height = sz
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	return tex

func _create_streak_texture(w: int, h: int) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.5, Color(1.0, 1.0, 1.0, 0.95))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = w
	tex.height = h
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	return tex
