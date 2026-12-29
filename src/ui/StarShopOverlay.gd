class_name StarShopOverlay
extends CanvasLayer

## StarShopOverlay - Dual-Economy Star Shop (Soul Coins Exchange + Sandbox Demo IAP)
## Dark-fantasy Neo-Geo modal matching MatchResultView styling.
## Supports Keyboard (WASD/IJKL/Arrows/Enter/F/Esc), Gamepad (D-Pad/LS/A/B), and Mouse.

signal stars_purchased(stars_added: int, newly_unlocked: Array[String])
signal shop_closed()

const ProgressionData = preload("res://src/core/CampaignProgressionData.gd")
const METAL_FONT: FontFile = preload("res://assets/fonts/MetalMania-Regular.ttf")

const PAYMENT_METHODS: Array[String] = ["QRIS", "E-Wallet", "Card"]

const STICK_ENGAGE: float = 0.58
const STICK_RELEASE: float = 0.32
const STICK_COOLDOWN_MS: int = 135

var _is_open: bool = false
var _context_hero: String = ""
var _selected_pack_id: String = ""
var _selected_payment_method: String = "QRIS"
var _stick_latched: Vector2i = Vector2i.ZERO
var _last_stick_ms: int = -999
var _toast_tween: Tween = null

# Core UI nodes
var _backdrop: ColorRect
var _main_panel: PanelContainer
var _title_lbl: Label
var _subtitle_lbl: Label
var _total_stars_lbl: Label
var _breakdown_lbl: Label
var _coins_lbl: Label
var _unlock_lbl: Label
var _unlock_bar: ProgressBar

var _coin_section_hdr: Label
var _coin_cards_row: HBoxContainer
var _coin_buttons: Array[Button] = []

var _iap_section_hdr: Label
var _iap_cards_row: HBoxContainer
var _iap_buttons: Array[Button] = []

var _toast_panel: PanelContainer
var _toast_lbl: Label

var _history_hdr: Label
var _history_lbl: Label
var _btn_reset: Button
var _btn_close: Button

# Checkout sub-modal
var _checkout_backdrop: ColorRect
var _checkout_title_lbl: Label
var _checkout_pack_lbl: Label
var _checkout_method_hdr: Label
var _method_buttons: Array[Button] = []
var _checkout_disclaimer_lbl: Label
var _btn_checkout_confirm: Button
var _btn_checkout_cancel: Button

# Reset confirm sub-modal
var _reset_backdrop: ColorRect
var _reset_msg_lbl: Label
var _btn_reset_yes: Button
var _btn_reset_no: Button

var _ui_built: bool = false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and not lm.locale_changed.is_connected(_on_locale_changed):
		lm.locale_changed.connect(_on_locale_changed)


func _exit_tree() -> void:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and lm.locale_changed.is_connected(_on_locale_changed):
		lm.locale_changed.disconnect(_on_locale_changed)


func _on_locale_changed(_locale: String) -> void:
	if _ui_built:
		_refresh_texts()
		_refresh_state()


func open_shop(focus_context_hero: String = "") -> void:
	if not _ui_built:
		_build_ui()
	_context_hero = focus_context_hero.strip_edges().to_lower()
	_is_open = true
	visible = true
	_checkout_backdrop.visible = false
	_reset_backdrop.visible = false
	_toast_panel.visible = false
	_refresh_texts()
	_refresh_state()

	_main_panel.pivot_offset = _main_panel.size * 0.5
	_main_panel.scale = Vector2(0.95, 0.95)
	_main_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_main_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_main_panel, "modulate:a", 1.0, 0.14)

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
		am.suppress_select_for(100)

	if not _iap_buttons.is_empty():
		_iap_buttons[0].grab_focus()
	elif not _coin_buttons.is_empty():
		_coin_buttons[0].grab_focus()
	elif _btn_close:
		_btn_close.grab_focus()


func close_shop() -> void:
	if not _is_open:
		return
	_is_open = false
	_checkout_backdrop.visible = false
	_reset_backdrop.visible = false
	visible = false
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	shop_closed.emit()


func is_open() -> bool:
	return _is_open


func _is_id() -> bool:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("get_locale"):
		return String(lm.call("get_locale")) == "id"
	return TranslationServer.get_locale().to_lower().begins_with("id")


func _make_style(bg: Color, border: Color, border_w: int = 2, radius: int = 8, shadow_alpha: float = 0.45) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	if shadow_alpha > 0.0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, shadow_alpha)
		sb.shadow_size = 8
	return sb


