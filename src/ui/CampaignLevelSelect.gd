class_name CampaignLevelSelect
extends Control

## CampaignLevelSelect - 8-Round Deterministic Story Mode Level Selection
## Dark-fantasy Neo-Geo theme matching CampaignCharacterSelect & MatchResultView.
## Supports Keyboard (WASD/IJKL/Arrows/Enter/F/Esc), Gamepad (D-Pad/LS/A/B), and Mouse.

const ProgressionData = preload("res://src/core/CampaignProgressionData.gd")
const StarShopOverlayScene: PackedScene = preload("res://src/ui/StarShopOverlay.tscn")
const METAL_FONT: FontFile = preload("res://assets/fonts/MetalMania-Regular.ttf")
const BG_TEX: Texture2D = preload("res://assets/ui/char_select_bg.png")

const DIFF_ORDER: Array[String] = ["easy", "medium", "hard"]
const STICK_ENGAGE: float = 0.58
const STICK_RELEASE: float = 0.32
const STICK_COOLDOWN_MS: int = 135

var hero_id: String = "aron"
var difficulty: String = "medium"
var rounds_data: Array[Dictionary] = []
var selected_round_idx: int = 1 # 1..8
var _transitioning: bool = false

var _stick_latched: Vector2i = Vector2i.ZERO
var _last_stick_ms: int = -999

# UI references
var _hero_portrait: TextureRect
var _hero_name_lbl: Label
var _hero_stars_lbl: Label
var _total_stars_lbl: Label
var _coins_lbl: Label
var _next_unlock_lbl: Label
var _btn_diff_prev: Button
var _diff_val_lbl: Label
var _btn_diff_next: Button
var _btn_shop_top: Button

var _grid: GridContainer
var _round_buttons: Array[Button] = []

var _selected_round_title_lbl: Label
var _star_rule_lbl: Label
var _btn_back: Button
var _btn_play: Button
var _btn_prologue: Button
var _btn_epilogue: Button
var _btn_shop_bottom: Button

var _toast_lbl: Label
var _toast_tween: Tween = null
var _fade_overlay: ColorRect
var _star_shop: CanvasLayer = null


func _ready() -> void:
	GameManager.game_mode = "campaign"
	var sm := get_node_or_null("/root/SaveManager")
	if sm:
		hero_id = GameManager.p1_character if not GameManager.p1_character.is_empty() else sm.get_last_campaign_hero()
		if not (hero_id in sm.PLAYABLE_HERO_IDS):
			hero_id = sm.get_last_campaign_hero()
		difficulty = GameManager.campaign_difficulty if (GameManager.campaign_difficulty in DIFF_ORDER) else sm.get_last_campaign_difficulty()
	else:
		hero_id = GameManager.p1_character if not GameManager.p1_character.is_empty() else "aron"
		difficulty = "medium"

	GameManager.p1_character = hero_id
	GameManager.campaign_difficulty = difficulty
	rounds_data = ProgressionData.get_hero_rounds(hero_id)

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_bgm("main_menu", 0.4)

	_build_ui()
	_refresh_all()

	# Default focus on the highest unlocked round (or round 1)
	var unlocked_max := _get_unlocked_round()
	selected_round_idx = clampi(unlocked_max, 1, ProgressionData.ROUNDS_PER_HERO)
	_select_round(selected_round_idx)

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and not lm.locale_changed.is_connected(_on_locale_changed):
		lm.locale_changed.connect(_on_locale_changed)

	if am:
		am.suppress_select_for(120)
	if selected_round_idx - 1 < _round_buttons.size():
		_round_buttons[selected_round_idx - 1].grab_focus()

	if _fade_overlay:
		_fade_overlay.color = Color(0, 0, 0, 1)
		var tw := create_tween()
		tw.tween_property(_fade_overlay, "color:a", 0.0, 0.25)


func _exit_tree() -> void:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and lm.locale_changed.is_connected(_on_locale_changed):
		lm.locale_changed.disconnect(_on_locale_changed)


func _on_locale_changed(_locale: String) -> void:
	_refresh_all()
	_select_round(selected_round_idx)


func _is_id() -> bool:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("get_locale"):
		return String(lm.call("get_locale")) == "id"
	return TranslationServer.get_locale().to_lower().begins_with("id")


