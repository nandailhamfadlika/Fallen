class_name MatchResultView
extends RefCounted

## Shared Dark-Fantasy Neo-Geo UI Builder & Input Navigation Helper for FALLEN
## Used by both MatchResultOverlay (VS Player, VS COM, Campaign Victory) and
## CampaignDefeatOverlay (Story/Campaign Defeat) so Victory and Defeat share one
## cohesive fighting-game design system with distinct visual identities.

const BackdropScript = preload("res://src/ui/MatchResultBackdrop.gd")
const ShowcaseScript = preload("res://src/ui/MatchResultShowcase.gd")
const MetalFont: FontFile = preload("res://assets/fonts/MetalMania-Regular.ttf")
const HeaderCrestTex: Texture2D = preload("res://assets/ui/bingkai_headertitle.png")
const NameFrameTex: Texture2D = preload("res://assets/ui/p1_name_frame.png")
const GemActiveTex: Texture2D = preload("res://assets/ui/gem_active.png")
const GemEmptyTex: Texture2D = preload("res://assets/ui/gem_empty.png")

const PORTRAIT_PATHS := {
	"aron": "res://assets/ui/portraits/portrait_aron.png",
	"butler": "res://assets/ui/portraits/portrait_butler.png",
	"kemet": "res://assets/ui/portraits/portrait_kemet.png",
	"mike": "res://assets/ui/portraits/portrait_mike.png",
	"muslan": "res://assets/ui/portraits/portrait_muslan.png",
	"om_hami": "res://assets/ui/portraits/portrait_om_hami.png",
	"rin": "res://assets/ui/portraits/portrait_rin.png",
	"sunkibo": "res://assets/ui/portraits/portrait_sunkibo.png",
	"the_first_fallen": "res://assets/ui/portraits/portrait_first_fallen.png",
	"the_first_fallen_p2": "res://assets/ui/portraits/portrait_first_fallen_phase2.png"
}

const STICK_ENGAGE: float = 0.58
const STICK_RELEASE: float = 0.32
const NAV_COOLDOWN_MS: int = 135

var backdrop: Control
var content_root: Control
var crest_tex_rect: TextureRect
var eyebrow_panel: PanelContainer
var eyebrow_label: Label
var title_label: Label
var showcase_card: PanelContainer
var showcase_ribbon_panel: PanelContainer
var showcase_ribbon_label: Label
var showcase_stage: Control
var featured_portrait: TextureRect
var featured_portrait_frame: PanelContainer
var featured_name_label: Label
var featured_title_label: Label

var chronicle_card: PanelContainer
var verdict_badge_panel: PanelContainer
var verdict_badge_label: Label
var verdict_sub_label: Label
var standings_vbox: VBoxContainer
var stat_finish_val: Label
var stat_time_val: Label
var stat_stage_val: Label

var reward_strip_panel: PanelContainer
var reward_stars_row: HBoxContainer
var reward_star_labels: Array[Label] = []
var reward_time_label: Label
var reward_new_best_panel: PanelContainer
var reward_new_best_label: Label
var reward_coins_panel: PanelContainer
var reward_coins_label: Label
var reward_unlock_panel: PanelContainer
var reward_unlock_label: Label

var command_dock: PanelContainer
var _stick_latched: Dictionary = {}
var _last_nav_msec: int = -999

static func is_id_locale() -> bool:
	return TranslationServer.get_locale().to_lower().begins_with("id")

static func get_portrait_texture(char_id: String) -> Texture2D:
	var key := char_id.strip_edges().to_lower()
	var path: String = PORTRAIT_PATHS.get(key, PORTRAIT_PATHS["aron"])
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

static func get_char_display_name(char_id: String, fallback: String = "") -> String:
	var norm := char_id.strip_edges().to_lower()
	if norm == "the_first_fallen_p2":
		norm = "the_first_fallen"
	var key := "CHAR_%s_NAME" % norm.to_upper()
	var translated := TranslationServer.translate(key)
	if translated != key and not translated.is_empty():
		return translated.to_upper()
	if not fallback.is_empty():
		return fallback.to_upper()
	return norm.replace("_", " ").to_upper()

static func get_char_display_title(char_id: String) -> String:
	var norm := char_id.strip_edges().to_lower()
	if norm in ["the_first_fallen_p2", "the_first_fallen"]:
		var boss_key := "CHAR_THE_FIRST_FALLEN_TITLE"
		var boss_val := TranslationServer.translate(boss_key)
		return boss_val.to_upper() if boss_val != boss_key else "ANCIENT VOID SOVEREIGN"
	var key := "CHAR_%s_TITLE" % norm.to_upper()
	var val := TranslationServer.translate(key)
	if val != key and not val.is_empty():
		return val.to_upper()
	return norm.replace("_", " ").to_upper()

static func format_finish_cause(cause: String, sudden_death: bool) -> String:
	var id_loc := is_id_locale()
	var up := cause.strip_edges().to_upper()
	if sudden_death:
		if up == "RING_OUT":
			return "SUDDEN DEATH • RING OUT"
		return "SUDDEN DEATH • KO"
	match up:
		"RING_OUT":
			return "RING OUT" if not id_loc else "RING OUT (JATUH)"
		"TIME_OVER":
			return "TIME OVER" if not id_loc else "WAKTU HABIS"
		"DRAW":
			return "DOUBLE KO" if not id_loc else "SERI"
		_:
			return "KNOCKOUT"

