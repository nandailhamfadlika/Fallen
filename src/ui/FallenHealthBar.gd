extends Control

@export var fill_from_right: bool = false

var _accent_color: Color = Color(0.2, 0.85, 1.0)
var _fill_texture: GradientTexture2D
var _frame_style: StyleBoxFlat
var _health_ratio: float = 1.0
var _trail_ratio: float = 1.0
var _target_ratio: float = 1.0
var _flash_strength: float = 0.0
var _warning_strength: float = 0.0
var _initialized: bool = false
var _health_tween: Tween
var _trail_tween: Tween
var _flash_tween: Tween
var _warning_tween: Tween

func _ready() -> void:
	custom_minimum_size = Vector2(360, 24)
	_build_frame()
	_build_gradient()
	queue_redraw()

func set_accent_color(color: Color) -> void:
	_accent_color = color
	_build_gradient()
	queue_redraw()

func set_health_percent(percent: float, continuous_healing: bool = false) -> void:
	var next_ratio := clampf(percent / 100.0, 0.0, 1.0)
	# Recovery already interpolates the actual HP. Don't restart two tweens per tick.
	if not _initialized or (continuous_healing and next_ratio > _target_ratio):
		if _health_tween and _health_tween.is_valid():
			_health_tween.kill()
		if _trail_tween and _trail_tween.is_valid():
			_trail_tween.kill()
		_initialized = true
		_target_ratio = next_ratio
		_health_ratio = next_ratio
		_trail_ratio = next_ratio
		queue_redraw()
		_update_low_health_warning(next_ratio)
		return

	var taking_damage := next_ratio < _target_ratio
	_target_ratio = next_ratio
	if _health_tween and _health_tween.is_valid():
		_health_tween.kill()
	_health_tween = create_tween()
	_health_tween.tween_method(_set_health_ratio, _health_ratio, next_ratio, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if _trail_tween and _trail_tween.is_valid():
		_trail_tween.kill()
	_trail_tween = create_tween()
	if taking_damage:
		_trail_tween.tween_interval(0.2)
		_trail_tween.tween_method(_set_trail_ratio, _trail_ratio, next_ratio, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_play_damage_flash()
	else:
		_trail_tween.tween_method(_set_trail_ratio, _trail_ratio, next_ratio, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_update_low_health_warning(next_ratio)

func _set_health_ratio(value: float) -> void:
	_health_ratio = value
	queue_redraw()

func _set_trail_ratio(value: float) -> void:
	_trail_ratio = value
	queue_redraw()

func _set_flash_strength(value: float) -> void:
	_flash_strength = value
	queue_redraw()

func _set_warning_strength(value: float) -> void:
	_warning_strength = value
	queue_redraw()

func _play_damage_flash() -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_set_flash_strength(0.38)
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash_strength, 0.38, 0.0, 0.16)

func _update_low_health_warning(ratio: float) -> void:
	if ratio <= 0.25:
		if _warning_tween and _warning_tween.is_valid():
			return
		_warning_tween = create_tween().set_loops()
		_warning_tween.tween_method(_set_warning_strength, 0.12, 0.55, 0.55)
		_warning_tween.tween_method(_set_warning_strength, 0.55, 0.12, 0.55)
	else:
		if _warning_tween and _warning_tween.is_valid():
			_warning_tween.kill()
		_set_warning_strength(0.0)

func _build_gradient() -> void:
	var gradient := Gradient.new()
	var dark_color := _accent_color.darkened(0.42)
	var bright_color := _accent_color.lightened(0.28)
	if fill_from_right:
		gradient.colors = PackedColorArray([bright_color, _accent_color, dark_color])
	else:
		gradient.colors = PackedColorArray([dark_color, _accent_color, bright_color])
	gradient.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	_fill_texture = GradientTexture2D.new()
	_fill_texture.gradient = gradient
	_fill_texture.width = 256
	_fill_texture.height = 1
	_fill_texture.fill_from = Vector2(0.0, 0.0)
	_fill_texture.fill_to = Vector2(1.0, 0.0)

func _build_frame() -> void:
	_frame_style = StyleBoxFlat.new()
	_frame_style.bg_color = Color(0.035, 0.04, 0.055, 1.0)
	_frame_style.border_width_left = 2
	_frame_style.border_width_top = 2
	_frame_style.border_width_right = 2
	_frame_style.border_width_bottom = 2
	_frame_style.border_color = Color(0.58, 0.52, 0.4, 1.0)
	_frame_style.corner_radius_top_left = 5
	_frame_style.corner_radius_top_right = 5
	_frame_style.corner_radius_bottom_right = 5
	_frame_style.corner_radius_bottom_left = 5
	_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	_frame_style.shadow_size = 4

func _draw() -> void:
	if size.x <= 6.0 or size.y <= 6.0:
		return
	var outer_rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_frame_style, outer_rect)
	if _warning_strength > 0.0:
		draw_rect(outer_rect.grow(1.0), Color(1.0, 0.2, 0.16, _warning_strength * 0.82), false, 3.0)

	var track_rect := Rect2(Vector2(3.0, 3.0), size - Vector2(6.0, 6.0))
	draw_rect(track_rect, Color(0.012, 0.018, 0.028, 1.0))
	var fill_rect := track_rect.grow(-2.0)
	var trail_width := fill_rect.size.x * _trail_ratio
	var health_width := fill_rect.size.x * _health_ratio
	var trail_rect := Rect2(fill_rect.position, Vector2(trail_width, fill_rect.size.y))
	var health_rect := Rect2(fill_rect.position, Vector2(health_width, fill_rect.size.y))
	if fill_from_right:
		trail_rect.position.x = fill_rect.end.x - trail_width
		health_rect.position.x = fill_rect.end.x - health_width
	if trail_width > 0.0:
		var trail_color := _accent_color.darkened(0.38).lerp(Color(0.48, 0.42, 0.34), 0.2)
		draw_rect(trail_rect, trail_color)
	if health_width > 0.0 and _fill_texture:
		draw_texture_rect(_fill_texture, health_rect, false)
		draw_rect(Rect2(health_rect.position, Vector2(health_rect.size.x, 1.0)), Color(1.0, 1.0, 1.0, 0.23))
	if _flash_strength > 0.0:
		draw_rect(fill_rect, Color(1.0, 1.0, 1.0, _flash_strength))
	draw_line(Vector2(4.0, size.y - 3.0), Vector2(size.x - 4.0, size.y - 3.0), Color(0.82, 0.72, 0.52, 0.68), 1.0)