func _get_unlocked_round() -> int:
	var sm := get_node_or_null("/root/SaveManager")
	return int(sm.get_hero_unlocked_round(hero_id)) if sm else 1


func _get_stage_name(stage_id: String) -> String:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("get_stage_name"):
		var n := str(lm.call("get_stage_name", stage_id))
		if not n.is_empty():
			return n
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("get_stage_display_name"):
		return str(sm.call("get_stage_display_name", stage_id))
	return stage_id.replace("_", " ").capitalize()


func _make_style(bg: Color, border: Color, border_w: int = 2, radius: int = 8, shadow_alpha: float = 0.4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	if shadow_alpha > 0.0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, shadow_alpha)
		sb.shadow_size = 7
	return sb


func _style_button(btn: Button, bg: Color, border: Color, hover_bg: Color, hover_border: Color, radius: int = 8) -> void:
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 2, radius, 0.3))
	btn.add_theme_stylebox_override("hover", _make_style(hover_bg, hover_border, 2, radius, 0.45))
	btn.add_theme_stylebox_override("focus", _make_style(hover_bg, Color(1.0, 0.90, 0.42, 1.0), 3, radius, 0.55))
	btn.add_theme_stylebox_override("pressed", _make_style(hover_bg.darkened(0.18), hover_border, 2, radius, 0.2))
	btn.add_theme_stylebox_override("disabled", _make_style(Color(0.08, 0.08, 0.11, 0.72), Color(0.28, 0.28, 0.34, 0.6), 1, radius, 0.0))


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = BG_TEX
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.025, 0.055, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 28)
	root_margin.add_theme_constant_override("margin_right", 28)
	root_margin.add_theme_constant_override("margin_top", 18)
	root_margin.add_theme_constant_override("margin_bottom", 16)
	add_child(root_margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	root_margin.add_child(root_vb)

	# === TOP BAR ===
	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.06, 0.10, 0.94), Color(0.86, 0.70, 0.28, 0.85), 2, 10, 0.5))
	root_vb.add_child(top_bar)

	var tb_m := MarginContainer.new()
	tb_m.add_theme_constant_override("margin_left", 16)
	tb_m.add_theme_constant_override("margin_right", 16)
	tb_m.add_theme_constant_override("margin_top", 10)
	tb_m.add_theme_constant_override("margin_bottom", 10)
	top_bar.add_child(tb_m)

	var tb_hb := HBoxContainer.new()
	tb_hb.add_theme_constant_override("separation", 14)
	tb_m.add_child(tb_hb)

	# Hero portrait + name + stars
	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(66.0, 66.0)
	port_frame.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.10, 0.16, 1.0), Color(0.95, 0.78, 0.28, 0.95), 2, 8, 0.0))
	tb_hb.add_child(port_frame)
	_hero_portrait = TextureRect.new()
	_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	port_frame.add_child(_hero_portrait)

	var hero_vb := VBoxContainer.new()
	hero_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_vb.add_theme_constant_override("separation", 2)
	hero_vb.custom_minimum_size = Vector2(210.0, 0.0)
	tb_hb.add_child(hero_vb)

	_hero_name_lbl = Label.new()
	_hero_name_lbl.add_theme_font_override("font", METAL_FONT)
	_hero_name_lbl.add_theme_font_size_override("font_size", 26)
	_hero_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	hero_vb.add_child(_hero_name_lbl)

	_hero_stars_lbl = Label.new()
	_hero_stars_lbl.add_theme_font_size_override("font_size", 13)
	_hero_stars_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.28))
	hero_vb.add_child(_hero_stars_lbl)

	# Economy & Next Unlock
	var econ_vb := VBoxContainer.new()
	econ_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	econ_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	econ_vb.add_theme_constant_override("separation", 4)
	tb_hb.add_child(econ_vb)

	var econ_hb := HBoxContainer.new()
	econ_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	econ_hb.add_theme_constant_override("separation", 18)
	econ_vb.add_child(econ_hb)

	_total_stars_lbl = Label.new()
	_total_stars_lbl.add_theme_font_override("font", METAL_FONT)
	_total_stars_lbl.add_theme_font_size_override("font_size", 20)
	_total_stars_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	econ_hb.add_child(_total_stars_lbl)

	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_override("font", METAL_FONT)
	_coins_lbl.add_theme_font_size_override("font_size", 20)
	_coins_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
	econ_hb.add_child(_coins_lbl)

	_next_unlock_lbl = Label.new()
	_next_unlock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next_unlock_lbl.add_theme_font_size_override("font_size", 12)
	_next_unlock_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92))
	econ_vb.add_child(_next_unlock_lbl)

	# Difficulty Switcher
	var diff_vb := VBoxContainer.new()
	diff_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_vb.add_theme_constant_override("separation", 2)
	tb_hb.add_child(diff_vb)

	var diff_hdr := Label.new()
	diff_hdr.name = "DiffHdr"
	diff_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_hdr.text = tr("LS_DIFFICULTY")
	diff_hdr.add_theme_font_size_override("font_size", 10)
	diff_hdr.add_theme_color_override("font_color", Color(0.75, 0.80, 0.90))
	diff_vb.add_child(diff_hdr)

	var diff_hb := HBoxContainer.new()
	diff_hb.add_theme_constant_override("separation", 6)
	diff_vb.add_child(diff_hb)

	var am := get_node_or_null("/root/AudioManager")
	_btn_diff_prev = Button.new()
	_btn_diff_prev.text = "◀"
	_btn_diff_prev.custom_minimum_size = Vector2(32.0, 32.0)
	_btn_diff_prev.focus_mode = Control.FOCUS_NONE
	_style_button(_btn_diff_prev, Color(0.09, 0.11, 0.18, 0.95), Color(0.55, 0.58, 0.72, 0.8), Color(0.16, 0.20, 0.30, 1.0), Color(1.0, 0.86, 0.38, 1.0), 6)
	_btn_diff_prev.pressed.connect(func(): _cycle_difficulty(-1))
	if am: am.wire_button_sfx(_btn_diff_prev, "", true)
	diff_hb.add_child(_btn_diff_prev)

	_diff_val_lbl = Label.new()
	_diff_val_lbl.custom_minimum_size = Vector2(88.0, 0.0)
	_diff_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_diff_val_lbl.add_theme_font_override("font", METAL_FONT)
	_diff_val_lbl.add_theme_font_size_override("font_size", 18)
	diff_hb.add_child(_diff_val_lbl)

	_btn_diff_next = Button.new()
	_btn_diff_next.text = "▶"
	_btn_diff_next.custom_minimum_size = Vector2(32.0, 32.0)
	_btn_diff_next.focus_mode = Control.FOCUS_NONE
	_style_button(_btn_diff_next, Color(0.09, 0.11, 0.18, 0.95), Color(0.55, 0.58, 0.72, 0.8), Color(0.16, 0.20, 0.30, 1.0), Color(1.0, 0.86, 0.38, 1.0), 6)
	_btn_diff_next.pressed.connect(func(): _cycle_difficulty(1))
	if am: am.wire_button_sfx(_btn_diff_next, "", true)
	diff_hb.add_child(_btn_diff_next)

	_btn_shop_top = Button.new()
	_btn_shop_top.custom_minimum_size = Vector2(146.0, 44.0)
	_btn_shop_top.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_btn_shop_top.add_theme_font_override("font", METAL_FONT)
	_btn_shop_top.add_theme_font_size_override("font_size", 16)
	_style_button(_btn_shop_top, Color(0.20, 0.14, 0.04, 0.96), Color(1.0, 0.82, 0.26, 0.95), Color(0.32, 0.22, 0.06, 0.98), Color(1.0, 0.92, 0.52, 1.0), 8)
	_btn_shop_top.pressed.connect(_open_star_shop)
	if am: am.wire_button_sfx(_btn_shop_top, "", true)
	tb_hb.add_child(_btn_shop_top)

	# === 4x2 ROUND GRID ===
	var grid_center := CenterContainer.new()
	grid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(grid_center)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	grid_center.add_child(_grid)

	_round_buttons.clear()
	for r_dict in rounds_data:
		var r_idx := int(r_dict.get("round_index", 1))
		var card := _create_round_card(r_dict)
		card.pressed.connect(func(): _on_round_card_pressed(r_idx))
		card.focus_entered.connect(func(): _on_round_card_focused(r_idx))
		card.mouse_entered.connect(func():
			if not _transitioning and (not _star_shop or not _star_shop.is_open()):
				card.grab_focus()
		)
		if am:
			am.wire_button_sfx(card, "", true)
		_grid.add_child(card)
		_round_buttons.append(card)

	_wire_grid_focus()

	# === BOTTOM ACTION DOCK ===
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.055, 0.095, 0.95), Color(0.76, 0.62, 0.28, 0.85), 2, 10, 0.45))
	root_vb.add_child(dock)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 18)
	dm.add_theme_constant_override("margin_right", 18)
	dm.add_theme_constant_override("margin_top", 10)
	dm.add_theme_constant_override("margin_bottom", 10)
	dock.add_child(dm)

	var dock_vb := VBoxContainer.new()
	dock_vb.add_theme_constant_override("separation", 8)
	dm.add_child(dock_vb)

	var info_hb := HBoxContainer.new()
	info_hb.add_theme_constant_override("separation", 14)
	dock_vb.add_child(info_hb)

	_selected_round_title_lbl = Label.new()
	_selected_round_title_lbl.add_theme_font_override("font", METAL_FONT)
	_selected_round_title_lbl.add_theme_font_size_override("font_size", 19)
	_selected_round_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
	info_hb.add_child(_selected_round_title_lbl)

	_star_rule_lbl = Label.new()
	_star_rule_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_star_rule_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_star_rule_lbl.add_theme_font_size_override("font_size", 13)
	_star_rule_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.95))
	info_hb.add_child(_star_rule_lbl)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 10)
	dock_vb.add_child(btn_hb)

	_btn_back = Button.new()
	_btn_back.custom_minimum_size = Vector2(150.0, 42.0)
	_btn_back.add_theme_font_override("font", METAL_FONT)
	_btn_back.add_theme_font_size_override("font_size", 16)
	_style_button(_btn_back, Color(0.14, 0.08, 0.11, 0.95), Color(0.72, 0.32, 0.34, 0.9), Color(0.24, 0.12, 0.15, 1.0), Color(1.0, 0.55, 0.48, 1.0))
	_btn_back.pressed.connect(_on_back_pressed)
	if am: am.wire_button_sfx(_btn_back, "", true)
	btn_hb.add_child(_btn_back)

	_btn_prologue = Button.new()
	_btn_prologue.custom_minimum_size = Vector2(146.0, 42.0)
	_btn_prologue.add_theme_font_size_override("font_size", 13)
	_style_button(_btn_prologue, Color(0.08, 0.10, 0.18, 0.95), Color(0.42, 0.62, 0.92, 0.85), Color(0.14, 0.18, 0.30, 1.0), Color(0.65, 0.82, 1.0, 1.0))
	_btn_prologue.pressed.connect(func(): _on_replay_cutscene("prologue"))
	if am: am.wire_button_sfx(_btn_prologue, "", true)
	btn_hb.add_child(_btn_prologue)

	_btn_epilogue = Button.new()
	_btn_epilogue.custom_minimum_size = Vector2(146.0, 42.0)
	_btn_epilogue.add_theme_font_size_override("font_size", 13)
	_style_button(_btn_epilogue, Color(0.12, 0.09, 0.18, 0.95), Color(0.72, 0.50, 0.95, 0.85), Color(0.20, 0.14, 0.30, 1.0), Color(0.88, 0.70, 1.0, 1.0))
	_btn_epilogue.pressed.connect(func(): _on_replay_cutscene("epilogue"))
	if am: am.wire_button_sfx(_btn_epilogue, "", true)
	btn_hb.add_child(_btn_epilogue)

	var dock_spacer := Control.new()
	dock_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hb.add_child(dock_spacer)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 13)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.50, 0.42))
	_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	btn_hb.add_child(_toast_lbl)

	_btn_shop_bottom = Button.new()
	_btn_shop_bottom.custom_minimum_size = Vector2(150.0, 42.0)
	_btn_shop_bottom.add_theme_font_override("font", METAL_FONT)
	_btn_shop_bottom.add_theme_font_size_override("font_size", 16)
	_style_button(_btn_shop_bottom, Color(0.20, 0.14, 0.04, 0.96), Color(1.0, 0.82, 0.26, 0.95), Color(0.32, 0.22, 0.06, 0.98), Color(1.0, 0.92, 0.52, 1.0))
	_btn_shop_bottom.pressed.connect(_open_star_shop)
	if am: am.wire_button_sfx(_btn_shop_bottom, "", true)
	btn_hb.add_child(_btn_shop_bottom)

	_btn_play = Button.new()
	_btn_play.custom_minimum_size = Vector2(220.0, 42.0)
	_btn_play.add_theme_font_override("font", METAL_FONT)
	_btn_play.add_theme_font_size_override("font_size", 20)
	_style_button(_btn_play, Color(0.14, 0.30, 0.12, 0.98), Color(0.45, 0.96, 0.50, 0.98), Color(0.22, 0.44, 0.18, 1.0), Color(0.68, 1.0, 0.72, 1.0))
	_btn_play.pressed.connect(func(): _on_round_card_pressed(selected_round_idx))
	if am: am.wire_button_sfx(_btn_play, "", true)
	btn_hb.add_child(_btn_play)

	# Fade overlay
	_fade_overlay = ColorRect.new()
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color = Color(0, 0, 0, 0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_overlay.z_index = 50
	add_child(_fade_overlay)


func _create_round_card(r_dict: Dictionary) -> Button:
	var r_idx := int(r_dict.get("round_index", 1))
	var is_boss := bool(r_dict.get("is_boss", false))
	var opp_id := str(r_dict.get("opponent_id", "om_hami"))

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(288.0, 212.0)
	btn.set_meta("round_index", r_idx)
	btn.set_meta("is_boss", is_boss)
	btn.set_meta("opponent_id", opp_id)
	btn.set_meta("stage_id", str(r_dict.get("stage_id", "temple_ruin")))

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	btn.add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	m.add_child(vb)

	var badge_lbl := Label.new()
	badge_lbl.name = "RoundBadge"
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_override("font", METAL_FONT)
	badge_lbl.add_theme_font_size_override("font_size", 16)
	badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32) if is_boss else Color(1.0, 0.85, 0.30))
	vb.add_child(badge_lbl)

	var mid_hb := HBoxContainer.new()
	mid_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_hb.add_theme_constant_override("separation", 10)
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(mid_hb)

	var port_panel := PanelContainer.new()
	port_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_panel.custom_minimum_size = Vector2(96.0, 108.0)
	port_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.05, 0.09, 1.0), Color(0.85, 0.25, 0.25, 0.9) if is_boss else Color(0.58, 0.50, 0.34, 0.85), 2, 6, 0.0))
	mid_hb.add_child(port_panel)

	var port_tex := TextureRect.new()
	port_tex.name = "OppPortrait"
	port_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var sm := get_node_or_null("/root/SaveManager")
	var port_path := str(sm.get_hero_meta(opp_id).get("portrait", "")) if sm else ""
	if not port_path.is_empty() and ResourceLoader.exists(port_path):
		port_tex.texture = load(port_path) as Texture2D
	port_panel.add_child(port_tex)

	var info_vb := VBoxContainer.new()
	info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_theme_constant_override("separation", 4)
	mid_hb.add_child(info_vb)

	var opp_lbl := Label.new()
	opp_lbl.name = "OppName"
	opp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opp_lbl.add_theme_font_override("font", METAL_FONT)
	opp_lbl.add_theme_font_size_override("font_size", 18)
	opp_lbl.add_theme_color_override("font_color", Color.WHITE)
	info_vb.add_child(opp_lbl)

	var stage_lbl := Label.new()
	stage_lbl.name = "StageName"
	stage_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_lbl.add_theme_font_size_override("font_size", 12)
	stage_lbl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	info_vb.add_child(stage_lbl)

	var best_lbl := Label.new()
	best_lbl.name = "BestTime"
	best_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	best_lbl.add_theme_font_size_override("font_size", 11)
	best_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 0.62))
	info_vb.add_child(best_lbl)

	var stars_lbl := Label.new()
	stars_lbl.name = "StarsRow"
	stars_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars_lbl.add_theme_font_size_override("font_size", 24)
	vb.add_child(stars_lbl)

	var lock_overlay := ColorRect.new()
	lock_overlay.name = "LockOverlay"
	lock_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	lock_overlay.color = Color(0.02, 0.02, 0.04, 0.68)
	lock_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_overlay.visible = false
	btn.add_child(lock_overlay)

	var lock_lbl := Label.new()
	lock_lbl.name = "LockText"
	lock_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lock_lbl.offset_left = 12.0
	lock_lbl.offset_right = -12.0
	lock_lbl.offset_top = 8.0
	lock_lbl.offset_bottom = -8.0
	lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lock_lbl.add_theme_font_override("font", METAL_FONT)
	lock_lbl.add_theme_font_size_override("font_size", 16)
	lock_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
	lock_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
	lock_lbl.add_theme_constant_override("outline_size", 4)
	lock_overlay.add_child(lock_lbl)

	return btn