static func make_panel_style(bg: Color, border: Color, border_w: int = 2, radius: int = 6, shadow_sz: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.border_color = border
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	if shadow_sz > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
		sb.shadow_size = shadow_sz
	return sb

static func style_command_button(btn: Button, theme_mode: String, is_primary: bool) -> void:
	if not btn:
		return
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.add_theme_font_override("font", MetalFont)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_constant_override("outline_size", 3)
	btn.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.96))

	var is_vic := (theme_mode == "victory")
	var normal_bg := Color(0.16, 0.11, 0.05, 0.96) if (is_vic and is_primary) else (Color(0.17, 0.05, 0.07, 0.96) if is_primary else Color(0.08, 0.07, 0.10, 0.95))
	var normal_border := Color(0.84, 0.62, 0.22, 0.95) if (is_vic and is_primary) else (Color(0.78, 0.20, 0.24, 0.95) if is_primary else Color(0.42, 0.36, 0.34, 0.88))
	var hover_bg := Color(0.28, 0.18, 0.06, 1.0) if is_vic else Color(0.30, 0.07, 0.09, 1.0)
	var focus_border := Color(1.0, 0.86, 0.38, 1.0) if is_vic else Color(1.0, 0.36, 0.34, 1.0)
	var pressed_bg := Color(0.36, 0.24, 0.08, 1.0) if is_vic else Color(0.40, 0.09, 0.11, 1.0)

	var sb_normal := make_panel_style(normal_bg, normal_border, 2, 5, 8)
	sb_normal.content_margin_left = 18.0
	sb_normal.content_margin_right = 18.0
	sb_normal.content_margin_top = 8.0
	sb_normal.content_margin_bottom = 8.0

	var sb_hover := sb_normal.duplicate() as StyleBoxFlat
	sb_hover.bg_color = hover_bg
	sb_hover.border_color = focus_border
	sb_hover.border_width_left = 2
	sb_hover.border_width_top = 2
	sb_hover.border_width_right = 2
	sb_hover.border_width_bottom = 2

	var sb_focus := sb_hover.duplicate() as StyleBoxFlat
	sb_focus.border_width_left = 3
	sb_focus.border_width_top = 3
	sb_focus.border_width_right = 3
	sb_focus.border_width_bottom = 3
	sb_focus.shadow_color = Color(focus_border.r, focus_border.g, focus_border.b, 0.32)
	sb_focus.shadow_size = 14

	var sb_pressed := sb_focus.duplicate() as StyleBoxFlat
	sb_pressed.bg_color = pressed_bg

	var sb_disabled := sb_normal.duplicate() as StyleBoxFlat
	sb_disabled.bg_color = Color(0.06, 0.05, 0.07, 0.65)
	sb_disabled.border_color = Color(0.28, 0.24, 0.26, 0.50)

	btn.add_theme_stylebox_override("normal", sb_normal)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("focus", sb_focus)
	btn.add_theme_stylebox_override("pressed", sb_pressed)
	btn.add_theme_stylebox_override("disabled", sb_disabled)
	btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.86))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.96, 0.78) if is_vic else Color(1.0, 0.90, 0.88))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.54, 0.50, 0.48, 0.65))