func _style_button(btn: Button, bg: Color, border: Color, hover_bg: Color, hover_border: Color, radius: int = 8) -> void:
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 2, radius, 0.3))
	btn.add_theme_stylebox_override("hover", _make_style(hover_bg, hover_border, 2, radius, 0.45))
	btn.add_theme_stylebox_override("focus", _make_style(hover_bg, Color(1.0, 0.90, 0.42, 1.0), 3, radius, 0.55))
	btn.add_theme_stylebox_override("pressed", _make_style(hover_bg.darkened(0.18), hover_border, 2, radius, 0.2))
	btn.add_theme_stylebox_override("disabled", _make_style(Color(0.09, 0.09, 0.12, 0.72), Color(0.28, 0.28, 0.34, 0.6), 1, radius, 0.0))


func _build_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.015, 0.018, 0.04, 0.88)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(center)

	_main_panel = PanelContainer.new()
	_main_panel.name = "MainPanel"
	_main_panel.custom_minimum_size = Vector2(1060.0, 628.0)
	_main_panel.add_theme_stylebox_override("panel", _make_style(Color(0.055, 0.06, 0.10, 0.98), Color(0.92, 0.74, 0.28, 0.95), 3, 12, 0.75))
	center.add_child(_main_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_main_panel.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	margin.add_child(root_vb)

	# --- HEADER ---
	var header_hb := HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 16)
	root_vb.add_child(header_hb)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	header_hb.add_child(title_vb)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_override("font", METAL_FONT)
	_title_lbl.add_theme_font_size_override("font_size", 32)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.28))
	title_vb.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.add_theme_font_size_override("font_size", 13)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	title_vb.add_child(_subtitle_lbl)

	# Economy Pills
	var econ_hb := HBoxContainer.new()
	econ_hb.add_theme_constant_override("separation", 10)
	econ_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header_hb.add_child(econ_hb)

	var stars_pill := PanelContainer.new()
	stars_pill.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.09, 0.04, 0.95), Color(1.0, 0.82, 0.25, 0.9), 2, 8, 0.25))
	econ_hb.add_child(stars_pill)
	var sp_m := MarginContainer.new()
	sp_m.add_theme_constant_override("margin_left", 12)
	sp_m.add_theme_constant_override("margin_right", 12)
	sp_m.add_theme_constant_override("margin_top", 5)
	sp_m.add_theme_constant_override("margin_bottom", 5)
	stars_pill.add_child(sp_m)
	var sp_vb := VBoxContainer.new()
	sp_vb.add_theme_constant_override("separation", 0)
	sp_m.add_child(sp_vb)
	_total_stars_lbl = Label.new()
	_total_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_total_stars_lbl.add_theme_font_override("font", METAL_FONT)
	_total_stars_lbl.add_theme_font_size_override("font_size", 20)
	_total_stars_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	sp_vb.add_child(_total_stars_lbl)
	_breakdown_lbl = Label.new()
	_breakdown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_breakdown_lbl.add_theme_font_size_override("font_size", 10)
	_breakdown_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.56))
	sp_vb.add_child(_breakdown_lbl)

	var coins_pill := PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.10, 0.14, 0.95), Color(0.28, 0.82, 1.0, 0.9), 2, 8, 0.25))
	econ_hb.add_child(coins_pill)
	var cp_m := MarginContainer.new()
	cp_m.add_theme_constant_override("margin_left", 12)
	cp_m.add_theme_constant_override("margin_right", 12)
	cp_m.add_theme_constant_override("margin_top", 8)
	cp_m.add_theme_constant_override("margin_bottom", 8)
	coins_pill.add_child(cp_m)
	_coins_lbl = Label.new()
	_coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins_lbl.add_theme_font_override("font", METAL_FONT)
	_coins_lbl.add_theme_font_size_override("font_size", 20)
	_coins_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
	cp_m.add_child(_coins_lbl)

	# Next Unlock Progress Bar
	var unlock_box := PanelContainer.new()
	unlock_box.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.08, 0.13, 0.92), Color(0.36, 0.34, 0.48, 0.75), 1, 6, 0.0))
	root_vb.add_child(unlock_box)
	var ub_m := MarginContainer.new()
	ub_m.add_theme_constant_override("margin_left", 14)
	ub_m.add_theme_constant_override("margin_right", 14)
	ub_m.add_theme_constant_override("margin_top", 6)
	ub_m.add_theme_constant_override("margin_bottom", 6)
	unlock_box.add_child(ub_m)
	var ub_hb := HBoxContainer.new()
	ub_hb.add_theme_constant_override("separation", 14)
	ub_m.add_child(ub_hb)

	_unlock_lbl = Label.new()
	_unlock_lbl.custom_minimum_size = Vector2(300.0, 0.0)
	_unlock_lbl.add_theme_font_size_override("font_size", 13)
	_unlock_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.62))
	ub_hb.add_child(_unlock_lbl)

	_unlock_bar = ProgressBar.new()
	_unlock_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unlock_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_unlock_bar.custom_minimum_size = Vector2(0.0, 14.0)
	_unlock_bar.show_percentage = false
	_unlock_bar.add_theme_stylebox_override("background", _make_style(Color(0.03, 0.03, 0.06, 1.0), Color(0.32, 0.30, 0.42, 0.7), 1, 4, 0.0))
	_unlock_bar.add_theme_stylebox_override("fill", _make_style(Color(0.96, 0.76, 0.22, 1.0), Color(1.0, 0.90, 0.50, 0.9), 0, 4, 0.0))
	ub_hb.add_child(_unlock_bar)

	# --- TOAST BANNER ---
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.18, 0.10, 0.96), Color(0.35, 0.95, 0.52, 0.95), 2, 6, 0.3))
	root_vb.add_child(_toast_panel)
	var tm := MarginContainer.new()
	tm.add_theme_constant_override("margin_left", 14)
	tm.add_theme_constant_override("margin_right", 14)
	tm.add_theme_constant_override("margin_top", 5)
	tm.add_theme_constant_override("margin_bottom", 5)
	_toast_panel.add_child(tm)
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 14)
	_toast_lbl.add_theme_color_override("font_color", Color.WHITE)
	tm.add_child(_toast_lbl)

	# --- SECTION 1: SOUL COIN EXCHANGE ---
	_coin_section_hdr = Label.new()
	_coin_section_hdr.add_theme_font_override("font", METAL_FONT)
	_coin_section_hdr.add_theme_font_size_override("font_size", 18)
	_coin_section_hdr.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0))
	root_vb.add_child(_coin_section_hdr)

	_coin_cards_row = HBoxContainer.new()
	_coin_cards_row.add_theme_constant_override("separation", 14)
	root_vb.add_child(_coin_cards_row)

	var am := get_node_or_null("/root/AudioManager")
	for offer in ProgressionData.COIN_STAR_OFFERS:
		var offer_id := str(offer.get("id", ""))
		var btn := _create_coin_offer_card(offer)
		btn.pressed.connect(func(): _on_buy_coin_offer(offer_id))
		if am:
			am.wire_button_sfx(btn, "", true)
		_coin_cards_row.add_child(btn)
		_coin_buttons.append(btn)

	# --- SECTION 2: SANDBOX IAP STAR PACKAGES ---
	var iap_hdr_hb := HBoxContainer.new()
	iap_hdr_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(iap_hdr_hb)

	_iap_section_hdr = Label.new()
	_iap_section_hdr.add_theme_font_override("font", METAL_FONT)
	_iap_section_hdr.add_theme_font_size_override("font_size", 18)
	_iap_section_hdr.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	iap_hdr_hb.add_child(_iap_section_hdr)

	var demo_pill := PanelContainer.new()
	demo_pill.add_theme_stylebox_override("panel", _make_style(Color(0.22, 0.12, 0.05, 0.92), Color(1.0, 0.65, 0.22, 0.85), 1, 4, 0.0))
	iap_hdr_hb.add_child(demo_pill)
	var dp_m := MarginContainer.new()
	dp_m.add_theme_constant_override("margin_left", 8)
	dp_m.add_theme_constant_override("margin_right", 8)
	dp_m.add_theme_constant_override("margin_top", 2)
	dp_m.add_theme_constant_override("margin_bottom", 2)
	demo_pill.add_child(dp_m)
	var dp_lbl := Label.new()
	dp_lbl.name = "DemoBadgeLbl"
	dp_lbl.text = tr("SHOP_DEMO_BADGE")
	dp_lbl.add_theme_font_size_override("font_size", 10)
	dp_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	dp_m.add_child(dp_lbl)

	_iap_cards_row = HBoxContainer.new()
	_iap_cards_row.add_theme_constant_override("separation", 12)
	root_vb.add_child(_iap_cards_row)

	for pack in ProgressionData.IAP_STAR_PACKAGES:
		var pack_id := str(pack.get("id", ""))
		var btn := _create_iap_package_card(pack)
		btn.pressed.connect(func(): _open_checkout_modal(pack_id))
		if am:
			am.wire_button_sfx(btn, "", true)
		_iap_cards_row.add_child(btn)
		_iap_buttons.append(btn)

	# --- FOOTER: HISTORY + RESET + CLOSE ---
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(spacer)

	var footer_hb := HBoxContainer.new()
	footer_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(footer_hb)

	var hist_panel := PanelContainer.new()
	hist_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hist_panel.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.045, 0.08, 0.9), Color(0.28, 0.30, 0.42, 0.7), 1, 6, 0.0))
	footer_hb.add_child(hist_panel)
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 12)
	hm.add_theme_constant_override("margin_right", 12)
	hm.add_theme_constant_override("margin_top", 6)
	hm.add_theme_constant_override("margin_bottom", 6)
	hist_panel.add_child(hm)
	var h_vb := VBoxContainer.new()
	h_vb.add_theme_constant_override("separation", 2)
	hm.add_child(h_vb)
	_history_hdr = Label.new()
	_history_hdr.add_theme_font_size_override("font_size", 11)
	_history_hdr.add_theme_color_override("font_color", Color(0.88, 0.78, 0.45))
	h_vb.add_child(_history_hdr)
	_history_lbl = Label.new()
	_history_lbl.add_theme_font_size_override("font_size", 11)
	_history_lbl.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
	_history_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_vb.add_child(_history_lbl)

	var actions_vb := VBoxContainer.new()
	actions_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	actions_vb.add_theme_constant_override("separation", 6)
	footer_hb.add_child(actions_vb)

	_btn_close = Button.new()
	_btn_close.custom_minimum_size = Vector2(210.0, 38.0)
	_btn_close.add_theme_font_override("font", METAL_FONT)
	_btn_close.add_theme_font_size_override("font_size", 17)
	_style_button(_btn_close, Color(0.14, 0.10, 0.12, 0.96), Color(0.86, 0.68, 0.28, 0.9), Color(0.24, 0.16, 0.18, 0.98), Color(1.0, 0.86, 0.40, 1.0))
	_btn_close.pressed.connect(close_shop)
	if am:
		am.wire_button_sfx(_btn_close, "", true)
	actions_vb.add_child(_btn_close)

	_btn_reset = Button.new()
	_btn_reset.custom_minimum_size = Vector2(210.0, 28.0)
	_btn_reset.add_theme_font_size_override("font_size", 11)
	_style_button(_btn_reset, Color(0.18, 0.06, 0.07, 0.92), Color(0.72, 0.24, 0.24, 0.85), Color(0.28, 0.09, 0.10, 0.98), Color(1.0, 0.42, 0.36, 1.0), 6)
	_btn_reset.pressed.connect(_open_reset_modal)
	if am:
		am.wire_button_sfx(_btn_reset, "", true)
	actions_vb.add_child(_btn_reset)

	_wire_main_focus()
	_build_checkout_modal()
	_build_reset_modal()