func _wire_grid_focus() -> void:
	var n := _round_buttons.size()
	if n < 8:
		return
	for i in range(n):
		var b := _round_buttons[i]
		var left_i := (i + 3) if (i % 4 == 0) else (i - 1)
		var right_i := (i - 3) if (i % 4 == 3) else (i + 1)
		var up_i := (i - 4) if i >= 4 else (i + 4)
		var down_i := (i + 4) if i < 4 else (i - 4)
		b.focus_neighbor_left = _round_buttons[left_i].get_path()
		b.focus_neighbor_right = _round_buttons[right_i].get_path()
		b.focus_neighbor_top = _round_buttons[up_i].get_path()
		b.focus_neighbor_bottom = _round_buttons[down_i].get_path()


func _refresh_all() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if not sm:
		return

	var meta: Dictionary = sm.get_hero_meta(hero_id)
	var p_path := str(meta.get("portrait", ""))
	if not p_path.is_empty() and ResourceLoader.exists(p_path):
		_hero_portrait.texture = load(p_path) as Texture2D

	_hero_name_lbl.text = str(meta.get("name", hero_id.to_upper()))
	_hero_name_lbl.add_theme_color_override("font_color", meta.get("color", Color.WHITE))
	_hero_stars_lbl.text = tr("LS_HERO_STARS") % [sm.get_hero_earned_stars(hero_id), ProgressionData.MAX_STARS_PER_HERO]
	_total_stars_lbl.text = tr("LS_TOTAL_STARS") % sm.get_total_stars()
	_coins_lbl.text = tr("LS_SOUL_COINS") % sm.get_soul_coins()

	var info: Dictionary = sm.get_next_locked_hero_info()
	if bool(info.get("has_locked", false)):
		var next_id := str(info.get("hero_id", ""))
		var next_name := str(sm.get_hero_meta(next_id).get("name", next_id.to_upper()))
		_next_unlock_lbl.text = tr("LS_NEXT_UNLOCK") % [next_name, int(info.get("current_stars", 0)), int(info.get("required_stars", 18))]
	else:
		_next_unlock_lbl.text = tr("LS_ALL_UNLOCKED")

	var diff_hdr := find_child("DiffHdr", true, false) as Label
	if diff_hdr:
		diff_hdr.text = tr("LS_DIFFICULTY")
	_update_difficulty_label()

	_btn_shop_top.text = "★ " + tr("CS_STAR_SHOP")
	_btn_shop_bottom.text = "★ " + tr("CS_STAR_SHOP")
	_btn_back.text = "◀ " + tr("LS_BACK_HEROES")
	_btn_prologue.text = "▶ " + tr("LS_WATCH_PROLOGUE")
	_btn_epilogue.text = "▶ " + tr("LS_WATCH_EPILOGUE")

	var boss_rec: Dictionary = sm.get_round_record(hero_id, ProgressionData.ROUNDS_PER_HERO)
	_btn_epilogue.disabled = not bool(boss_rec.get("cleared", false))

	var unlocked_max := _get_unlocked_round()
	for btn in _round_buttons:
		var r_idx := int(btn.get_meta("round_index", 1))
		var is_boss := bool(btn.get_meta("is_boss", false))
		var opp_id := str(btn.get_meta("opponent_id", ""))
		var stage_id := str(btn.get_meta("stage_id", ""))
		var is_locked := (r_idx > unlocked_max)
		var rec: Dictionary = sm.get_round_record(hero_id, r_idx)
		var stars := int(rec.get("best_stars", 0))
		var best_t := float(rec.get("best_time", -1.0))

		if is_boss:
			_style_button(
				btn,
				Color(0.16, 0.05, 0.07, 0.96),
				Color(0.95, 0.28, 0.28, 0.92),
				Color(0.26, 0.08, 0.10, 0.99),
				Color(1.0, 0.78, 0.28, 1.0),
				10
			)
		else:
			_style_button(
				btn,
				Color(0.06, 0.075, 0.13, 0.95),
				Color(0.68, 0.56, 0.30, 0.85) if not is_locked else Color(0.28, 0.28, 0.34, 0.65),
				Color(0.11, 0.14, 0.22, 0.98),
				Color(1.0, 0.86, 0.36, 1.0),
				10
			)

		var badge := btn.find_child("RoundBadge", true, false) as Label
		if badge:
			badge.text = (tr("LS_ROUND_LABEL") % r_idx) + (" • " + tr("LS_FINAL_BOSS") if is_boss else "")

		var opp_lbl := btn.find_child("OppName", true, false) as Label
		if opp_lbl:
			opp_lbl.text = str(sm.get_hero_meta(opp_id).get("name", opp_id.to_upper()))

		var stage_lbl := btn.find_child("StageName", true, false) as Label
		if stage_lbl:
			stage_lbl.text = _get_stage_name(stage_id)

		var best_lbl := btn.find_child("BestTime", true, false) as Label
		if best_lbl:
			if best_t >= 0.0:
				best_lbl.text = tr("LS_BEST_TIME") % ("%0.1fs" % best_t)
			else:
				best_lbl.text = ""

		var stars_lbl := btn.find_child("StarsRow", true, false) as Label
		if stars_lbl:
			var star_chars := ""
			for s in range(3):
				star_chars += "★ " if s < stars else "☆ "
			stars_lbl.text = star_chars.strip_edges()
			stars_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.22) if stars > 0 else Color(0.45, 0.45, 0.52, 0.7))

		var lock_ov := btn.find_child("LockOverlay", true, false) as Control
		if lock_ov:
			lock_ov.visible = is_locked
		var lock_txt := btn.find_child("LockText", true, false) as Label
		if lock_txt:
			lock_txt.text = "LOCKED\n" + (tr("LS_LOCKED_ROUND") % (r_idx - 1))