func build_into(root: Control, existing_action_dock: Control = null) -> void:
	backdrop = Control.new()
	backdrop.name = "ResultBackdrop"
	backdrop.set_script(BackdropScript)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	root.move_child(backdrop, 0)

	content_root = Control.new()
	content_root.name = "ResultContentRoot"
	content_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(content_root)
	root.move_child(content_root, 1)

	# Outer Margin + Vertical Layout so it scales cleanly across 1280x720 and 1920x1080
	var outer_margin := MarginContainer.new()
	outer_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 68)
	outer_margin.add_theme_constant_override("margin_right", 68)
	outer_margin.add_theme_constant_override("margin_top", 14)
	outer_margin.add_theme_constant_override("margin_bottom", 158)
	content_root.add_child(outer_margin)

	var main_vbox := VBoxContainer.new()
	main_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_theme_constant_override("separation", 10)
	outer_margin.add_child(main_vbox)

	# 1. TOP GOTHIC CREST HEADER (Eyebrow Pill cleanly above Crest Plaque)
	var header_vbox := VBoxContainer.new()
	header_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	header_vbox.add_theme_constant_override("separation", 2)
	header_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(header_vbox)

	var eyebrow_center := CenterContainer.new()
	eyebrow_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_vbox.add_child(eyebrow_center)

	eyebrow_panel = PanelContainer.new()
	eyebrow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow_center.add_child(eyebrow_panel)

	var eyebrow_margin := MarginContainer.new()
	eyebrow_margin.add_theme_constant_override("margin_left", 18)
	eyebrow_margin.add_theme_constant_override("margin_right", 18)
	eyebrow_margin.add_theme_constant_override("margin_top", 3)
	eyebrow_margin.add_theme_constant_override("margin_bottom", 3)
	eyebrow_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow_panel.add_child(eyebrow_margin)

	eyebrow_label = _make_label(14, Color(0.95, 0.84, 0.56), 3)
	eyebrow_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow_margin.add_child(eyebrow_label)

	var header_center := CenterContainer.new()
	header_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_vbox.add_child(header_center)

	var header_holder := Control.new()
	header_holder.custom_minimum_size = Vector2(650.0, 106.0)
	header_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_center.add_child(header_holder)

	crest_tex_rect = TextureRect.new()
	crest_tex_rect.texture = HeaderCrestTex
	crest_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crest_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crest_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_holder.add_child(crest_tex_rect)

	title_label = _make_label(58, Color(1.0, 0.86, 0.36), 7)
	title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 4)
	header_holder.add_child(title_label)

	# 2. TWO-COLUMN BATTLE SHOWCASE & CHRONICLE
	var columns_hbox := HBoxContainer.new()
	columns_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	columns_hbox.add_theme_constant_override("separation", 22)
	columns_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(columns_hbox)

	# LEFT COLUMN: Featured Hero / Fallen Character Showcase
	showcase_card = PanelContainer.new()
	showcase_card.custom_minimum_size = Vector2(490.0, 388.0)
	showcase_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	showcase_card.size_flags_stretch_ratio = 0.92
	showcase_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns_hbox.add_child(showcase_card)

	var showcase_margin := MarginContainer.new()
	showcase_margin.add_theme_constant_override("margin_left", 16)
	showcase_margin.add_theme_constant_override("margin_right", 16)
	showcase_margin.add_theme_constant_override("margin_top", 12)
	showcase_margin.add_theme_constant_override("margin_bottom", 12)
	showcase_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	showcase_card.add_child(showcase_margin)

	var showcase_vbox := VBoxContainer.new()
	showcase_vbox.add_theme_constant_override("separation", 8)
	showcase_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	showcase_margin.add_child(showcase_vbox)

	showcase_ribbon_panel = PanelContainer.new()
	showcase_ribbon_panel.custom_minimum_size = Vector2(0.0, 30.0)
	showcase_ribbon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	showcase_vbox.add_child(showcase_ribbon_panel)

	showcase_ribbon_label = _make_label(15, Color(1.0, 0.90, 0.56), 3)
	showcase_ribbon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	showcase_ribbon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	showcase_ribbon_panel.add_child(showcase_ribbon_label)

	showcase_stage = Control.new()
	showcase_stage.set_script(ShowcaseScript)
	showcase_stage.custom_minimum_size = Vector2(440.0, 232.0)
	showcase_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	showcase_vbox.add_child(showcase_stage)

	var identity_plaque := PanelContainer.new()
	identity_plaque.name = "IdentityPlaque"
	identity_plaque.add_theme_stylebox_override("panel", make_panel_style(Color(0.04, 0.03, 0.06, 0.92), Color(0.55, 0.42, 0.24, 0.65), 1, 5, 0))
	identity_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	showcase_vbox.add_child(identity_plaque)

	var plaque_margin := MarginContainer.new()
	plaque_margin.add_theme_constant_override("margin_left", 12)
	plaque_margin.add_theme_constant_override("margin_right", 14)
	plaque_margin.add_theme_constant_override("margin_top", 8)
	plaque_margin.add_theme_constant_override("margin_bottom", 8)
	plaque_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity_plaque.add_child(plaque_margin)

	var plaque_hbox := HBoxContainer.new()
	plaque_hbox.add_theme_constant_override("separation", 14)
	plaque_hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	plaque_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque_margin.add_child(plaque_hbox)

	featured_portrait_frame = PanelContainer.new()
	featured_portrait_frame.custom_minimum_size = Vector2(64.0, 64.0)
	featured_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque_hbox.add_child(featured_portrait_frame)

	featured_portrait = TextureRect.new()
	featured_portrait.custom_minimum_size = Vector2(58.0, 58.0)
	featured_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	featured_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	featured_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	featured_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	featured_portrait_frame.add_child(featured_portrait)

	var name_vbox := VBoxContainer.new()
	name_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	name_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_vbox.add_theme_constant_override("separation", 2)
	name_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque_hbox.add_child(name_vbox)

	featured_name_label = _make_label(30, Color(1.0, 0.94, 0.80), 4)
	name_vbox.add_child(featured_name_label)

	featured_title_label = _make_label(14, Color(0.84, 0.72, 0.48), 2)
	name_vbox.add_child(featured_title_label)

	# RIGHT COLUMN: Battle Chronicle & Match Telemetry
	chronicle_card = PanelContainer.new()
	chronicle_card.custom_minimum_size = Vector2(550.0, 388.0)
	chronicle_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chronicle_card.size_flags_stretch_ratio = 1.08
	chronicle_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns_hbox.add_child(chronicle_card)

	var chron_margin := MarginContainer.new()
	chron_margin.add_theme_constant_override("margin_left", 18)
	chron_margin.add_theme_constant_override("margin_right", 18)
	chron_margin.add_theme_constant_override("margin_top", 14)
	chron_margin.add_theme_constant_override("margin_bottom", 14)
	chron_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chronicle_card.add_child(chron_margin)

	var chron_vbox := VBoxContainer.new()
	chron_vbox.add_theme_constant_override("separation", 10)
	chron_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chron_margin.add_child(chron_vbox)

	# Verdict top banner
	verdict_badge_panel = PanelContainer.new()
	verdict_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chron_vbox.add_child(verdict_badge_panel)

	var verdict_margin := MarginContainer.new()
	verdict_margin.add_theme_constant_override("margin_left", 14)
	verdict_margin.add_theme_constant_override("margin_right", 14)
	verdict_margin.add_theme_constant_override("margin_top", 8)
	verdict_margin.add_theme_constant_override("margin_bottom", 8)
	verdict_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verdict_badge_panel.add_child(verdict_margin)

	var verdict_vbox := VBoxContainer.new()
	verdict_vbox.add_theme_constant_override("separation", 2)
	verdict_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verdict_margin.add_child(verdict_vbox)

	verdict_badge_label = _make_label(20, Color(1.0, 0.88, 0.44), 3)
	verdict_vbox.add_child(verdict_badge_label)

	verdict_sub_label = _make_label(13, Color(0.82, 0.78, 0.74), 2)
	verdict_vbox.add_child(verdict_sub_label)

	# Combatants standings list
	var standings_header := _make_label(13, Color(0.74, 0.66, 0.56), 2)
	standings_header.text = "RINGKASAN PETARUNG" if is_id_locale() else "COMBATANTS STANDING"
	chron_vbox.add_child(standings_header)

	standings_vbox = VBoxContainer.new()
	standings_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	standings_vbox.add_theme_constant_override("separation", 8)
	standings_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chron_vbox.add_child(standings_vbox)

	# Campaign Star & Reward Strip (shown only for Campaign results)
	_build_reward_strip(chron_vbox)

	# Bottom Telemetry Strip (Finish Type | Time | Battlefield)
	var telemetry_grid := HBoxContainer.new()
	telemetry_grid.add_theme_constant_override("separation", 10)
	telemetry_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chron_vbox.add_child(telemetry_grid)

	stat_finish_val = _build_stat_cell(telemetry_grid, "PENENTU" if is_id_locale() else "DECISION")
	stat_time_val = _build_stat_cell(telemetry_grid, "SISA WAKTU" if is_id_locale() else "TIMER")
	stat_stage_val = _build_stat_cell(telemetry_grid, "ARENA" if is_id_locale() else "BATTLEFIELD")

	if existing_action_dock is PanelContainer:
		command_dock = existing_action_dock