func _create_coin_offer_card(offer: Dictionary) -> Button:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, 88.0)
	btn.set_meta("offer_id", str(offer.get("id", "")))
	_style_button(btn, Color(0.06, 0.11, 0.16, 0.95), Color(0.26, 0.72, 0.95, 0.85), Color(0.10, 0.18, 0.25, 0.98), Color(0.45, 0.92, 1.0, 1.0))

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	btn.add_child(m)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 12)
	m.add_child(hb)

	var star_lbl := Label.new()
	star_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_lbl.text = "★ +%d" % int(offer.get("stars", 1))
	star_lbl.add_theme_font_override("font", METAL_FONT)
	star_lbl.add_theme_font_size_override("font_size", 30)
	star_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.26))
	star_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(star_lbl)

	var info_vb := VBoxContainer.new()
	info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(info_vb)

	var title := Label.new()
	title.name = "OfferTitle"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color.WHITE)
	info_vb.add_child(title)

	var badge_str := str(offer.get("badge", ""))
	if not badge_str.is_empty():
		var badge := Label.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.text = badge_str
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_color_override("font_color", Color(0.38, 0.95, 0.58))
		info_vb.add_child(badge)

	var price := Label.new()
	price.name = "OfferPrice"
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price.text = "%d COINS" % int(offer.get("coin_cost", 0))
	price.add_theme_font_override("font", METAL_FONT)
	price.add_theme_font_size_override("font_size", 19)
	price.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(price)

	return btn


