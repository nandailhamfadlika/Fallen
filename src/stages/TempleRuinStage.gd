class_name TempleRuinStage
extends "res://src/stages/BaseStage.gd"

## TempleRuinStage - Reruntuhan Kuil Purba
## Multi-depth parallax stage dengan lentera berpartikel, brazier api, kuali tengah, dan kabut jurang.

const STAGE_CENTER := Vector2(640.0, 360.0)

@onready var _camera: Camera2D = get_node_or_null("Camera2D")
@onready var _bg_sky: Sprite2D = get_node_or_null("ParallaxLayers/BgSky")
@onready var _mid_chasm: Sprite2D = get_node_or_null("ParallaxLayers/MidChasm")
@onready var _central_shrine: Sprite2D = get_node_or_null("ParallaxLayers/CentralShrine")
@onready var _left_platform: Sprite2D = get_node_or_null("ParallaxLayers/LeftPlatform")
@onready var _right_platform: Sprite2D = get_node_or_null("ParallaxLayers/RightPlatform")
@onready var _fg_walls: Sprite2D = get_node_or_null("ParallaxLayers/ForegroundWalls")

var _parallax_entries: Array[Dictionary] = []
var _flicker_lights: Array[Dictionary] = []
var _anim_time: float = 0.0
var _glow_tex: Texture2D
var _particle_tex: Texture2D

func _get_stage_id() -> String:
	return "temple_ruin"

func _ready() -> void:
	super._ready()
	_glow_tex = _create_radial_texture(64, Color(1.0, 0.72, 0.28, 1.0), Color(1.0, 0.38, 0.08, 0.0))
	_particle_tex = _create_radial_texture(16, Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0))
	_setup_parallax()
	_setup_living_lights_and_particles()

func _process(delta: float) -> void:
	super._process(delta)
	_anim_time += delta
	_update_parallax(delta)
	_update_flicker_lights()

func _setup_parallax() -> void:
	_parallax_entries.clear()
	var specs := [
		{"node": _mid_chasm, "factor": 0.16},
		{"node": _central_shrine, "factor": 0.28},
	]
	for s in specs:
		if s.node:
			_parallax_entries.append({
				"node": s.node,
				"factor": s.factor,
				"base_pos": STAGE_CENTER,
				"current_offset": Vector2.ZERO
			})

func _update_parallax(delta: float) -> void:
	if not _camera:
		return
	var cam_delta: Vector2 = _camera.global_position - STAGE_CENTER
	var smooth_t: float = 1.0 - exp(-8.5 * delta)
	for entry in _parallax_entries:
		var node: Node2D = entry["node"]
		var strength: float = 1.0 - entry["factor"]
		var raw_x: float = -cam_delta.x * strength * 0.22
		var raw_y: float = -cam_delta.y * strength * 0.12
		var target_offset := Vector2(
			42.0 * (raw_x / (absf(raw_x) + 42.0)),
			22.0 * (raw_y / (absf(raw_y) + 22.0))
		)
		var cur_offset: Vector2 = entry["current_offset"].lerp(target_offset, smooth_t)
		entry["current_offset"] = cur_offset
		node.position = entry["base_pos"] + cur_offset

func _setup_living_lights_and_particles() -> void:
	# Left upper platform: hanging upper lantern, stone brazier, hanging lower lantern
	if _left_platform:
		_add_fire_source(_left_platform, Vector2(-228.0, -116.0), 0.72, 10, true)
		_add_fire_source(_left_platform, Vector2(-294.0, -88.0), 0.95, 16, false)
		_add_fire_source(_left_platform, Vector2(-396.0, 81.0), 0.68, 8, true)

	# Right upper platform: hanging upper lantern, stone brazier, hanging lower lantern
	if _right_platform:
		_add_fire_source(_right_platform, Vector2(228.0, -116.0), 0.72, 10, true)
		_add_fire_source(_right_platform, Vector2(307.0, -86.0), 0.95, 16, false)
		_add_fire_source(_right_platform, Vector2(405.0, 81.0), 0.68, 8, true)

	# Central temple shrine: two pedestal braziers + bronze cauldron
	if _central_shrine:
		_add_fire_source(_central_shrine, Vector2(-134.0, 23.0), 0.95, 14, false)
		_add_fire_source(_central_shrine, Vector2(146.0, 23.0), 0.95, 14, false)
		_add_fire_source(_central_shrine, Vector2(6.0, 47.0), 1.45, 22, false)
		_add_cauldron_smoke(_central_shrine, Vector2(6.0, 28.0))

	# Ambient blue mist particles floating in the chasm background
	if _mid_chasm:
		_add_chasm_mist(_mid_chasm)