func _build_stat_cell(parent: HBoxContainer, caption: String) -> Label:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_stylebox_override("panel", make_panel_style(Color(0.04, 0.035, 0.055, 0.90), Color(0.42, 0.34, 0.28, 0.58), 1, 4, 0))
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cell)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(vb)

	var cap := _make_label(11, Color(0.68, 0.62, 0.56), 2)
	cap.text = caption
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cap)

	var val := _make_label(15, Color(0.96, 0.92, 0.84), 3)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.clip_text = true
	vb.add_child(val)
	return val

func apply_result_context(ctx: Dictionary) -> void:
	var theme_mode: String = str(ctx.get("theme_mode", "victory"))
	var is_vic := (theme_mode == "victory")
	var is_draw := (theme_mode == "draw")

	if backdrop and backdrop.has_method("set_theme_mode"):
		backdrop.call("set_theme_mode", theme_mode)

	var main_border := Color(0.86, 0.64, 0.22, 0.95) if is_vic else (Color(0.66, 0.62, 0.56, 0.88) if is_draw else Color(0.78, 0.16, 0.22, 0.95))
	var card_bg := Color(0.055, 0.045, 0.070, 0.90) if is_vic else Color(0.058, 0.032, 0.044, 0.92)

	if crest_tex_rect:
		crest_tex_rect.modulate = Color(1.08, 0.96, 0.80, 1.0) if is_vic else (Color(0.86, 0.82, 0.80, 0.96) if is_draw else Color(0.92, 0.52, 0.56, 1.0))

	if eyebrow_panel:
		var eb_bg := Color(0.06, 0.045, 0.065, 0.96) if is_vic else Color(0.075, 0.03, 0.045, 0.96)
		eyebrow_panel.add_theme_stylebox_override("panel", make_panel_style(eb_bg, main_border, 1, 4, 8))
	if eyebrow_label:
		eyebrow_label.text = str(ctx.get("eyebrow", "BATTLE RESULT"))
		eyebrow_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.54) if is_vic else Color(0.96, 0.64, 0.66))

	if title_label:
		title_label.text = str(ctx.get("headline", "VICTORY" if is_vic else ("DRAW" if is_draw else "DEFEAT")))
		var title_col := Color(1.0, 0.86, 0.34) if is_vic else (Color(0.90, 0.86, 0.78) if is_draw else Color(0.98, 0.22, 0.28))
		title_label.add_theme_color_override("font_color", title_col)

	if showcase_card:
		showcase_card.add_theme_stylebox_override("panel", make_panel_style(card_bg, main_border, 2, 7, 18))
	if chronicle_card:
		chronicle_card.add_theme_stylebox_override("panel", make_panel_style(card_bg, main_border.darkened(0.15), 2, 7, 18))
	if command_dock:
		command_dock.add_theme_stylebox_override("panel", make_panel_style(Color(0.048, 0.036, 0.056, 0.95), main_border, 2, 7, 18))

	# Featured Character (Winner on Victory, Defeated Hero on Defeat)
	var feat_char_id: String = str(ctx.get("featured_char_id", "aron"))
	var feat_name: String = get_char_display_name(feat_char_id, str(ctx.get("featured_name", "")))
	var feat_title: String = get_char_display_title(feat_char_id)
	var feat_pose: String = "victory" if is_vic else "defeat"
	var feat_accent: Color = ctx.get("featured_accent", Color(0.96, 0.76, 0.26) if is_vic else Color(0.86, 0.18, 0.24))

	if showcase_ribbon_panel:
		var rib_bg := Color(0.20, 0.14, 0.05, 0.95) if is_vic else Color(0.22, 0.05, 0.08, 0.95)
		showcase_ribbon_panel.add_theme_stylebox_override("panel", make_panel_style(rib_bg, main_border, 1, 4, 0))
	if showcase_ribbon_label:
		showcase_ribbon_label.text = str(ctx.get("featured_ribbon", "★  CHAMPION" if is_vic else "—  FALLEN  —"))
		showcase_ribbon_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44) if is_vic else Color(1.0, 0.56, 0.58))

	if showcase_stage and showcase_stage.has_method("setup_showcase"):
		showcase_stage.call("setup_showcase", feat_char_id, feat_pose, feat_accent)

	if featured_portrait_frame:
		featured_portrait_frame.add_theme_stylebox_override("panel", make_panel_style(Color(0.03, 0.02, 0.04, 1.0), main_border, 2, 4, 0))
	if featured_portrait:
		featured_portrait.texture = get_portrait_texture(feat_char_id)
		featured_portrait.modulate = Color.WHITE if is_vic else Color(0.88, 0.76, 0.80, 1.0)
	if featured_name_label:
		featured_name_label.text = feat_name
		featured_name_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.74) if is_vic else Color(0.96, 0.82, 0.84))
	if featured_title_label:
		featured_title_label.text = feat_title
		featured_title_label.add_theme_color_override("font_color", Color(0.88, 0.72, 0.38) if is_vic else Color(0.82, 0.46, 0.50))

	# Verdict banner & telemetry
	if verdict_badge_panel:
		var v_bg := Color(0.15, 0.11, 0.05, 0.92) if is_vic else Color(0.18, 0.05, 0.07, 0.92)
		verdict_badge_panel.add_theme_stylebox_override("panel", make_panel_style(v_bg, main_border.darkened(0.1), 1, 5, 0))
	if verdict_badge_label:
		verdict_badge_label.text = str(ctx.get("verdict_title", "SOUL SURVIVAL CHAMPION"))
		verdict_badge_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38) if is_vic else Color(1.0, 0.44, 0.46))
	if verdict_sub_label:
		verdict_sub_label.text = str(ctx.get("verdict_subtitle", ""))

	var cause_text := format_finish_cause(str(ctx.get("end_cause", "KO")), bool(ctx.get("is_sudden_death", false)))
	if stat_finish_val:
		stat_finish_val.text = cause_text
		stat_finish_val.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44) if is_vic else Color(1.0, 0.52, 0.54))
	if stat_time_val:
		stat_time_val.text = str(ctx.get("timer_text", "∞"))
	if stat_stage_val:
		stat_stage_val.text = str(ctx.get("stage_name", "TEMPLE RUINS")).to_upper()

	# Populate Combatants Standings
	_populate_combatants(ctx.get("combatants", []), int(ctx.get("max_stocks", 3)))
	_apply_campaign_rewards(ctx)