func _create_iap_package_card(pack: Dictionary) -> Button:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, 146.0)
	var pack_id := str(pack.get("id", ""))
	btn.set_meta("pack_id", pack_id)
	var is_sovereign := (pack_id == "iap_sovereign")
	var border_col := Color(0.95, 0.72, 0.20, 0.98) if is_sovereign else Color(0.68, 0.54, 0.28, 0.85)
	var bg_col := Color(0.14, 0.09, 0.04, 0.96) if is_sovereign else Color(0.08, 0.075, 0.13, 0.96)
	_style_button(btn, bg_col, border_col, bg_col.lightened(0.12), Color(1.0, 0.88, 0.40, 1.0))

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	btn.add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	m.add_child(vb)

	var badge_str := str(pack.get("badge", ""))
	var badge := Label.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.text = badge_str if not badge_str.is_empty() else " "
	badge.add_theme_font_size_override("font_size", 10)
	badge.add_theme_color_override("font_color", Color(1.0, 0.78, 0.22) if is_sovereign else Color(0.40, 0.95, 0.58))
	vb.add_child(badge)

	var star_lbl := Label.new()
	star_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_lbl.text = "★ +%d" % int(pack.get("stars", 0))
	star_lbl.add_theme_font_override("font", METAL_FONT)
	star_lbl.add_theme_font_size_override("font_size", 28)
	star_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.26))
	vb.add_child(star_lbl)

	var name_lbl := Label.new()
	name_lbl.name = "PackTitle"
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	vb.add_child(name_lbl)

	var price_lbl := Label.new()
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_lbl.text = str(pack.get("price_idr", ""))
	price_lbl.add_theme_font_override("font", METAL_FONT)
	price_lbl.add_theme_font_size_override("font_size", 18)
	price_lbl.add_theme_color_override("font_color", Color(0.42, 0.95, 0.62) if not is_sovereign else Color(1.0, 0.85, 0.35))
	vb.add_child(price_lbl)

	return btn