func _add_fire_source(parent_node: Node2D, local_pos: Vector2, glow_scale: float, ember_count: int, is_lantern: bool) -> void:
	# Additive warm pulsing glow
	var glow := Sprite2D.new()
	glow.texture = _glow_tex
	glow.position = local_pos
	glow.scale = Vector2.ONE * glow_scale
	glow.modulate = Color(1.0, 0.78, 0.38, 0.55 if is_lantern else 0.7)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	parent_node.add_child(glow)

	_flicker_lights.append({
		"node": glow,
		"base_scale": glow_scale,
		"base_alpha": 0.52 if is_lantern else 0.68,
		"speed": randf_range(4.5, 7.5),
		"phase": randf_range(0.0, TAU)
	})

	# Rising ember sparks
	var particles := GPUParticles2D.new()
	particles.position = local_pos + Vector2(0.0, -4.0)
	particles.amount = ember_count
	particles.lifetime = 1.2 if is_lantern else 1.45
	particles.texture = _particle_tex
	particles.preprocess = 0.8

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 6.0 if is_lantern else 9.0
	pmat.direction = Vector3(0.0, -1.0, 0.0)
	pmat.spread = 28.0
	pmat.initial_velocity_min = 12.0
	pmat.initial_velocity_max = 28.0 if is_lantern else 38.0
	pmat.gravity = Vector3(0.0, -14.0, 0.0)
	pmat.scale_min = 0.14
	pmat.scale_max = 0.28 if is_lantern else 0.36
	pmat.color = Color(1.0, 0.68, 0.22, 0.9)
	particles.process_material = pmat
	particles.material = mat
	parent_node.add_child(particles)

func _add_cauldron_smoke(parent_node: Node2D, local_pos: Vector2) -> void:
	var smoke := GPUParticles2D.new()
	smoke.position = local_pos
	smoke.amount = 14
	smoke.lifetime = 2.6
	smoke.texture = _particle_tex
	smoke.preprocess = 1.2

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 12.0
	pmat.direction = Vector3(0.0, -1.0, 0.0)
	pmat.spread = 20.0
	pmat.initial_velocity_min = 10.0
	pmat.initial_velocity_max = 20.0
	pmat.gravity = Vector3(0.0, -6.0, 0.0)
	pmat.scale_min = 0.8
	pmat.scale_max = 1.8
	pmat.color = Color(0.55, 0.58, 0.68, 0.22)
	smoke.process_material = pmat
	parent_node.add_child(smoke)

func _add_chasm_mist(parent_node: Node2D) -> void:
	var mist := GPUParticles2D.new()
	mist.position = Vector2(0.0, 110.0)
	mist.amount = 28
	mist.lifetime = 5.5
	mist.texture = _particle_tex
	mist.preprocess = 2.5

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(440.0, 150.0, 1.0)
	pmat.direction = Vector3(1.0, -0.25, 0.0)
	pmat.spread = 25.0
	pmat.initial_velocity_min = 6.0
	pmat.initial_velocity_max = 16.0
	pmat.gravity = Vector3(0.0, -2.0, 0.0)
	pmat.scale_min = 0.35
	pmat.scale_max = 0.9
	pmat.color = Color(0.45, 0.72, 1.0, 0.24)
	mist.process_material = pmat
	parent_node.add_child(mist)

func _update_flicker_lights() -> void:
	for item in _flicker_lights:
		var node: Sprite2D = item["node"]
		if not is_instance_valid(node):
			continue
		var wave: float = sin(_anim_time * item["speed"] + item["phase"]) * 0.5 + sin(_anim_time * item["speed"] * 1.73 + item["phase"]) * 0.5
		node.modulate.a = clamp(item["base_alpha"] + wave * 0.14, 0.2, 0.95)
		var s: float = item["base_scale"] * (1.0 + wave * 0.07)
		node.scale = Vector2(s, s)

func _create_radial_texture(sz: int, inner_col: Color, outer_col: Color) -> GradientTexture2D:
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