func _build_reward_strip(parent: VBoxContainer) -> void:
	reward_strip_panel = PanelContainer.new()
	reward_strip_panel.name = "CampaignRewardStrip"
	reward_strip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_strip_panel.visible = false
	parent.add_child(reward_strip_panel)

	var rm := MarginContainer.new()
	rm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rm.add_theme_constant_override("margin_left", 12)
	rm.add_theme_constant_override("margin_right", 12)
	rm.add_theme_constant_override("margin_top", 7)
	rm.add_theme_constant_override("margin_bottom", 7)
	reward_strip_panel.add_child(rm)

	var outer_vb := VBoxContainer.new()
	outer_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vb.add_theme_constant_override("separation", 5)
	rm.add_child(outer_vb)

	var top_hb := HBoxContainer.new()
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 12)
	outer_vb.add_child(top_hb)

	reward_stars_row = HBoxContainer.new()
	reward_stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_stars_row.add_theme_constant_override("separation", 5)
	top_hb.add_child(reward_stars_row)

	reward_star_labels.clear()
	for i in range(3):
		var s := _make_label(28, Color(1.0, 0.86, 0.24), 4)
		s.text = "★"
		s.custom_minimum_size = Vector2(28.0, 28.0)
		s.pivot_offset = Vector2(14.0, 14.0)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		reward_stars_row.add_child(s)
		reward_star_labels.append(s)

	reward_time_label = _make_label(14, Color(0.92, 0.88, 0.78), 2)
	top_hb.add_child(reward_time_label)

	reward_new_best_panel = PanelContainer.new()
	reward_new_best_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_new_best_panel.add_theme_stylebox_override("panel", make_panel_style(Color(0.28, 0.19, 0.04, 0.96), Color(1.0, 0.84, 0.28, 1.0), 1, 4, 0))
	top_hb.add_child(reward_new_best_panel)
	reward_new_best_label = _make_label(12, Color(1.0, 0.90, 0.42), 2)
	reward_new_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var nb_m := MarginContainer.new()
	nb_m.add_theme_constant_override("margin_left", 7)
	nb_m.add_theme_constant_override("margin_right", 7)
	nb_m.add_theme_constant_override("margin_top", 2)
	nb_m.add_theme_constant_override("margin_bottom", 2)
	nb_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nb_m.add_child(reward_new_best_label)
	reward_new_best_panel.add_child(nb_m)

	reward_coins_panel = PanelContainer.new()
	reward_coins_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_coins_panel.add_theme_stylebox_override("panel", make_panel_style(Color(0.16, 0.12, 0.04, 0.95), Color(0.92, 0.72, 0.24, 0.92), 1, 4, 0))
	top_hb.add_child(reward_coins_panel)
	reward_coins_label = _make_label(14, Color(1.0, 0.88, 0.44), 2)
	reward_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c_m := MarginContainer.new()
	c_m.add_theme_constant_override("margin_left", 9)
	c_m.add_theme_constant_override("margin_right", 9)
	c_m.add_theme_constant_override("margin_top", 2)
	c_m.add_theme_constant_override("margin_bottom", 2)
	c_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_m.add_child(reward_coins_label)
	reward_coins_panel.add_child(c_m)

	reward_unlock_panel = PanelContainer.new()
	reward_unlock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_unlock_panel.visible = false
	reward_unlock_panel.add_theme_stylebox_override("panel", make_panel_style(Color(0.08, 0.18, 0.16, 0.96), Color(0.32, 0.94, 0.78, 0.96), 1, 4, 8))
	outer_vb.add_child(reward_unlock_panel)
	reward_unlock_label = _make_label(13, Color(0.62, 1.0, 0.88), 2)
	reward_unlock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var u_m := MarginContainer.new()
	u_m.add_theme_constant_override("margin_left", 10)
	u_m.add_theme_constant_override("margin_right", 10)
	u_m.add_theme_constant_override("margin_top", 3)
	u_m.add_theme_constant_override("margin_bottom", 3)
	u_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u_m.add_child(reward_unlock_label)
	reward_unlock_panel.add_child(u_m)