func _wire_main_focus() -> void:
	var c_count := _coin_buttons.size()
	var i_count := _iap_buttons.size()
	for i in range(c_count):
		var b := _coin_buttons[i]
		b.focus_neighbor_left = _coin_buttons[(i + c_count - 1) % c_count].get_path()
		b.focus_neighbor_right = _coin_buttons[(i + 1) % c_count].get_path()
		if i_count > 0:
			var down_idx := clampi(i * 2, 0, i_count - 1)
			b.focus_neighbor_bottom = _iap_buttons[down_idx].get_path()
		if _btn_close:
			b.focus_neighbor_top = _btn_close.get_path()

	for i in range(i_count):
		var b := _iap_buttons[i]
		b.focus_neighbor_left = _iap_buttons[(i + i_count - 1) % i_count].get_path()
		b.focus_neighbor_right = _iap_buttons[(i + 1) % i_count].get_path()
		if c_count > 0:
			var up_idx := clampi(i / 2, 0, c_count - 1)
			b.focus_neighbor_top = _coin_buttons[up_idx].get_path()
		if _btn_close and _btn_reset:
			b.focus_neighbor_bottom = (_btn_reset if i == i_count - 1 else _btn_close).get_path()

	if _btn_close:
		if i_count > 0:
			_btn_close.focus_neighbor_top = _iap_buttons[i_count - 1].get_path()
		if _btn_reset:
			_btn_close.focus_neighbor_bottom = _btn_reset.get_path()
			_btn_reset.focus_neighbor_top = _btn_close.get_path()
			if c_count > 0:
				_btn_reset.focus_neighbor_bottom = _coin_buttons[0].get_path()


func _build_checkout_modal() -> void:
	_checkout_backdrop = ColorRect.new()
	_checkout_backdrop.name = "CheckoutModal"
	_checkout_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_checkout_backdrop.color = Color(0.01, 0.012, 0.03, 0.86)
	_checkout_backdrop.visible = false
	_backdrop.add_child(_checkout_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_checkout_backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 320.0)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.065, 0.11, 0.99), Color(1.0, 0.82, 0.28, 0.98), 3, 12, 0.8))
	center.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)

	_checkout_title_lbl = Label.new()
	_checkout_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_checkout_title_lbl.add_theme_font_override("font", METAL_FONT)
	_checkout_title_lbl.add_theme_font_size_override("font_size", 26)
	_checkout_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.30))
	vb.add_child(_checkout_title_lbl)

	_checkout_pack_lbl = Label.new()
	_checkout_pack_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_checkout_pack_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_checkout_pack_lbl.add_theme_font_size_override("font_size", 16)
	_checkout_pack_lbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(_checkout_pack_lbl)

	_checkout_method_hdr = Label.new()
	_checkout_method_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_checkout_method_hdr.add_theme_font_size_override("font_size", 13)
	_checkout_method_hdr.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92))
	vb.add_child(_checkout_method_hdr)

	var meth_hb := HBoxContainer.new()
	meth_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	meth_hb.add_theme_constant_override("separation", 10)
	vb.add_child(meth_hb)

	var am := get_node_or_null("/root/AudioManager")
	for method_name in PAYMENT_METHODS:
		var mb := Button.new()
		mb.text = method_name
		mb.custom_minimum_size = Vector2(130.0, 38.0)
		mb.set_meta("method_name", method_name)
		mb.pressed.connect(func(): _select_payment_method(method_name))
		if am:
			am.wire_button_sfx(mb, "", true)
		meth_hb.add_child(mb)
		_method_buttons.append(mb)

	_checkout_disclaimer_lbl = Label.new()
	_checkout_disclaimer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_checkout_disclaimer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_checkout_disclaimer_lbl.add_theme_font_size_override("font_size", 12)
	_checkout_disclaimer_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.34))
	vb.add_child(_checkout_disclaimer_lbl)

	var btn_hb := HBoxContainer.new()
	btn_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hb.add_theme_constant_override("separation", 16)
	vb.add_child(btn_hb)

	_btn_checkout_confirm = Button.new()
	_btn_checkout_confirm.custom_minimum_size = Vector2(200.0, 44.0)
	_btn_checkout_confirm.add_theme_font_override("font", METAL_FONT)
	_btn_checkout_confirm.add_theme_font_size_override("font_size", 18)
	_style_button(_btn_checkout_confirm, Color(0.10, 0.32, 0.16, 0.96), Color(0.35, 0.95, 0.50, 0.95), Color(0.16, 0.44, 0.22, 0.98), Color(0.55, 1.0, 0.65, 1.0))
	_btn_checkout_confirm.pressed.connect(_on_checkout_confirm)
	if am:
		am.wire_button_sfx(_btn_checkout_confirm, "", true)
	btn_hb.add_child(_btn_checkout_confirm)

	_btn_checkout_cancel = Button.new()
	_btn_checkout_cancel.custom_minimum_size = Vector2(150.0, 44.0)
	_btn_checkout_cancel.add_theme_font_override("font", METAL_FONT)
	_btn_checkout_cancel.add_theme_font_size_override("font_size", 18)
	_style_button(_btn_checkout_cancel, Color(0.18, 0.08, 0.10, 0.96), Color(0.75, 0.32, 0.34, 0.9), Color(0.28, 0.12, 0.14, 0.98), Color(1.0, 0.50, 0.45, 1.0))
	_btn_checkout_cancel.pressed.connect(_close_checkout_modal)
	if am:
		am.wire_button_sfx(_btn_checkout_cancel, "", true)
	btn_hb.add_child(_btn_checkout_cancel)

	# Focus neighbors inside checkout modal
	for i in range(_method_buttons.size()):
		var mb := _method_buttons[i]
		mb.focus_neighbor_left = _method_buttons[(i + _method_buttons.size() - 1) % _method_buttons.size()].get_path()
		mb.focus_neighbor_right = _method_buttons[(i + 1) % _method_buttons.size()].get_path()
		mb.focus_neighbor_bottom = (_btn_checkout_confirm if i < 2 else _btn_checkout_cancel).get_path()
		mb.focus_neighbor_top = _btn_checkout_confirm.get_path()
	_btn_checkout_confirm.focus_neighbor_right = _btn_checkout_cancel.get_path()
	_btn_checkout_confirm.focus_neighbor_left = _btn_checkout_cancel.get_path()
	_btn_checkout_confirm.focus_neighbor_top = _method_buttons[0].get_path()
	_btn_checkout_cancel.focus_neighbor_left = _btn_checkout_confirm.get_path()
	_btn_checkout_cancel.focus_neighbor_right = _btn_checkout_confirm.get_path()
	_btn_checkout_cancel.focus_neighbor_top = _method_buttons[_method_buttons.size() - 1].get_path()


