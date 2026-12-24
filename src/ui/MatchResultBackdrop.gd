extends Control

## Atmospheric Dark-Fantasy Neo-Geo full-screen backdrop for Victory & Defeat screens.
## Preserves visibility of the live zoomed-in arena behind top/bottom obsidian vignettes,
## adds metallic gothic corner filigree frames, subtle arcade scanlines, and floating embers/ash.

var theme_mode: String = "victory" # "victory", "defeat", or "draw"
var _time: float = 0.0
var _particles: Array[Dictionary] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_seed_particles()
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)

func set_theme_mode(mode: String) -> void:
	theme_mode = mode
	_seed_particles()
	queue_redraw()

func _seed_particles() -> void:
	_particles.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xFA11E4 if theme_mode == "victory" else 0xDEFEA7
	for i in range(24):
		_particles.append({
			"nx": rng.randf_range(0.05, 0.95),
			"ny": rng.randf_range(0.05, 0.95),
			"speed": rng.randf_range(0.025, 0.068),
			"drift": rng.randf_range(-0.018, 0.018),
			"phase": rng.randf_range(0.0, TAU),
			"radius": rng.randf_range(1.4, 3.1)
		})

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for p: Dictionary in _particles:
		if theme_mode == "victory":
			p["ny"] = fposmod(float(p["ny"]) - float(p["speed"]) * delta, 1.0)
		else:
			p["ny"] = fposmod(float(p["ny"]) + float(p["speed"]) * 0.65 * delta, 1.0)
		p["nx"] = fposmod(float(p["nx"]) + float(p["drift"]) * delta, 1.0)
	queue_redraw()

func _draw() -> void:
	if size.x <= 8.0 or size.y <= 8.0:
		return

	# 1. Base translucent obsidian veil (keeps live zoomed arena visible underneath)
	var base_tint := Color(0.025, 0.020, 0.035, 0.74)
	if theme_mode == "defeat":
		base_tint = Color(0.032, 0.014, 0.022, 0.80)
	elif theme_mode == "draw":
		base_tint = Color(0.026, 0.024, 0.030, 0.78)
	draw_rect(Rect2(Vector2.ZERO, size), base_tint)

	# 2. Top & bottom dark-fantasy cinematic letterbox vignette bands (hides HUD clutter cleanly)
	var top_h: float = size.y * 0.22
	var bot_h: float = size.y * 0.24
	var steps := 10
	for i in range(steps):
		var t := float(i) / float(steps)
		var alpha_top := lerpf(0.72, 0.0, t)
		draw_rect(Rect2(0.0, t * top_h, size.x, top_h / float(steps) + 1.0), Color(0.01, 0.008, 0.016, alpha_top))
		var alpha_bot := lerpf(0.0, 0.78, t)
		draw_rect(Rect2(0.0, size.y - bot_h + t * bot_h, size.x, bot_h / float(steps) + 1.0), Color(0.01, 0.008, 0.016, alpha_bot))

	# 3. Ambient theme spotlight (smooth multi-ring radial gradient)
	var pulse := 0.5 + 0.5 * sin(_time * 2.0)
	if theme_mode == "victory":
		_draw_soft_glow(Vector2(size.x * 0.28, size.y * 0.48), size.y * 0.44, Color(0.95, 0.70, 0.18, 0.10 + 0.03 * pulse))
		_draw_soft_glow(Vector2(size.x * 0.50, size.y * 0.11), size.y * 0.25, Color(0.98, 0.78, 0.26, 0.11))
	elif theme_mode == "defeat":
		_draw_soft_glow(Vector2(size.x * 0.28, size.y * 0.52), size.y * 0.44, Color(0.75, 0.08, 0.14, 0.13 + 0.03 * pulse))
		_draw_soft_glow(Vector2(size.x * 0.50, size.y * 0.11), size.y * 0.26, Color(0.70, 0.06, 0.10, 0.13))

	# 4. Subtle Neo-Geo arcade scanlines
	var line_col := Color(0.0, 0.0, 0.0, 0.10)
	var y_pos := 0.0
	while y_pos < size.y:
		draw_line(Vector2(0.0, y_pos), Vector2(size.x, y_pos), line_col, 1.0)
		y_pos += 4.0

	# 5. Floating soul-embers (Victory) or crimson ash cinders (Defeat)
	for p: Dictionary in _particles:
		var px: float = float(p["nx"]) * size.x + sin(_time * 1.7 + float(p["phase"])) * 8.0
		var py: float = float(p["ny"]) * size.y
		var flicker := 0.45 + 0.55 * sin(_time * 3.1 + float(p["phase"]))
		var p_col := Color(1.0, 0.80, 0.30, 0.38 * flicker)
		if theme_mode == "defeat":
			p_col = Color(0.90, 0.20, 0.24, 0.34 * flicker)
		elif theme_mode == "draw":
			p_col = Color(0.78, 0.75, 0.72, 0.26 * flicker)
		draw_circle(Vector2(px, py), float(p["radius"]), p_col)

	# 6. Outer gothic metallic frame & corner ornaments
	_draw_gothic_outer_frame()

func _draw_soft_glow(center: Vector2, max_radius: float, peak_col: Color) -> void:
	const RINGS := 8
	var step_a: float = peak_col.a / float(RINGS)
	for i in range(RINGS):
		var frac := 1.0 - (float(i) / float(RINGS)) * 0.82
		draw_circle(center, max_radius * frac, Color(peak_col.r, peak_col.g, peak_col.b, step_a))

func _draw_gothic_outer_frame() -> void:
	var pad := 16.0
	var rect := Rect2(Vector2(pad, pad), size - Vector2(pad * 2.0, pad * 2.0))
	var primary_metal := Color(0.84, 0.63, 0.22, 0.52)
	var secondary_metal := Color(0.55, 0.16, 0.18, 0.42)
	if theme_mode == "defeat":
		primary_metal = Color(0.76, 0.16, 0.20, 0.55)
		secondary_metal = Color(0.42, 0.32, 0.34, 0.38)
	elif theme_mode == "draw":
		primary_metal = Color(0.66, 0.62, 0.56, 0.46)
		secondary_metal = Color(0.42, 0.36, 0.36, 0.34)

	draw_rect(rect, secondary_metal, false, 1.0)
	var arm := 42.0
	var corners := [
		[rect.position, Vector2(1, 0), Vector2(0, 1)],
		[Vector2(rect.end.x, rect.position.y), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(rect.position.x, rect.end.y), Vector2(1, 0), Vector2(0, -1)],
		[rect.end, Vector2(-1, 0), Vector2(0, -1)]
	]
	for c in corners:
		var origin: Vector2 = c[0]
		var dx: Vector2 = c[1]
		var dy: Vector2 = c[2]
		draw_line(origin, origin + dx * arm, primary_metal, 2.5)
		draw_line(origin, origin + dy * arm, primary_metal, 2.5)
		var inset := origin + (dx + dy) * 6.0
		draw_line(inset, inset + dx * (arm * 0.62), primary_metal, 1.3)
		draw_line(inset, inset + dy * (arm * 0.62), primary_metal, 1.3)