func _apply_campaign_rewards(ctx: Dictionary) -> void:
	if not reward_strip_panel:
		return
	var has_stars := ctx.has("campaign_stars")
	var coins_awarded := int(ctx.get("campaign_coins_awarded", 0))
	if not has_stars and coins_awarded <= 0:
		reward_strip_panel.visible = false
		return

	reward_strip_panel.visible = true
	var is_vic := (str(ctx.get("theme_mode", "victory")) == "victory")
	var bg := Color(0.10, 0.08, 0.04, 0.92) if is_vic else Color(0.10, 0.04, 0.06, 0.90)
	var border := Color(0.92, 0.70, 0.24, 0.90) if is_vic else Color(0.68, 0.24, 0.28, 0.78)
	reward_strip_panel.add_theme_stylebox_override("panel", make_panel_style(bg, border, 1, 5, 0))

	if reward_stars_row:
		reward_stars_row.visible = has_stars
	if has_stars:
		var earned := clampi(int(ctx.get("campaign_stars", 0)), 0, 3)
		for i in range(reward_star_labels.size()):
			var lbl := reward_star_labels[i]
			var active := i < earned
			lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.22) if active else Color(0.32, 0.30, 0.34, 0.55))
			lbl.scale = Vector2.ONE

	if reward_time_label:
		reward_time_label.visible = has_stars and ctx.has("campaign_elapsed_sec")
		if reward_time_label.visible:
			reward_time_label.text = "%.1fs" % float(ctx.get("campaign_elapsed_sec", 0.0))

	if reward_new_best_panel and reward_new_best_label:
		var is_new_best := has_stars and bool(ctx.get("campaign_new_best", false))
		reward_new_best_panel.visible = is_new_best
		if is_new_best:
			var nb_txt := TranslationServer.translate("RES_NEW_BEST")
			reward_new_best_label.text = nb_txt if nb_txt != "RES_NEW_BEST" else "NEW BEST!"

	if reward_coins_panel and reward_coins_label:
		reward_coins_panel.visible = coins_awarded > 0
		var c_fmt := TranslationServer.translate("RES_COINS_EARNED")
		if c_fmt != "RES_COINS_EARNED" and c_fmt.contains("%d"):
			reward_coins_label.text = c_fmt % coins_awarded
		else:
			reward_coins_label.text = "+%d SOUL COINS" % coins_awarded

	if reward_unlock_panel and reward_unlock_label:
		var unlocked_arr: Array = ctx.get("campaign_newly_unlocked_heroes", [])
		if not unlocked_arr.is_empty():
			var names: PackedStringArray = PackedStringArray()
			for h_id in unlocked_arr:
				names.append(get_char_display_name(str(h_id)))
			var u_fmt := TranslationServer.translate("RES_HERO_UNLOCKED")
			var joined := ", ".join(names)
			if u_fmt != "RES_HERO_UNLOCKED" and u_fmt.contains("%s"):
				reward_unlock_label.text = u_fmt % joined
			else:
				reward_unlock_label.text = "NEW STORY UNLOCKED: %s!" % joined
			reward_unlock_panel.visible = true
		else:
			reward_unlock_panel.visible = false