func _update_difficulty_label() -> void:
	match difficulty:
		"easy":
			_diff_val_lbl.text = tr("DIFFICULTY_EASY")
			_diff_val_lbl.add_theme_color_override("font_color", Color(0.38, 0.95, 0.52))
		"hard":
			_diff_val_lbl.text = tr("DIFFICULTY_HARD")
			_diff_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32))
		_:
			_diff_val_lbl.text = tr("DIFFICULTY_MEDIUM")
			_diff_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))


func _cycle_difficulty(step: int) -> void:
	var idx := DIFF_ORDER.find(difficulty)
	if idx == -1:
		idx = 1
	idx = (idx + step + DIFF_ORDER.size()) % DIFF_ORDER.size()
	difficulty = DIFF_ORDER[idx]
	GameManager.campaign_difficulty = difficulty
	var sm := get_node_or_null("/root/SaveManager")
	if sm:
		sm.set_last_campaign_difficulty(difficulty)
	_update_difficulty_label()


func _on_round_card_focused(r_idx: int) -> void:
	if r_idx != selected_round_idx:
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("select")
	_select_round(r_idx)


func _select_round(r_idx: int) -> void:
	selected_round_idx = clampi(r_idx, 1, ProgressionData.ROUNDS_PER_HERO)
	var r_dict := ProgressionData.get_hero_round(hero_id, selected_round_idx)
	var is_boss := bool(r_dict.get("is_boss", false))
	var opp_id := str(r_dict.get("opponent_id", ""))
	var sm := get_node_or_null("/root/SaveManager")
	var opp_name := str(sm.get_hero_meta(opp_id).get("name", opp_id.to_upper())) if sm else opp_id.to_upper()
	var rec: Dictionary = sm.get_round_record(hero_id, selected_round_idx) if sm else {}
	var is_cleared := bool(rec.get("cleared", false))
	var is_locked := selected_round_idx > _get_unlocked_round()

	_selected_round_title_lbl.text = "%s — VS %s" % [(tr("LS_ROUND_LABEL") % selected_round_idx), opp_name]
	_star_rule_lbl.text = tr("LS_STAR_RULE_BOSS" if is_boss else "LS_STAR_RULE_NORMAL")

	if is_locked:
		_btn_play.disabled = true
		_btn_play.text = tr("CS_LOCKED")
	else:
		_btn_play.disabled = false
		_btn_play.text = "▶ " + tr("LS_REPLAY_ROUND" if is_cleared else "LS_PLAY_ROUND")