func _build_reset_modal() -> void:
	_reset_backdrop = ColorRect.new()
	_reset_backdrop.name = "ResetConfirmModal"
	_reset_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reset_backdrop.color = Color(0.01, 0.01, 0.025, 0.88)
	_reset_backdrop.visible = false
	_backdrop.add_child(_reset_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reset_backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460.0, 210.0)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.045, 0.055, 0.99), Color(0.95, 0.32, 0.28, 0.95), 3, 12, 0.8))
	center.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	m.add_child(vb)

	_reset_msg_lbl = Label.new()
	_reset_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reset_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reset_msg_lbl.add_theme_font_size_override("font_size", 15)
	_reset_msg_lbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(_reset_msg_lbl)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	var am := get_node_or_null("/root/AudioManager")
	_btn_reset_yes = Button.new()
	_btn_reset_yes.custom_minimum_size = Vector2(140.0, 40.0)
	_style_button(_btn_reset_yes, Color(0.45, 0.08, 0.08, 0.96), Color(1.0, 0.38, 0.32, 0.95), Color(0.62, 0.12, 0.12, 0.98), Color(1.0, 0.65, 0.55, 1.0))
	_btn_reset_yes.pressed.connect(_on_reset_confirmed)
	if am:
		am.wire_button_sfx(_btn_reset_yes, "", true)
	hb.add_child(_btn_reset_yes)

	_btn_reset_no = Button.new()
	_btn_reset_no.custom_minimum_size = Vector2(140.0, 40.0)
	_style_button(_btn_reset_no, Color(0.10, 0.12, 0.18, 0.96), Color(0.65, 0.72, 0.85, 0.85), Color(0.18, 0.22, 0.30, 0.98), Color(0.95, 0.98, 1.0, 1.0))
	_btn_reset_no.pressed.connect(_close_reset_modal)
	if am:
		am.wire_button_sfx(_btn_reset_no, "", true)
	hb.add_child(_btn_reset_no)

	_btn_reset_yes.focus_neighbor_right = _btn_reset_no.get_path()
	_btn_reset_no.focus_neighbor_left = _btn_reset_yes.get_path()


