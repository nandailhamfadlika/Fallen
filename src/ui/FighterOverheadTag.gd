class_name FighterOverheadTag
extends Node2D

## Brawlhalla-style Overhead Player Tag & Pointer
## Tracks a fighter in world space without inheriting sprite flip, keeping P1/P2/CPU
## clearly readable even when multiple fighters pass through or stack on the same spot.

var _fighter: FighterBase = null
var _tag_text: String = "P1"
var _accent_color: Color = Color(0.2, 0.85, 1.0)
var _label: Label = null
var _is_attacking: bool = false


func setup(fighter_ref: FighterBase, label_text: String, player_color: Color) -> void:
	_fighter = fighter_ref
	_tag_text = label_text
	_accent_color = player_color
	z_index = 14

	_label = Label.new()
	_label.text = _tag_text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", _accent_color.lightened(0.25))
	_label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.95))
	_label.add_theme_constant_override("outline_size", 4)
	_label.size = Vector2(56.0, 16.0)
	_label.position = Vector2(-28.0, -25.0)
	add_child(_label)

	_sync_position()
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_instance_valid(_fighter):
		queue_free()
		return

	var should_show: bool = _fighter.visible and _fighter.current_state != FighterBase.State.DEAD
	if visible != should_show:
		visible = should_show
	if not should_show:
		return

	_sync_position()
	var now_attacking: bool = _fighter.current_state == FighterBase.State.ATTACK
	if now_attacking != _is_attacking:
		_is_attacking = now_attacking
		queue_redraw()


func _sync_position() -> void:
	var head_offset_y: float = -98.0
	var col := _fighter.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col and col.shape is CapsuleShape2D:
		var cap := col.shape as CapsuleShape2D
		head_offset_y = col.position.y - cap.height * 0.5 - 14.0
	global_position = _fighter.global_position + Vector2(0.0, head_offset_y)


func _draw() -> void:
	# Subtle dark pill behind text + crisp downward triangle pointer (▾)
	var pill_rect := Rect2(Vector2(-20.0, -24.0), Vector2(40.0, 15.0))
	var bg_col := Color(0.05, 0.07, 0.12, 0.82 if _is_attacking else 0.68)
	var border_col := _accent_color.lightened(0.30) if _is_attacking else Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.88)

	draw_rect(pill_rect, bg_col, true)
	draw_rect(pill_rect, border_col, false, 1.5 if _is_attacking else 1.1)

	var tri := PackedVector2Array([
		Vector2(-5.0, -7.0),
		Vector2(5.0, -7.0),
		Vector2(0.0, -1.0)
	])
	draw_colored_polygon(tri, border_col)