func _show_toast(msg: String) -> void:
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_lbl.text = msg
	_toast_lbl.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(_toast_lbl, "modulate:a", 0.0, 0.3)


func _on_round_card_pressed(r_idx: int) -> void:
	if _transitioning or (_star_shop and _star_shop.is_open()):
		return
	_select_round(r_idx)
	if r_idx > _get_unlocked_round():
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("error")
		_show_toast(tr("LS_LOCKED_ROUND") % (r_idx - 1))
		return

	_transitioning = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	if _fade_overlay:
		var tw := create_tween()
		tw.tween_property(_fade_overlay, "color:a", 1.0, 0.22)
		await tw.finished
	GameManager.start_campaign_round(hero_id, r_idx, difficulty)


func _on_replay_cutscene(mode: String) -> void:
	if _transitioning or (_star_shop and _star_shop.is_open()):
		return
	_transitioning = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	if _fade_overlay:
		var tw := create_tween()
		tw.tween_property(_fade_overlay, "color:a", 1.0, 0.22)
		await tw.finished
	GameManager.play_campaign_cutscene_replay(hero_id, mode)


func _open_star_shop() -> void:
	if _transitioning:
		return
	if not _star_shop:
		_star_shop = StarShopOverlayScene.instantiate() as CanvasLayer
		add_child(_star_shop)
		_star_shop.stars_purchased.connect(func(_added: int, _unlocked: Array[String]):
			_refresh_all()
			_select_round(selected_round_idx)
		)
		_star_shop.shop_closed.connect(func():
			if selected_round_idx - 1 < _round_buttons.size():
				_round_buttons[selected_round_idx - 1].grab_focus()
		)
	_star_shop.open_shop(hero_id)


