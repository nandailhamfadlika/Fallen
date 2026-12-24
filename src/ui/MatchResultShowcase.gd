extends Control

## Neo-Geo pixel-art animated character showcase for Victory & Defeat screens.
## Supports one-shot triumphant victory poses (holding final frame with golden aura)
## and defeat collapse poses (holding fallen pose on cracked crimson-ash pedestal).
## Uses instance-scoped texture caching so zero resources leak on exit.

const VICTORY_STEP_SEC: float = 0.18
const DEFEAT_STEP_SEC: float = 0.15

const CHARACTER_POSE_SPECS := {
	"aron": {
		"victory": {
			"frames": [
				"res://assets/characters/aron/victory/victory_01.png",
				"res://assets/characters/aron/victory/victory_02.png",
				"res://assets/characters/aron/victory/victory_03.png",
				"res://assets/characters/aron/victory/victory_04.png"
			],
			"center_x": 280.0, "foot_y": 408.0, "ref_h": 368.0, "max_w": 220.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/aron/death/death_01.png",
				"res://assets/characters/aron/death/death_02.png",
				"res://assets/characters/aron/death/death_03.png",
				"res://assets/characters/aron/death/death_04.png"
			],
			"center_x": 280.5, "foot_y": 408.0, "ref_h": 325.0, "max_w": 485.0
		}
	},
	"butler": {
		"victory": {
			"frames": [
				"res://assets/characters/butler/victory/victory_01.png",
				"res://assets/characters/butler/victory/victory_02.png",
				"res://assets/characters/butler/victory/victory_03.png",
				"res://assets/characters/butler/victory/victory_04.png"
			],
			"center_x": 198.0, "foot_y": 408.0, "ref_h": 340.0, "max_w": 365.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/butler/death/death_01.png",
				"res://assets/characters/butler/death/death_02.png",
				"res://assets/characters/butler/death/death_03.png",
				"res://assets/characters/butler/death/death_04.png"
			],
			"center_x": 258.5, "foot_y": 408.0, "ref_h": 328.0, "max_w": 515.0
		}
	},
	"kemet": {
		"victory": {
			"frames": [
				"res://assets/characters/kemet/victory/victory_01.png",
				"res://assets/characters/kemet/victory/victory_02.png",
				"res://assets/characters/kemet/victory/victory_03.png",
				"res://assets/characters/kemet/victory/victory_04.png"
			],
			"center_x": 240.0, "foot_y": 319.0, "ref_h": 285.0, "max_w": 345.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/kemet/death/death_01.png",
				"res://assets/characters/kemet/death/death_02.png",
				"res://assets/characters/kemet/death/death_03.png",
				"res://assets/characters/kemet/death/death_04.png"
			],
			"center_x": 240.5, "foot_y": 319.0, "ref_h": 272.0, "max_w": 410.0
		}
	},
	"mike": {
		"victory": {
			"frames": [
				"res://assets/characters/mike/victory/victory_01.png",
				"res://assets/characters/mike/victory/victory_02.png",
				"res://assets/characters/mike/victory/victory_03.png",
				"res://assets/characters/mike/victory/victory_04.png"
			],
			"center_x": 220.0, "foot_y": 407.0, "ref_h": 340.0, "max_w": 240.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/mike/death/death_01.png",
				"res://assets/characters/mike/death/death_02.png",
				"res://assets/characters/mike/death/death_03.png",
				"res://assets/characters/mike/death/death_04.png"
			],
			"center_x": 233.0, "foot_y": 407.0, "ref_h": 328.0, "max_w": 470.0
		}
	},
	"muslan": {
		"victory": {
			"frames": [
				"res://assets/characters/muslan/victory/victory_01.png",
				"res://assets/characters/muslan/victory/victory_02.png",
				"res://assets/characters/muslan/victory/victory_03.png",
				"res://assets/characters/muslan/victory/victory_04.png"
			],
			"center_x": 240.5, "foot_y": 408.0, "ref_h": 340.0, "max_w": 230.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/muslan/death/death_01.png",
				"res://assets/characters/muslan/death/death_02.png",
				"res://assets/characters/muslan/death/death_03.png",
				"res://assets/characters/muslan/death/death_04.png"
			],
			"center_x": 272.5, "foot_y": 408.0, "ref_h": 328.0, "max_w": 545.0
		}
	},
	"om_hami": {
		"victory": {
			"frames": [
				"res://assets/characters/om_hami/victory/victory_01.png",
				"res://assets/characters/om_hami/victory/victory_02.png",
				"res://assets/characters/om_hami/victory/victory_03.png",
				"res://assets/characters/om_hami/victory/victory_04.png"
			],
			"center_x": 287.0, "foot_y": 408.0, "ref_h": 346.0, "max_w": 225.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/om_hami/death/death_01.png",
				"res://assets/characters/om_hami/death/death_02.png",
				"res://assets/characters/om_hami/death/death_03.png",
				"res://assets/characters/om_hami/death/death_04.png"
			],
			"center_x": 287.5, "foot_y": 408.0, "ref_h": 330.0, "max_w": 555.0
		}
	},
	"rin": {
		"victory": {
			"frames": [
				"res://assets/characters/rin/victory/victory_01.png",
				"res://assets/characters/rin/victory/victory_02.png",
				"res://assets/characters/rin/victory/victory_03.png",
				"res://assets/characters/rin/victory/victory_04.png"
			],
			"center_x": 240.5, "foot_y": 385.0, "ref_h": 295.0, "max_w": 305.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/rin/death/death_01.png",
				"res://assets/characters/rin/death/death_02.png",
				"res://assets/characters/rin/death/death_03.png",
				"res://assets/characters/rin/death/death_04.png"
			],
			"center_x": 240.0, "foot_y": 408.0, "ref_h": 295.0, "max_w": 415.0
		}
	},
	"sunkibo": {
		"victory": {
			"frames": [
				"res://assets/characters/sunkibo/victory/victory_01.png",
				"res://assets/characters/sunkibo/victory/victory_02.png",
				"res://assets/characters/sunkibo/victory/victory_03.png",
				"res://assets/characters/sunkibo/victory/victory_04.png"
			],
			"center_x": 280.0, "foot_y": 408.0, "ref_h": 318.0, "max_w": 300.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/sunkibo/death/death_01.png",
				"res://assets/characters/sunkibo/death/death_02.png",
				"res://assets/characters/sunkibo/death/death_03.png",
				"res://assets/characters/sunkibo/death/death_04.png"
			],
			"center_x": 280.0, "foot_y": 408.0, "ref_h": 308.0, "max_w": 455.0
		}
	},
	"the_first_fallen": {
		"victory": {
			"frames": [
				"res://assets/characters/the_first_fallen/phase1/victory/victory_01.png",
				"res://assets/characters/the_first_fallen/phase1/victory/victory_02.png",
				"res://assets/characters/the_first_fallen/phase1/victory/victory_03.png",
				"res://assets/characters/the_first_fallen/phase1/victory/victory_04.png"
			],
			"center_x": 250.5, "foot_y": 490.0, "ref_h": 415.0, "max_w": 420.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/the_first_fallen/phase2/death/death_01.png",
				"res://assets/characters/the_first_fallen/phase2/death/death_02.png",
				"res://assets/characters/the_first_fallen/phase2/death/death_03.png",
				"res://assets/characters/the_first_fallen/phase2/death/death_04.png"
			],
			"center_x": 320.0, "foot_y": 490.0, "ref_h": 398.0, "max_w": 636.0
		}
	},
	"the_first_fallen_p2": {
		"victory": {
			"frames": [
				"res://assets/characters/the_first_fallen/phase2/victory/victory_01.png",
				"res://assets/characters/the_first_fallen/phase2/victory/victory_02.png",
				"res://assets/characters/the_first_fallen/phase2/victory/victory_03.png",
				"res://assets/characters/the_first_fallen/phase2/victory/victory_04.png"
			],
			"center_x": 300.5, "foot_y": 490.0, "ref_h": 412.0, "max_w": 570.0
		},
		"defeat": {
			"frames": [
				"res://assets/characters/the_first_fallen/phase2/death/death_01.png",
				"res://assets/characters/the_first_fallen/phase2/death/death_02.png",
				"res://assets/characters/the_first_fallen/phase2/death/death_03.png",
				"res://assets/characters/the_first_fallen/phase2/death/death_04.png"
			],
			"center_x": 320.0, "foot_y": 490.0, "ref_h": 398.0, "max_w": 636.0
		}
	}
}

var _frame_cache: Dictionary = {}
var _frames: Array[Texture2D] = []
var _active_spec: Dictionary = {}

var character_id: String = "aron"
var pose_mode: String = "victory" # "victory" or "defeat"
var accent_color: Color = Color(0.95, 0.76, 0.26)
var _frame_idx: int = 0
var _anim_timer: float = 0.0
var _pulse_time: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)

func setup_showcase(char_id: String, mode: String, accent: Color) -> void:
	var norm_id := char_id.strip_edges().to_lower()
	if not CHARACTER_POSE_SPECS.has(norm_id):
		norm_id = "aron"
	var norm_mode := "defeat" if mode == "defeat" else "victory"
	character_id = norm_id
	pose_mode = norm_mode
	accent_color = accent

	var char_entry: Dictionary = CHARACTER_POSE_SPECS.get(character_id, {})
	_active_spec = char_entry.get(pose_mode, {})
	var cache_key := "%s:%s" % [character_id, pose_mode]
	if not _frame_cache.has(cache_key):
		var loaded: Array[Texture2D] = []
		for p in _active_spec.get("frames", []):
			var path_str := String(p)
			if ResourceLoader.exists(path_str):
				var tex := load(path_str) as Texture2D
				if tex:
					loaded.append(tex)
		_frame_cache[cache_key] = loaded

	_frames.clear()
	for tex in _frame_cache.get(cache_key, []):
		if tex is Texture2D:
			_frames.append(tex)

	_frame_idx = 0
	_anim_timer = 0.0
	_pulse_time = 0.0
	queue_redraw()

func get_frame_count() -> int:
	return _frames.size()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse_time += delta
	var step_sec := DEFEAT_STEP_SEC if pose_mode == "defeat" else VICTORY_STEP_SEC
	if _frames.size() > 1 and _frame_idx < _frames.size() - 1:
		_anim_timer += delta
		while _anim_timer >= step_sec and _frame_idx < _frames.size() - 1:
			_anim_timer -= step_sec
			_frame_idx += 1
	queue_redraw()

func _draw() -> void:
	if size.x <= 8.0 or size.y <= 8.0:
		return

	var cx: float = size.x * 0.5
	var foot_dest_y: float = size.y * (0.84 if pose_mode == "defeat" else 0.90)

	_draw_stage_aura(Vector2(cx, foot_dest_y))
	_draw_pedestal(Vector2(cx, foot_dest_y))

	if _frames.is_empty():
		return

	var idx := clampi(_frame_idx, 0, _frames.size() - 1)
	var tex: Texture2D = _frames[idx]
	if not tex:
		return

	var ref_h: float = float(_active_spec.get("ref_h", 340.0))
	var max_w: float = float(_active_spec.get("max_w", 320.0))
	var target_h: float = size.y * (0.76 if pose_mode == "defeat" else 0.80)
	var target_w: float = size.x * 0.88
	var s: float = minf(target_h / maxf(ref_h, 1.0), target_w / maxf(max_w, 1.0))

	var anchor_x: float = float(_active_spec.get("center_x", float(tex.get_width()) * 0.5))
	var anchor_foot_y: float = float(_active_spec.get("foot_y", float(tex.get_height())))

	var sprite_mod := Color.WHITE
	if pose_mode == "defeat":
		# Slight crimson-ash desaturation tint for fallen mood while preserving pixel clarity
		sprite_mod = Color(0.93, 0.82, 0.85, 1.0)

	draw_set_transform(Vector2(cx, foot_dest_y), 0.0, Vector2(s, s))
	# Ground contact shadow
	draw_texture(tex, Vector2(-anchor_x + 3.0, -anchor_foot_y + 3.0), Color(0.0, 0.0, 0.0, 0.42))
	draw_texture(tex, Vector2(-anchor_x, -anchor_foot_y), sprite_mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_soft_stage_glow(center: Vector2, max_r: float, col: Color) -> void:
	const RINGS := 7
	var step_a: float = col.a / float(RINGS)
	for i in range(RINGS):
		var frac := 1.0 - (float(i) / float(RINGS)) * 0.78
		draw_circle(center, max_r * frac, Color(col.r, col.g, col.b, step_a))

func _draw_stage_aura(foot_pos: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(_pulse_time * 2.6)
	if pose_mode == "victory":
		var center := Vector2(foot_pos.x, size.y * 0.46)
		var r_outer := minf(size.x, size.y) * (0.44 + 0.03 * pulse)
		_draw_soft_stage_glow(center, r_outer, Color(0.98, 0.76, 0.24, 0.20 + 0.05 * pulse))
		draw_arc(center, r_outer * 0.76, -PI * 0.82, -PI * 0.18, 32, Color(0.96, 0.78, 0.32, 0.34), 1.6, true)
		draw_arc(center, r_outer * 0.86, -PI * 0.72, -PI * 0.28, 24, Color(0.95, 0.42, 0.22, 0.22), 1.2, true)
	else:
		var center := Vector2(foot_pos.x, size.y * 0.56)
		var r_outer := minf(size.x, size.y) * (0.42 + 0.02 * pulse)
		_draw_soft_stage_glow(center, r_outer, Color(0.68, 0.07, 0.13, 0.24 + 0.04 * pulse))
		var slash_col := Color(0.84, 0.15, 0.22, 0.28)
		draw_line(center + Vector2(-95, -48), center + Vector2(88, 30), slash_col, 1.5, true)
		draw_line(center + Vector2(76, -42), center + Vector2(-82, 34), Color(0.62, 0.10, 0.16, 0.22), 1.2, true)

func _draw_pedestal(foot_pos: Vector2) -> void:
	var rx: float = minf(size.x * (0.40 if pose_mode == "defeat" else 0.31), 165.0 if pose_mode == "defeat" else 115.0)
	var ry: float = maxf(rx * 0.15, 8.0)
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	const SEGMENTS := 28
	for i in range(SEGMENTS):
		var ang := TAU * float(i) / float(SEGMENTS)
		var ca := cos(ang)
		var sa := sin(ang)
		outer_pts.append(foot_pos + Vector2(ca * rx, sa * ry))
		inner_pts.append(foot_pos + Vector2(ca * rx * 0.68, sa * ry * 0.68))
	outer_pts.append(outer_pts[0])

	var base_fill := Color(0.04, 0.03, 0.05, 0.82)
	var rim_col := Color(0.95, 0.76, 0.28, 0.72) if pose_mode == "victory" else Color(0.82, 0.16, 0.22, 0.68)
	var glow_fill := Color(accent_color.r, accent_color.g, accent_color.b, 0.18)

	draw_colored_polygon(PackedVector2Array(outer_pts.slice(0, SEGMENTS)), base_fill)
	draw_colored_polygon(inner_pts, glow_fill)
	draw_polyline(outer_pts, rim_col, 1.8, true)

	if pose_mode == "defeat":
		# Cracked obsidian fracture lines across the defeat altar
		var crack_col := Color(0.92, 0.22, 0.26, 0.42)
		draw_line(foot_pos + Vector2(-rx * 0.55, -2.0), foot_pos + Vector2(-8.0, 4.0), crack_col, 1.3, true)
		draw_line(foot_pos + Vector2(-8.0, 4.0), foot_pos + Vector2(rx * 0.48, -3.0), crack_col, 1.3, true)