func _play_reward_stars_pop(host: Node) -> void:
	if not reward_strip_panel or not reward_strip_panel.visible or not reward_stars_row or not reward_stars_row.visible:
		return
	var active_gold := Color(1.0, 0.86, 0.22)
	for i in range(reward_star_labels.size()):
		var lbl := reward_star_labels[i]
		var col := lbl.get_theme_color("font_color")
		if col.is_equal_approx(active_gold):
			lbl.scale = Vector2(0.15, 0.15)
			var tw := host.create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_interval(0.14 + float(i) * 0.14)
			tw.tween_property(lbl, "scale", Vector2(1.22, 1.22), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(lbl, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _populate_combatants(combatants: Array, max_stocks: int) -> void:
	if not standings_vbox:
		return
	for child in standings_vbox.get_children():
		child.queue_free()

	var compact: bool = combatants.size() > 2
	var port_sz: float = 34.0 if compact else 46.0
	var shown_gems: int = clampi(max_stocks, 1, 5)
	var id_loc := is_id_locale()

	for entry_var in combatants:
		if typeof(entry_var) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_var
		var is_win: bool = bool(entry.get("is_winner", false))
		var p_col: Color = entry.get("color", Color(0.2, 0.85, 1.0))
		var c_id: String = str(entry.get("char_id", "aron"))
		var role_tag: String = str(entry.get("role_tag", "P1"))
		var c_name: String = get_char_display_name(c_id, str(entry.get("name", "")))
		var rem_stocks: int = maxi(0, int(entry.get("stocks", 0)))
		var hp_pct: int = clampi(int(round(float(entry.get("hp_percent", 0.0)))), 0, 100)

		var row_bg := Color(0.12, 0.095, 0.05, 0.90) if is_win else Color(0.08, 0.045, 0.06, 0.88)
		var row_border := Color(0.92, 0.70, 0.24, 0.92) if is_win else Color(0.58, 0.18, 0.22, 0.72)
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", make_panel_style(row_bg, row_border, 1, 5, 0))
		row_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		standings_vbox.add_child(row_panel)

		var rm := MarginContainer.new()
		rm.add_theme_constant_override("margin_left", 10)
		rm.add_theme_constant_override("margin_right", 12)
		rm.add_theme_constant_override("margin_top", 5 if compact else 8)
		rm.add_theme_constant_override("margin_bottom", 5 if compact else 8)
		rm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_panel.add_child(rm)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.alignment = BoxContainer.ALIGNMENT_BEGIN
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rm.add_child(hb)

		var pf := PanelContainer.new()
		pf.custom_minimum_size = Vector2(port_sz + 4.0, port_sz + 4.0)
		pf.add_theme_stylebox_override("panel", make_panel_style(Color(0.02, 0.02, 0.03, 1.0), p_col if is_win else Color(0.52, 0.18, 0.22), 1, 3, 0))
		pf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(pf)

		var pt := TextureRect.new()
		pt.custom_minimum_size = Vector2(port_sz, port_sz)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pt.texture = get_portrait_texture(c_id)
		pt.modulate = Color.WHITE if is_win else Color(0.72, 0.62, 0.66, 0.95)
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pf.add_child(pt)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.add_theme_constant_override("separation", 1)
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(info_vb)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 8)
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_child(top_line)

		var tag_lbl := _make_label(14 if compact else 15, p_col.lightened(0.18), 3)
		tag_lbl.text = "[%s]" % role_tag
		top_line.add_child(tag_lbl)

		var nm_lbl := _make_label(16 if compact else 19, Color(0.98, 0.95, 0.88) if is_win else Color(0.84, 0.76, 0.78), 3)
		nm_lbl.text = c_name
		top_line.add_child(nm_lbl)

		var outcome_lbl := _make_label(12, Color(1.0, 0.84, 0.34) if is_win else Color(0.94, 0.34, 0.38), 2)
		if is_win:
			outcome_lbl.text = ("PEMENANG  •  %d%% HP" if id_loc else "VICTOR  •  %d%% HP") % hp_pct
		else:
			outcome_lbl.text = ("KALAH  •  %d%% HP" if id_loc else "DEFEATED  •  %d%% HP") % hp_pct
		info_vb.add_child(outcome_lbl)

		# Soul Gems display
		var gem_box := HBoxContainer.new()
		gem_box.alignment = BoxContainer.ALIGNMENT_END
		gem_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gem_box.add_theme_constant_override("separation", 3)
		gem_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(gem_box)

		for g_idx in range(shown_gems):
			var grect := TextureRect.new()
			grect.custom_minimum_size = Vector2(16.0 if compact else 20.0, 20.0 if compact else 25.0)
			grect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			grect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			grect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var active_gem := (g_idx < rem_stocks)
			grect.texture = GemActiveTex if active_gem else GemEmptyTex
			if not active_gem:
				grect.modulate = Color(0.65, 0.58, 0.62, 0.42)
			grect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gem_box.add_child(grect)

func play_entrance_transition(host: Node, action_dock: Control = null) -> void:
	if not content_root:
		return
	content_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	content_root.position.y = 12.0
	if backdrop:
		backdrop.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if action_dock:
		action_dock.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var tw := host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	if backdrop:
		tw.tween_property(backdrop, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(content_root, "modulate:a", 1.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(content_root, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if action_dock:
		tw.tween_property(action_dock, "modulate:a", 1.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_play_reward_stars_pop(host)

func reset_navigation_state() -> void:
	_stick_latched.clear()
	_last_nav_msec = -999

## Filters joypad events so unassigned controllers never hijack single-player menus,
## while allowing all participating human controllers in VS Player.
static func is_event_from_allowed_device(event: InputEvent, gm: Node) -> bool:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return true
	if not gm:
		return true
	var mode := str(gm.get("game_mode"))
	if mode == "campaign":
		var c_type := str(gm.get("campaign_player_device_type"))
		var c_id := int(gm.get("campaign_player_device_id"))
		if c_type == "joypad":
			return event.device == c_id
		# Single-player campaign started on keyboard: allow primary controller 0 if picked up
		return event.device == 0
	var players: Array = gm.get("active_players")
	var allowed_joypads: Array[int] = []
	var human_count: int = 0
	for p in players:
		if typeof(p) == TYPE_DICTIONARY:
			var dt := str(p.get("device_type", ""))
			if dt != "ai_bot":
				human_count += 1
			if dt == "joypad":
				allowed_joypads.append(int(p.get("device_id", -1)))
	if not allowed_joypads.is_empty():
		return allowed_joypads.has(event.device)
	# Single-human VS COM started on keyboard: allow primary controller 0; multi-human keyboard VS blocks stray pads
	if human_count <= 1:
		return event.device == 0
	return false

## Processes D-Pad, Left Stick (with Schmitt-trigger hysteresis), and Keyboard (WASD/IJKL/Arrows)
## without double-stepping. Returns -1 (left/prev), +1 (right/next), or 0 (not a nav step).
## Sets `consumed_motion[0] = true` when a raw stick motion event should be swallowed.
func poll_navigation_direction(event: InputEvent, gm: Node, consumed_out: Array) -> int:
	consumed_out[0] = false
	if not is_event_from_allowed_device(event, gm):
		if event is InputEventJoypadMotion or event is InputEventJoypadButton:
			consumed_out[0] = true
		return 0

	var now_ms := Time.get_ticks_msec()

	if event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			consumed_out[0] = true
			var axis_key := "%d:%d" % [event.device, event.axis]
			var val: float = event.axis_value
			var prev_dir: int = int(_stick_latched.get(axis_key, 0))
			if absf(val) <= STICK_RELEASE:
				_stick_latched[axis_key] = 0
				return 0
			if prev_dir == 0 and absf(val) >= STICK_ENGAGE:
				var dir := -1 if val < 0.0 else 1
				_stick_latched[axis_key] = dir
				if now_ms - _last_nav_msec >= NAV_COOLDOWN_MS:
					_last_nav_msec = now_ms
					return dir
		return 0

	if event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP]:
			consumed_out[0] = true
			if now_ms - _last_nav_msec >= 95:
				_last_nav_msec = now_ms
				return -1
			return 0
		if event.button_index in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN]:
			consumed_out[0] = true
			if now_ms - _last_nav_msec >= 95:
				_last_nav_msec = now_ms
				return 1
			return 0

	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
			consumed_out[0] = true
			if now_ms - _last_nav_msec >= 75:
				_last_nav_msec = now_ms
				return -1
			return 0
		if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
			consumed_out[0] = true
			if now_ms - _last_nav_msec >= 75:
				_last_nav_msec = now_ms
				return 1
			return 0

	return 0

static func is_confirm_input(event: InputEvent, gm: Node) -> bool:
	if not is_event_from_allowed_device(event, gm):
		return false
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_A
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			return true
		if gm and str(gm.get("game_mode")) == "campaign":
			var dev_t := str(gm.get("campaign_player_device_type"))
			return event.is_action_pressed("p2_attack" if dev_t == "keyboard_arrows" else "p1_attack")
		return event.is_action_pressed("ui_accept")
	return false

static func is_back_input(event: InputEvent, gm: Node) -> bool:
	if not is_event_from_allowed_device(event, gm):
		return false
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_B
	if event is InputEventKey and event.pressed and not event.echo:
		return event.physical_keycode == KEY_ESCAPE
	return false

static func step_button_focus(buttons: Array[Button], step_dir: int, vp: Viewport) -> void:
	var valid: Array[Button] = []
	for b in buttons:
		if b and b.visible and not b.disabled:
			valid.append(b)
	if valid.is_empty():
		return
	var cur := vp.gui_get_focus_owner() if vp else null
	var idx := -1
	for i in range(valid.size()):
		if valid[i] == cur:
			idx = i
			break
	if idx == -1:
		valid[0].grab_focus()
		return
	if valid.size() == 1:
		return
	var next_idx := posmod(idx + step_dir, valid.size())
	if next_idx != idx:
		valid[next_idx].grab_focus()

static func _make_label(font_sz: int, col: Color, outline_sz: int = 2) -> Label:
	var lbl := Label.new()
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.add_theme_font_override("font", MetalFont)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	if outline_sz > 0:
		lbl.add_theme_constant_override("outline_size", outline_sz)
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.03, 0.96))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl
