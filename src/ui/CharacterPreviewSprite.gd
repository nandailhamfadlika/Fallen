extends Control

## Shared Neo-Geo pixel-art animated idle preview for Character Selection UI
## (Used across VS Player, VS COM, and Training Mode showcase cards).
## Normalizes canvas offsets, cropped frames (e.g. Kemet), visual scale, and foot baseline.

const FRAME_STEP_SEC: float = 0.15

const CHARACTER_PREVIEW_SPECS := {
	"aron": {
		"frames": [
			"res://assets/characters/aron/idle/idle_01.png",
			"res://assets/characters/aron/idle/idle_02.png",
			"res://assets/characters/aron/idle/idle_03.png",
			"res://assets/characters/aron/idle/idle_04.png"
		],
		"center_x": 280.0,
		"foot_y": 406.0,
		"ref_height": 340.0
	},
	"om_hami": {
		"frames": [
			"res://assets/characters/om_hami/idle/idle_01.png",
			"res://assets/characters/om_hami/idle/idle_02.png",
			"res://assets/characters/om_hami/idle/idle_03.png",
			"res://assets/characters/om_hami/idle/idle_04.png"
		],
		"center_x": 288.0,
		"foot_y": 406.0,
		"ref_height": 340.0
	},
	"kemet": {
		"frames": [
			"res://assets/characters/kemet/idle/idle_01.png",
			"res://assets/characters/kemet/idle/idle_02.png",
			"res://assets/characters/kemet/idle/idle_03.png",
			"res://assets/characters/kemet/idle/idle_04.png"
		],
		"cropped_bottom_center": true,
		"ref_height": 325.0
	},
	"butler": {
		"frames": [
			"res://assets/characters/butler/idle/idle_01.png",
			"res://assets/characters/butler/idle/idle_02.png",
			"res://assets/characters/butler/idle/idle_03.png",
			"res://assets/characters/butler/idle/idle_04.png"
		],
		"center_x": 196.0,
		"foot_y": 406.0,
		"ref_height": 340.0
	},
	"mike": {
		"frames": [
			"res://assets/characters/mike/idle/idle_01.png",
			"res://assets/characters/mike/idle/idle_02.png",
			"res://assets/characters/mike/idle/idle_03.png",
			"res://assets/characters/mike/idle/idle_04.png"
		],
		"center_x": 219.0,
		"foot_y": 406.0,
		"ref_height": 356.0
	},
	"muslan": {
		"frames": [
			"res://assets/characters/muslan/idle/idle_01.png",
			"res://assets/characters/muslan/idle/idle_02.png",
			"res://assets/characters/muslan/idle/idle_03.png",
			"res://assets/characters/muslan/idle/idle_04.png"
		],
		"center_x": 239.0,
		"foot_y": 406.0,
		"ref_height": 340.0
	},
	"rin": {
		"frames": [
			"res://assets/characters/rin/idle/idle_01.png",
			"res://assets/characters/rin/idle/idle_02.png",
			"res://assets/characters/rin/idle/idle_03.png",
			"res://assets/characters/rin/idle/idle_04.png",
			"res://assets/characters/rin/idle/idle_05.png"
		],
		"center_x": 240.0,
		"foot_y": 400.0,
		"ref_height": 340.0
	},
	"sunkibo": {
		"frames": [
			"res://assets/characters/sunkibo/idle/idle_01.png",
			"res://assets/characters/sunkibo/idle/idle_02.png",
			"res://assets/characters/sunkibo/idle/idle_03.png",
			"res://assets/characters/sunkibo/idle/idle_04.png",
			"res://assets/characters/sunkibo/idle/idle_05.png"
		],
		"center_x": 283.0,
		"foot_y": 406.0,
		"ref_height": 340.0
	}
}

var _frame_cache: Dictionary = {}

var character_id: String = ""
var accent_color: Color = Color(0.2, 0.85, 1.0)
var flip_h: bool = false
var sprite_tint: Color = Color.WHITE
var show_pedestal: bool = true

var _frames: Array[Texture2D] = []
var _frame_idx: int = 0
var _anim_timer: float = 0.0

func warm_cache() -> void:
	for cid: String in CHARACTER_PREVIEW_SPECS.keys():
		if _frame_cache.has(cid):
			continue
		var loaded: Array[Texture2D] = []
		var paths: Array = CHARACTER_PREVIEW_SPECS[cid].get("frames", [])
		for p in paths:
			var path_str := String(p)
			if ResourceLoader.exists(path_str):
				var tex := load(path_str) as Texture2D
				if tex:
					loaded.append(tex)
		_frame_cache[cid] = loaded

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	warm_cache()
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)

func set_character(char_id: String, color: Color = Color(0.2, 0.85, 1.0), face_left: bool = false) -> void:
	warm_cache()
	var changed := (character_id != char_id)
	character_id = char_id
	accent_color = color
	flip_h = face_left
	_frames.clear()
	if _frame_cache.has(char_id):
		for tex in _frame_cache[char_id]:
			if tex is Texture2D:
				_frames.append(tex)
	if changed:
		_frame_idx = 0
		_anim_timer = 0.0
	elif _frame_idx >= _frames.size():
		_frame_idx = 0
	queue_redraw()

func set_sprite_tint(tint: Color) -> void:
	if sprite_tint != tint:
		sprite_tint = tint
		queue_redraw()

func get_frame_count() -> int:
	return _frames.size()

func get_current_frame_index() -> int:
	return _frame_idx

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _frames.size() <= 1:
		return
	_anim_timer += delta
	if _anim_timer >= FRAME_STEP_SEC:
		var steps := int(_anim_timer / FRAME_STEP_SEC)
		_anim_timer -= float(steps) * FRAME_STEP_SEC
		_frame_idx = (_frame_idx + steps) % _frames.size()
		queue_redraw()

func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return

	var dest_cx: float = size.x * 0.5
	var dest_foot_y: float = size.y * 0.91

	if show_pedestal:
		_draw_pedestal(Vector2(dest_cx, dest_foot_y))

	if _frames.is_empty():
		return

	var idx := clampi(_frame_idx, 0, _frames.size() - 1)
	var tex: Texture2D = _frames[idx]
	if not tex:
		return

	var spec: Dictionary = CHARACTER_PREVIEW_SPECS.get(character_id, {})
	var ref_h: float = float(spec.get("ref_height", 340.0))
	var target_h: float = size.y * 0.82
	var s: float = target_h / maxf(ref_h, 1.0)

	var anchor_x: float = float(tex.get_width()) * 0.5
	var foot_y: float = float(tex.get_height())
	if not bool(spec.get("cropped_bottom_center", false)):
		anchor_x = float(spec.get("center_x", anchor_x))
		foot_y = float(spec.get("foot_y", foot_y))

	var sx: float = -s if flip_h else s
	draw_set_transform(Vector2(dest_cx, dest_foot_y), 0.0, Vector2(sx, s))
	draw_texture(tex, Vector2(-anchor_x, -foot_y), sprite_tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_pedestal(foot_pos: Vector2) -> void:
	var rx: float = minf(size.x * 0.30, 56.0)
	var ry: float = maxf(rx * 0.19, 5.0)
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	const SEGMENTS := 24
	for i in range(SEGMENTS):
		var ang := TAU * float(i) / float(SEGMENTS)
		var ca := cos(ang)
		var sa := sin(ang)
		outer_pts.append(foot_pos + Vector2(ca * rx, sa * ry))
		inner_pts.append(foot_pos + Vector2(ca * rx * 0.65, sa * ry * 0.65))
	outer_pts.append(outer_pts[0])
	draw_colored_polygon(PackedVector2Array(outer_pts.slice(0, SEGMENTS)), Color(0.02, 0.01, 0.03, 0.62))
	draw_colored_polygon( inner_pts, Color(accent_color.r, accent_color.g, accent_color.b, 0.18 * sprite_tint.a))
	draw_polyline(outer_pts, Color(accent_color.r, accent_color.g, accent_color.b, 0.62 * sprite_tint.a), 1.6, true)