func _refresh_texts() -> void:
	var is_id := _is_id()
	_title_lbl.text = tr("SHOP_TITLE")
	_subtitle_lbl.text = tr("SHOP_SUBTITLE")
	_coin_section_hdr.text = tr("SHOP_EXCHANGE_HEADER")
	_iap_section_hdr.text = tr("SHOP_IAP_HEADER")
	_history_hdr.text = tr("SHOP_HISTORY_HEADER")
	_btn_close.text = tr("SHOP_CLOSE") + " [ESC]"
	_btn_reset.text = tr("SHOP_RESET_BTN")

	_checkout_title_lbl.text = tr("SHOP_CHECKOUT_TITLE")
	_checkout_method_hdr.text = tr("SHOP_CHECKOUT_METHOD")
	_checkout_disclaimer_lbl.text = tr("SHOP_CHECKOUT_DISCLAIMER")
	_btn_checkout_confirm.text = tr("SHOP_CONFIRM_PAY")
	_btn_checkout_cancel.text = tr("SHOP_CANCEL")

	_reset_msg_lbl.text = tr("SHOP_RESET_CONFIRM")
	_btn_reset_yes.text = tr("UI_YES")
	_btn_reset_no.text = tr("UI_NO")

	for btn in _coin_buttons:
		var offer := ProgressionData.get_coin_offer(str(btn.get_meta("offer_id", "")))
		var t_lbl := btn.find_child("OfferTitle", true, false) as Label
		if t_lbl:
			t_lbl.text = str(offer.get("title_id" if is_id else "title_en", ""))

	for btn in _iap_buttons:
		var pack := ProgressionData.get_iap_package(str(btn.get_meta("pack_id", "")))
		var t_lbl := btn.find_child("PackTitle", true, false) as Label
		if t_lbl:
			t_lbl.text = str(pack.get("title_id" if is_id else "title_en", ""))


func _refresh_state() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if not sm:
		return

	var earned: int = sm.get_total_earned_stars()
	var purchased: int = sm.get_purchased_stars()
	var total: int = sm.get_total_stars()
	var coins: int = sm.get_soul_coins()

	_total_stars_lbl.text = "★ %d" % total
	_breakdown_lbl.text = ("%d Main + %d Beli" if _is_id() else "%d Earned + %d Bought") % [earned, purchased]
	_coins_lbl.text = "◈ %d" % coins

	var info: Dictionary = sm.get_next_locked_hero_info()
	if bool(info.get("has_locked", false)):
		var h_id := str(info.get("hero_id", ""))
		var h_name := str(sm.get_hero_meta(h_id).get("name", h_id.to_upper()))
		var req := int(info.get("required_stars", 18))
		var cur := int(info.get("current_stars", 0))
		_unlock_lbl.text = tr("LS_NEXT_UNLOCK") % [h_name, cur, req]
		_unlock_bar.max_value = maxf(1.0, float(req))
		_unlock_bar.value = clampf(float(cur), 0.0, float(req))
	else:
		_unlock_lbl.text = tr("LS_ALL_UNLOCKED")
		_unlock_bar.max_value = 100.0
		_unlock_bar.value = 100.0

	# Coin buttons visual affordance
	for btn in _coin_buttons:
		var offer := ProgressionData.get_coin_offer(str(btn.get_meta("offer_id", "")))
		var cost := int(offer.get("coin_cost", 0))
		var p_lbl := btn.find_child("OfferPrice", true, false) as Label
		if p_lbl:
			p_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0) if coins >= cost else Color(1.0, 0.42, 0.36))

	# History preview (last 3 entries, newest first)
	var history: Array = sm.get_purchase_history()
	if history.is_empty():
		_history_lbl.text = tr("SHOP_HISTORY_EMPTY")
	else:
		var lines: Array[String] = []
		var start_idx := maxi(0, history.size() - 3)
		for i in range(history.size() - 1, start_idx - 1, -1):
			var rec: Dictionary = history[i]
			lines.append("• %s (+%d★) — %s [%s]" % [
				str(rec.get("label", "")),
				int(rec.get("stars", 0)),
				str(rec.get("price_display", "")),
				str(rec.get("method", ""))
			])
		_history_lbl.text = "\n".join(lines)


func _show_toast(msg: String, is_error: bool = false) -> void:
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_lbl.text = msg
	if is_error:
		_toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.24, 0.06, 0.07, 0.96), Color(1.0, 0.35, 0.30, 0.95), 2, 6, 0.3))
	else:
		_toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.20, 0.10, 0.96), Color(0.35, 0.95, 0.52, 0.95), 2, 6, 0.3))
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(func(): _toast_panel.visible = false)


func _format_unlocked_names(unlocked_ids: Array) -> String:
	var sm := get_node_or_null("/root/SaveManager")
	var names: Array[String] = []
	for uid in unlocked_ids:
		var sid := str(uid)
		names.append(str(sm.get_hero_meta(sid).get("name", sid.to_upper())) if sm else sid.to_upper())
	return ", ".join(names)