func _on_back_pressed() -> void:
	if _transitioning:
		return
	_transitioning = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	if _fade_overlay:
		var tw := create_tween()
		tw.tween_property(_fade_overlay, "color:a", 1.0, 0.2)
		await tw.finished
	GameManager.go_to_campaign_character_select()


func _input(event: InputEvent) -> void:
	if _transitioning or (_star_shop and _star_shop.is_open()):
		return

	if event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if m.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			if _handle_stick_hysteresis(m):
				get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = (event as InputEventKey).physical_keycode
		if k == KEY_Q:
			_cycle_difficulty(-1)
			get_viewport().set_input_as_handled()
		elif k == KEY_E:
			_cycle_difficulty(1)
			get_viewport().set_input_as_handled()


func _handle_stick_hysteresis(motion: InputEventJoypadMotion) -> bool:
	var now_ms := Time.get_ticks_msec()
	var val := motion.axis_value
	var is_x := (motion.axis == JOY_AXIS_LEFT_X)
	var prev := _stick_latched.x if is_x else _stick_latched.y
	if prev != 0:
		if (prev < 0 and val > -STICK_RELEASE) or (prev > 0 and val < STICK_RELEASE):
			if is_x:
				_stick_latched.x = 0
			else:
				_stick_latched.y = 0
		else:
			return true
	if absf(val) >= STICK_ENGAGE and (now_ms - _last_stick_ms >= STICK_COOLDOWN_MS):
		var d := -1 if val < 0.0 else 1
		if is_x:
			_stick_latched.x = d
		else:
			_stick_latched.y = d
		_last_stick_ms = now_ms
		_step_focus(Vector2i(d, 0) if is_x else Vector2i(0, d))
	return true


func _step_focus(dir: Vector2i) -> void:
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null:
		if selected_round_idx - 1 < _round_buttons.size():
			_round_buttons[selected_round_idx - 1].grab_focus()
		return
	var np: NodePath = NodePath()
	if dir.x < 0: np = owner.focus_neighbor_left
	elif dir.x > 0: np = owner.focus_neighbor_right
	elif dir.y < 0: np = owner.focus_neighbor_top
	elif dir.y > 0: np = owner.focus_neighbor_bottom
	if not np.is_empty():
		var target := owner.get_node_or_null(np) as Control
		if target and target.is_visible_in_tree() and target.focus_mode != Control.FOCUS_NONE:
			target.grab_focus()