func _on_buy_coin_offer(offer_id: String) -> void:
	var sm := get_node_or_null("/root/SaveManager")
	var am := get_node_or_null("/root/AudioManager")
	if not sm:
		return
	var res: Dictionary = sm.buy_stars_with_coins(offer_id)
	if not bool(res.get("ok", false)):
		if am:
			am.play_sfx("error")
		_show_toast(tr("SHOP_INSUFFICIENT_COINS"), true)
		return

	if am:
		am.play_sfx("confirm")
	var stars_added := int(res.get("stars_added", 0))
	var unlocked: Array[String] = []
	for uid in res.get("newly_unlocked_heroes", []):
		unlocked.append(str(uid))

	var msg := "%s (+%d★)" % [tr("SHOP_SUCCESS_TITLE"), stars_added]
	if not unlocked.is_empty():
		msg += "  •  " + (tr("RES_HERO_UNLOCKED") % _format_unlocked_names(unlocked))
	_show_toast(msg, false)
	_refresh_state()
	stars_purchased.emit(stars_added, unlocked)


func _open_checkout_modal(pack_id: String) -> void:
	var pack := ProgressionData.get_iap_package(pack_id)
	if pack.is_empty():
		return
	_selected_pack_id = pack_id
	var title := str(pack.get("title_id" if _is_id() else "title_en", pack_id))
	_checkout_pack_lbl.text = "%s\n★ +%d Stars  —  %s" % [title, int(pack.get("stars", 0)), str(pack.get("price_idr", ""))]
	_select_payment_method(_selected_payment_method)
	_checkout_backdrop.visible = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
		am.suppress_select_for(80)
	if _btn_checkout_confirm:
		_btn_checkout_confirm.grab_focus()


func _select_payment_method(method_name: String) -> void:
	_selected_payment_method = method_name
	for mb in _method_buttons:
		var is_sel := (str(mb.get_meta("method_name", "")) == method_name)
		if is_sel:
			_style_button(mb, Color(0.16, 0.14, 0.05, 0.98), Color(1.0, 0.85, 0.28, 1.0), Color(0.24, 0.20, 0.08, 1.0), Color(1.0, 0.92, 0.50, 1.0), 6)
		else:
			_style_button(mb, Color(0.08, 0.09, 0.14, 0.95), Color(0.36, 0.40, 0.52, 0.8), Color(0.14, 0.16, 0.24, 0.98), Color(0.75, 0.80, 0.95, 1.0), 6)


func _close_checkout_modal() -> void:
	_checkout_backdrop.visible = false
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
		am.suppress_select_for(80)
	if not _iap_buttons.is_empty():
		_iap_buttons[0].grab_focus()


func _on_checkout_confirm() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	var am := get_node_or_null("/root/AudioManager")
	if not sm:
		return
	var res: Dictionary = sm.buy_stars_iap_mock(_selected_pack_id, _selected_payment_method)
	_checkout_backdrop.visible = false
	if not bool(res.get("ok", false)):
		if am:
			am.play_sfx("error")
		return

	if am:
		am.play_sfx("confirm")
	var stars_added := int(res.get("stars_added", 0))
	var unlocked: Array[String] = []
	for uid in res.get("newly_unlocked_heroes", []):
		unlocked.append(str(uid))

	var msg := "%s (+%d★ via %s)" % [tr("SHOP_SUCCESS_TITLE"), stars_added, _selected_payment_method]
	if not unlocked.is_empty():
		msg += "  •  " + (tr("RES_HERO_UNLOCKED") % _format_unlocked_names(unlocked))
	_show_toast(msg, false)
	_refresh_state()
	stars_purchased.emit(stars_added, unlocked)
	if _btn_close:
		_btn_close.grab_focus()


func _open_reset_modal() -> void:
	_reset_backdrop.visible = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
		am.suppress_select_for(80)
	if _btn_reset_no:
		_btn_reset_no.grab_focus()


func _close_reset_modal() -> void:
	_reset_backdrop.visible = false
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
		am.suppress_select_for(80)
	if _btn_reset:
		_btn_reset.grab_focus()


func _on_reset_confirmed() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	var am := get_node_or_null("/root/AudioManager")
	if sm:
		sm.reset_all_story_progress()
	_reset_backdrop.visible = false
	if am:
		am.play_sfx("confirm")
	_show_toast("Demo progress reset." if not _is_id() else "Progres demo berhasil direset.", false)
	_refresh_state()
	stars_purchased.emit(0, [])
	if not _iap_buttons.is_empty():
		_iap_buttons[0].grab_focus()


func _input(event: InputEvent) -> void:
	if not _is_open:
		return

	if event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if m.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			if _handle_stick_hysteresis(m):
				get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE):
		if _reset_backdrop.visible:
			_close_reset_modal()
		elif _checkout_backdrop.visible:
			_close_checkout_modal()
		else:
			close_shop()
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
