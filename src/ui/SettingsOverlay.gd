class_name SettingsOverlay
extends Control

## Unified Dark-Fantasy Neo-Geo Settings & Controller Configuration UI for FALLEN.
## Shared between MainMenu and PauseMenu (PROCESS_MODE_ALWAYS so it works while paused).
## Tabs: 0 = AUDIO, 1 = DISPLAY, 2 = CONTROLS (P1/P2 Keyboard & P1/P2 Controller), 3 = GAMEPLAY.

signal closed

const SettingsManagerScript = preload("res://src/core/SettingsManager.gd")
const MetalFont: FontFile = preload("res://assets/fonts/MetalMania-Regular.ttf")
const HeaderCrestTex: Texture2D = preload("res://assets/ui/bingkai_headertitle.png")

const STICK_ENGAGE: float = 0.58
const STICK_RELEASE: float = 0.32
const STICK_COOLDOWN_MS: int = 135

enum TabId {
	AUDIO = 0,
	DISPLAY = 1,
	CONTROLS = 2,
	GAMEPLAY = 3
}

const CONTROL_PROFILES: Array[String] = [
	"keyboard_wasd",
	"keyboard_arrows",
	"joypad_p1",
	"joypad_p2"
]

var _sm: Node = null
var _active_tab: int = TabId.AUDIO
var _active_profile_idx: int = 0

# Pending display state (for Apply / Revert UX)
var _pending_fullscreen: bool = true
var _pending_res_idx: int = 0
var _pending_vsync: bool = true

# Rebind capture state
var _is_capturing: bool = false
var _capture_profile: String = ""
var _capture_action: String = ""
var _capture_return_btn: Button = null
var _post_modal_guard_sec: float = 0.0

# Reset confirmation modal state
var _is_reset_confirm_open: bool = false

# Analog stick Schmitt-trigger hysteresis
var _stick_latched: Dictionary = {}
var _last_nav_ms: int = -999

# Main UI nodes (constructed cleanly in _build_ui)
var _window_panel: PanelContainer
var _title_lbl: Label
var _device_badge_panel: PanelContainer
var _device_badge_lbl: Label
var _toast_lbl: Label
var _toast_tween: Tween

var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []

# Audio tab controls
var _audio_name_labels: Dictionary = {}
var _audio_sliders: Dictionary = {}
var _audio_val_labels: Dictionary = {}
var _audio_mute_btns: Dictionary = {}
var _audio_note_lbl: Label
var _is_refreshing_ui: bool = false
var _last_sfx_chime_ms: int = 0

# Display tab controls
var _disp_mode_lbl: Label
var _disp_mode_btn: Button
var _disp_res_lbl: Label
var _disp_res_btn: Button
var _disp_vsync_lbl: Label
var _disp_vsync_btn: Button
var _disp_apply_btn: Button
var _disp_revert_btn: Button
var _disp_note_lbl: Label

# Controls tab controls
var _ctrl_pad_status_lbl: Label
var _ctrl_feedback_lbl: Label
var _ctrl_profile_btns: Array[Button] = []
var _ctrl_grid: GridContainer
var _ctrl_rebind_btns: Array[Button] = []
var _ctrl_info_lbl: Label
var _ctrl_reset_profile_btn: Button

# Gameplay tab controls
var _gp_lang_lbl: Label
var _gp_lang_btn: Button
var _gp_stocks_lbl: Label
var _gp_stocks_btn: Button
var _gp_timer_lbl: Label
var _gp_timer_btn: Button
var _gp_regen_lbl: Label
var _gp_regen_btn: Button

# Footer controls
var _footer_hint_lbl: Label
var _btn_reset_all: Button
var _btn_close: Button

# Capture & Reset Confirmation modals
var _capture_backdrop: ColorRect
var _capture_title_lbl: Label
var _capture_prompt_lbl: Label
var _capture_cancel_lbl: Label

var _reset_backdrop: ColorRect
var _reset_title_lbl: Label
var _reset_msg_lbl: Label
var _reset_yes_btn: Button
var _reset_no_btn: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_sm()
	_build_ui()
	_connect_signals()
	refresh_all()

func _exit_tree() -> void:
	if _sm:
		if _sm.has_signal("controller_status_changed") and _sm.controller_status_changed.is_connected(_on_controller_status_changed):
			_sm.controller_status_changed.disconnect(_on_controller_status_changed)
		if _sm.has_signal("active_input_device_changed") and _sm.active_input_device_changed.is_connected(_on_active_device_changed):
			_sm.active_input_device_changed.disconnect(_on_active_device_changed)
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and lm.locale_changed.is_connected(_on_locale_changed):
		lm.locale_changed.disconnect(_on_locale_changed)

func _ensure_sm() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("ensure_settings_manager"):
		_sm = gm.call("ensure_settings_manager")
	else:
		_sm = get_node_or_null("/root/SettingsManager")

func _is_id() -> bool:
	return TranslationServer.get_locale().to_lower().begins_with("id")

func open_overlay(initial_tab: int = TabId.AUDIO) -> void:
	_ensure_sm()
	visible = true
	_is_capturing = false
	_is_reset_confirm_open = false
	_post_modal_guard_sec = 0.12
	_stick_latched.clear()
	if _capture_backdrop:
		_capture_backdrop.visible = false
	if _reset_backdrop:
		_reset_backdrop.visible = false
	_load_pending_display_from_sm()
	refresh_all()
	_select_tab(clampi(initial_tab, 0, 3), true)

func close_overlay() -> void:
	if _is_capturing:
		_cancel_rebind_capture()
	if _is_reset_confirm_open:
		_close_reset_confirm(false)
	visible = false
	closed.emit()

func _process(delta: float) -> void:
	if _post_modal_guard_sec > 0.0:
		_post_modal_guard_sec = maxf(0.0, _post_modal_guard_sec - delta)

func _connect_signals() -> void:
	if _sm:
		_sm.save_failed.connect(_show_save_error, CONNECT_DEFERRED)
		_sm.settings_changed.connect(_on_training_settings_changed)
		if _sm.has_signal("controller_status_changed") and not _sm.controller_status_changed.is_connected(_on_controller_status_changed):
			_sm.controller_status_changed.connect(_on_controller_status_changed)
		if _sm.has_signal("active_input_device_changed") and not _sm.active_input_device_changed.is_connected(_on_active_device_changed):
			_sm.active_input_device_changed.connect(_on_active_device_changed)
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and not lm.locale_changed.is_connected(_on_locale_changed):
		lm.locale_changed.connect(_on_locale_changed)

func _show_save_error() -> void:
	_show_toast("GAGAL MENYIMPAN PENGATURAN" if _is_id() else "COULD NOT SAVE SETTINGS", Color.SALMON)

func _on_locale_changed(_loc: String) -> void:
	refresh_all()

func _on_active_device_changed(_kind: String, _dev_id: int) -> void:
	_refresh_device_badges()
	_refresh_footer_hint()

func _on_controller_status_changed(device_id: int, connected: bool, device_name: String) -> void:
	_refresh_device_badges()
	_refresh_connected_pads()
	if not connected and _is_capturing and _capture_profile.begins_with("joypad"):
		_cancel_rebind_capture()
	var id_loc := _is_id()
	if connected:
		var nm := device_name if not device_name.is_empty() else "Gamepad"
		_show_toast(
			("CONTROLLER %d TERHUBUNG (%s)" if id_loc else "CONTROLLER %d CONNECTED (%s)") % [device_id + 1, nm],
			Color(0.38, 0.96, 0.54)
		)
	else:
		_show_toast(
			("CONTROLLER %d TERPUTUS — GUNAKAN KEYBOARD / SAMBUNGKAN ULANG" if id_loc else "CONTROLLER %d DISCONNECTED — RECONNECT OR USE KEYBOARD") % (device_id + 1),
			Color(1.0, 0.36, 0.36)
		)

func _show_toast(msg: String, col: Color) -> void:
	if not _toast_lbl:
		return
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_lbl.modulate.a = 1.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_toast_lbl, "modulate:a", 0.0, 0.45)

# ==============================================================================
# UI CONSTRUCTION (DARK FANTASY NEO-GEO THEME)
# ==============================================================================

func _build_ui() -> void:
	# Full-screen translucent obsidian backdrop
	var dim := ColorRect.new()
	dim.color = Color(0.016, 0.012, 0.024, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_window_panel = PanelContainer.new()
	_window_panel.custom_minimum_size = Vector2(1040.0, 636.0)
	_window_panel.add_theme_stylebox_override(
		"panel",
		_make_box(Color(0.052, 0.042, 0.068, 0.97), Color(0.86, 0.64, 0.22, 0.95), 2, 8, 22)
	)
	center.add_child(_window_panel)

	var win_margin := MarginContainer.new()
	win_margin.add_theme_constant_override("margin_left", 24)
	win_margin.add_theme_constant_override("margin_right", 24)
	win_margin.add_theme_constant_override("margin_top", 16)
	win_margin.add_theme_constant_override("margin_bottom", 16)
	_window_panel.add_child(win_margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	win_margin.add_child(root_vbox)

	# 1. HEADER BAR
	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 14)
	header_hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	root_vbox.add_child(header_hbox)

	var crest_holder := Control.new()
	crest_holder.custom_minimum_size = Vector2(310.0, 54.0)
	header_hbox.add_child(crest_holder)

	var crest_tex := TextureRect.new()
	crest_tex.texture = HeaderCrestTex
	crest_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crest_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crest_tex.modulate = Color(1.05, 0.94, 0.80, 0.95)
	crest_holder.add_child(crest_tex)

	_title_lbl = _make_label(28, Color(1.0, 0.86, 0.36), 4)
	_title_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crest_holder.add_child(_title_lbl)

	_toast_lbl = _make_label(14, Color(1.0, 0.84, 0.38), 2)
	_toast_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	header_hbox.add_child(_toast_lbl)

	_device_badge_panel = PanelContainer.new()
	_device_badge_panel.add_theme_stylebox_override(
		"panel",
		_make_box(Color(0.08, 0.07, 0.11, 0.95), Color(0.54, 0.44, 0.26, 0.85), 1, 5, 0)
	)
	header_hbox.add_child(_device_badge_panel)

	var db_margin := MarginContainer.new()
	db_margin.add_theme_constant_override("margin_left", 12)
	db_margin.add_theme_constant_override("margin_right", 12)
	db_margin.add_theme_constant_override("margin_top", 6)
	db_margin.add_theme_constant_override("margin_bottom", 6)
	_device_badge_panel.add_child(db_margin)

	_device_badge_lbl = _make_label(13, Color(0.92, 0.86, 0.68), 2)
	db_margin.add_child(_device_badge_lbl)

	# 2. CATEGORY TAB BAR
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 10)
	root_vbox.add_child(tab_bar)

	_tab_buttons.clear()
	for i in range(4):
		var tbtn := Button.new()
		tbtn.custom_minimum_size = Vector2(0.0, 42.0)
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(tbtn, false, false)
		var tab_idx := i
		tbtn.pressed.connect(func(): _select_tab(tab_idx, true))
		_wire_sfx(tbtn, "confirm")
		tab_bar.add_child(tbtn)
		_tab_buttons.append(tbtn)

	# 3. CONTENT CHAMBER
	var chamber := PanelContainer.new()
	chamber.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chamber.add_theme_stylebox_override(
		"panel",
		_make_box(Color(0.036, 0.028, 0.048, 0.94), Color(0.46, 0.34, 0.22, 0.72), 1, 6, 0)
	)
	root_vbox.add_child(chamber)

	var chamber_margin := MarginContainer.new()
	chamber_margin.add_theme_constant_override("margin_left", 22)
	chamber_margin.add_theme_constant_override("margin_right", 22)
	chamber_margin.add_theme_constant_override("margin_top", 16)
	chamber_margin.add_theme_constant_override("margin_bottom", 16)
	chamber.add_child(chamber_margin)

	_tab_pages.clear()
	var page_audio := _build_audio_page()
	var page_display := _build_display_page()
	var page_controls := _build_controls_page()
	var page_gameplay := _build_gameplay_page()
	for pg in [page_audio, page_display, page_controls, page_gameplay]:
		chamber_margin.add_child(pg)
		_tab_pages.append(pg)

	# 4. FOOTER BAR
	var footer_hbox := HBoxContainer.new()
	footer_hbox.add_theme_constant_override("separation", 14)
	footer_hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	root_vbox.add_child(footer_hbox)

	_footer_hint_lbl = _make_label(13, Color(0.76, 0.72, 0.66), 2)
	_footer_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer_hbox.add_child(_footer_hint_lbl)

	_btn_reset_all = Button.new()
	_btn_reset_all.custom_minimum_size = Vector2(215.0, 42.0)
	_style_button(_btn_reset_all, false, true)
	_btn_reset_all.pressed.connect(_open_reset_confirm)
	_wire_sfx(_btn_reset_all, "confirm")
	footer_hbox.add_child(_btn_reset_all)

	_btn_close = Button.new()
	_btn_close.custom_minimum_size = Vector2(155.0, 42.0)
	_style_button(_btn_close, true, false)
	_btn_close.pressed.connect(_on_close_pressed)
	_wire_sfx(_btn_close, "back")
	footer_hbox.add_child(_btn_close)

	# 5. SUB-MODALS (Rebind Capture + Reset All Confirmation)
	_build_capture_modal()
	_build_reset_confirm_modal()

func _build_audio_page() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)

	var buses := ["Master", "BGM", "SFX"]
	for bus_key: String in buses:
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override(
			"panel",
			_make_box(Color(0.06, 0.05, 0.08, 0.92), Color(0.42, 0.34, 0.24, 0.65), 1, 5, 0)
		)
		vb.add_child(row_panel)

		var rm := MarginContainer.new()
		rm.add_theme_constant_override("margin_left", 16)
		rm.add_theme_constant_override("margin_right", 16)
		rm.add_theme_constant_override("margin_top", 12)
		rm.add_theme_constant_override("margin_bottom", 12)
		row_panel.add_child(rm)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 18)
		rm.add_child(hb)

		var nm_lbl := _make_label(19, Color(0.96, 0.92, 0.82), 3)
		nm_lbl.custom_minimum_size = Vector2(210.0, 0.0)
		hb.add_child(nm_lbl)
		_audio_name_labels[bus_key] = nm_lbl

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size = Vector2(360.0, 28.0)
		slider.focus_mode = Control.FOCUS_ALL
		var b_name := bus_key
		slider.value_changed.connect(func(v: float): _on_audio_slider_changed(b_name, v))
		slider.focus_entered.connect(func(): _play_select_sfx())
		hb.add_child(slider)
		_audio_sliders[bus_key] = slider

		var val_lbl := _make_label(19, Color(1.0, 0.86, 0.38), 3)
		val_lbl.custom_minimum_size = Vector2(90.0, 0.0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hb.add_child(val_lbl)
		_audio_val_labels[bus_key] = val_lbl

	# Quick-Mute Toggle Row
	var mute_row := HBoxContainer.new()
	mute_row.add_theme_constant_override("separation", 14)
	vb.add_child(mute_row)

	for bus_key: String in buses:
		var mbtn := Button.new()
		mbtn.custom_minimum_size = Vector2(0.0, 42.0)
		mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b_name := bus_key
		mbtn.pressed.connect(func(): _on_toggle_bus_mute(b_name))
		_wire_sfx(mbtn, "confirm")
		mute_row.add_child(mbtn)
		_audio_mute_btns[bus_key] = mbtn

	_audio_note_lbl = _make_label(14, Color(0.74, 0.70, 0.64), 2)
	_audio_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_audio_note_lbl)
	return vb

func _build_display_page() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)

	var r1 := _make_setting_row(vb)
	_disp_mode_lbl = r1["label"]
	_disp_mode_btn = r1["button"]
	_disp_mode_btn.pressed.connect(func(): _step_display_mode(1))

	var r2 := _make_setting_row(vb)
	_disp_res_lbl = r2["label"]
	_disp_res_btn = r2["button"]
	_disp_res_btn.pressed.connect(func(): _step_display_resolution(1))

	var r3 := _make_setting_row(vb)
	_disp_vsync_lbl = r3["label"]
	_disp_vsync_btn = r3["button"]
	_disp_vsync_btn.pressed.connect(func(): _step_display_vsync())

	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 18)
	vb.add_child(action_row)

	_disp_apply_btn = Button.new()
	_disp_apply_btn.custom_minimum_size = Vector2(270.0, 44.0)
	_style_button(_disp_apply_btn, true, false)
	_disp_apply_btn.pressed.connect(_apply_pending_display)
	_wire_sfx(_disp_apply_btn, "confirm")
	action_row.add_child(_disp_apply_btn)

	_disp_revert_btn = Button.new()
	_disp_revert_btn.custom_minimum_size = Vector2(210.0, 44.0)
	_style_button(_disp_revert_btn, false, false)
	_disp_revert_btn.pressed.connect(_revert_pending_display)
	_wire_sfx(_disp_revert_btn, "back")
	action_row.add_child(_disp_revert_btn)

	_disp_note_lbl = _make_label(14, Color(0.74, 0.70, 0.64), 2)
	_disp_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_disp_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_disp_note_lbl)
	return vb

func _build_controls_page() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)

	# Connected Controllers & Validation Feedback Strip
	var status_panel := PanelContainer.new()
	status_panel.add_theme_stylebox_override(
		"panel",
		_make_box(Color(0.065, 0.05, 0.085, 0.94), Color(0.55, 0.42, 0.24, 0.75), 1, 5, 0)
	)
	vb.add_child(status_panel)

	var sm_m := MarginContainer.new()
	sm_m.add_theme_constant_override("margin_left", 14)
	sm_m.add_theme_constant_override("margin_right", 14)
	sm_m.add_theme_constant_override("margin_top", 7)
	sm_m.add_theme_constant_override("margin_bottom", 7)
	status_panel.add_child(sm_m)

	var status_vb := VBoxContainer.new()
	status_vb.add_theme_constant_override("separation", 2)
	sm_m.add_child(status_vb)

	_ctrl_pad_status_lbl = _make_label(14, Color(0.92, 0.86, 0.66), 2)
	_ctrl_pad_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_vb.add_child(_ctrl_pad_status_lbl)

	_ctrl_feedback_lbl = _make_label(13, Color(0.76, 0.82, 0.90), 2)
	status_vb.add_child(_ctrl_feedback_lbl)

	# 4-Profile Selector Row
	var prof_row := HBoxContainer.new()
	prof_row.add_theme_constant_override("separation", 10)
	vb.add_child(prof_row)

	_ctrl_profile_btns.clear()
	for i in range(CONTROL_PROFILES.size()):
		var pbtn := Button.new()
		pbtn.custom_minimum_size = Vector2(0.0, 38.0)
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pidx := i
		pbtn.pressed.connect(func(): _select_control_profile(pidx, true))
		_wire_sfx(pbtn, "confirm")
		prof_row.add_child(pbtn)
		_ctrl_profile_btns.append(pbtn)

	# Rebind Grid (2 columns for crisp compact fit without scrolling)
	_ctrl_grid = GridContainer.new()
	_ctrl_grid.columns = 2
	_ctrl_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ctrl_grid.add_theme_constant_override("h_separation", 14)
	_ctrl_grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(_ctrl_grid)

	# Bottom Info + Reset Current Profile
	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 12)
	vb.add_child(bottom_row)

	_ctrl_info_lbl = _make_label(13, Color(0.75, 0.72, 0.66), 2)
	_ctrl_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ctrl_info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom_row.add_child(_ctrl_info_lbl)

	_ctrl_reset_profile_btn = Button.new()
	_ctrl_reset_profile_btn.custom_minimum_size = Vector2(230.0, 38.0)
	_style_button(_ctrl_reset_profile_btn, false, true)
	_ctrl_reset_profile_btn.pressed.connect(_on_reset_active_profile_pressed)
	_wire_sfx(_ctrl_reset_profile_btn, "confirm")
	bottom_row.add_child(_ctrl_reset_profile_btn)

	return vb

func _build_gameplay_page() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)

	var r1 := _make_setting_row(vb)
	_gp_lang_lbl = r1["label"]
	_gp_lang_btn = r1["button"]
	_gp_lang_btn.pressed.connect(_on_cycle_language)

	var r2 := _make_setting_row(vb)
	_gp_stocks_lbl = r2["label"]
	_gp_stocks_btn = r2["button"]
	_gp_stocks_btn.pressed.connect(func(): _step_default_stocks(1))

	var r3 := _make_setting_row(vb)
	_gp_timer_lbl = r3["label"]
	_gp_timer_btn = r3["button"]
	_gp_timer_btn.pressed.connect(func(): _step_default_timer(1))

	var r4 := _make_setting_row(vb)
	_gp_regen_lbl = r4["label"]
	_gp_regen_btn = r4["button"]
	_gp_regen_btn.pressed.connect(_on_toggle_training_regen)

	return vb

func _make_setting_row(parent: VBoxContainer) -> Dictionary:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_box(Color(0.06, 0.05, 0.08, 0.92), Color(0.42, 0.34, 0.24, 0.65), 1, 5, 0)
	)
	parent.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(m)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	m.add_child(hb)

	var lbl := _make_label(19, Color(0.96, 0.92, 0.82), 3)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(330.0, 42.0)
	_style_button(btn, false, false)
	_wire_sfx(btn, "confirm")
	hb.add_child(btn)

	return {"panel": panel, "label": lbl, "button": btn}

func _build_capture_modal() -> void:
	_capture_backdrop = ColorRect.new()
	_capture_backdrop.visible = false
	_capture_backdrop.color = Color(0.01, 0.01, 0.02, 0.88)
	_capture_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_capture_backdrop)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capture_backdrop.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 220.0)
	panel.add_theme_stylebox_override(
		"panel",
		_make_box(Color(0.06, 0.04, 0.07, 0.98), Color(1.0, 0.82, 0.32, 0.98), 2, 8, 22)
	)
	cc.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	m.add_child(vb)

	_capture_title_lbl = _make_label(26, Color(1.0, 0.86, 0.34), 4)
	_capture_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_capture_title_lbl)

	_capture_prompt_lbl = _make_label(18, Color(0.96, 0.94, 0.88), 3)
	_capture_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_capture_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_capture_prompt_lbl)

	_capture_cancel_lbl = _make_label(14, Color(0.84, 0.56, 0.56), 2)
	_capture_cancel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_capture_cancel_lbl)

func _build_reset_confirm_modal() -> void:
	_reset_backdrop = ColorRect.new()
	_reset_backdrop.visible = false
	_reset_backdrop.color = Color(0.01, 0.01, 0.02, 0.88)
	_reset_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_reset_backdrop)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reset_backdrop.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 250.0)
	panel.add_theme_stylebox_override(
		"panel",
		_make_box(Color(0.06, 0.035, 0.05, 0.98), Color(0.86, 0.22, 0.26, 0.96), 2, 8, 22)
	)
	cc.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	m.add_child(vb)

	_reset_title_lbl = _make_label(26, Color(1.0, 0.42, 0.42), 4)
	_reset_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_reset_title_lbl)

	_reset_msg_lbl = _make_label(16, Color(0.95, 0.91, 0.86), 2)
	_reset_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reset_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_reset_msg_lbl)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 20)
	vb.add_child(hb)

	_reset_yes_btn = Button.new()
	_reset_yes_btn.custom_minimum_size = Vector2(190.0, 44.0)
	_style_button(_reset_yes_btn, false, true)
	_reset_yes_btn.pressed.connect(_confirm_reset_all)
	_wire_sfx(_reset_yes_btn, "confirm")
	hb.add_child(_reset_yes_btn)

	_reset_no_btn = Button.new()
	_reset_no_btn.custom_minimum_size = Vector2(190.0, 44.0)
	_style_button(_reset_no_btn, true, false)
	_reset_no_btn.pressed.connect(func(): _close_reset_confirm(true))
	_wire_sfx(_reset_no_btn, "back")
	hb.add_child(_reset_no_btn)

	_reset_yes_btn.focus_neighbor_right = _reset_no_btn.get_path()
	_reset_yes_btn.focus_neighbor_left = _reset_no_btn.get_path()
	_reset_no_btn.focus_neighbor_left = _reset_yes_btn.get_path()
	_reset_no_btn.focus_neighbor_right = _reset_yes_btn.get_path()

# ==============================================================================
# REFRESH & TAB / FOCUS WIRING
# ==============================================================================

func _load_pending_display_from_sm() -> void:
	if not _sm:
		return
	_pending_fullscreen = bool(_sm.get("fullscreen"))
	_pending_vsync = bool(_sm.get("vsync_enabled"))
	var cur_res: Vector2i = _sm.get("resolution")
	_pending_res_idx = maxi(0, SettingsManagerScript.SUPPORTED_RESOLUTIONS.find(cur_res))

func refresh_all() -> void:
	_ensure_sm()
	var id_loc := _is_id()
	if _title_lbl:
		_title_lbl.text = tr("OPT_HEADER")

	var tab_names_en := ["AUDIO", "DISPLAY", "CONTROLS", "GAMEPLAY"]
	var tab_names_id := ["AUDIO", "TAMPILAN", "KONTROL", "PERMAINAN"]
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].text = tab_names_id[i] if id_loc else tab_names_en[i]
		_style_button(_tab_buttons[i], i == _active_tab, false)

	if _btn_reset_all:
		_btn_reset_all.text = "RESET SEMUA" if id_loc else "RESET DEFAULTS"
	if _btn_close:
		_btn_close.text = tr("UI_CLOSE")

	_refresh_device_badges()
	_refresh_audio_tab()
	_refresh_display_tab()
	_refresh_controls_tab()
	_refresh_gameplay_tab()
	_refresh_footer_hint()
	_wire_active_tab_focus()

func _refresh_device_badges() -> void:
	if not _device_badge_lbl or not _sm:
		return
	var id_loc := _is_id()
	var pads: Array = _sm.call("get_connected_controllers_info")
	var active_kind := str(_sm.get("active_input_kind"))
	var active_jid := int(_sm.get("active_joypad_id"))
	var active_txt := "KEYBOARD"
	if active_kind == "joypad" and active_jid >= 0:
		active_txt = "PAD %d" % (active_jid + 1)
	var pad_count_txt := ("%d PAD" % pads.size()) if pads.size() > 0 else ("0 PAD" if not id_loc else "0 PAD")
	_device_badge_lbl.text = ("AKTIF: %s  •  %s" if id_loc else "ACTIVE: %s  •  %s") % [active_txt, pad_count_txt]

func _refresh_footer_hint() -> void:
	if not _footer_hint_lbl:
		return
	var id_loc := _is_id()
	var is_pad := (_sm != null and str(_sm.get("active_input_kind")) == "joypad")
	if is_pad:
		_footer_hint_lbl.text = (
			"[D-PAD / LS] Navigasi  •  [LB / RB] Ganti Tab  •  [A / Cross] Pilih  •  [B / Circle] Tutup"
			if id_loc
			else "[D-PAD / LS] Navigate  •  [LB / RB] Switch Tab  •  [A / Cross] Select  •  [B / Circle] Close"
		)
	else:
		_footer_hint_lbl.text = (
			"[Panah] Navigasi  •  [Q / E] Ganti Tab  •  [Enter] Pilih  •  [ESC] Tutup"
			if id_loc
			else "[Arrows] Navigate  •  [Q / E] Switch Tab  •  [Enter] Select  •  [ESC] Close"
		)

func _refresh_audio_tab() -> void:
	if not _sm:
		return
	_is_refreshing_ui = true
	var id_loc := _is_id()
	var label_keys := {"Master": "OPT_MASTER_VOL", "BGM": "OPT_MUSIC_VOL", "SFX": "OPT_SFX_VOL"}
	var short_names := {"Master": "MASTER", "BGM": "MUSIC", "SFX": "SFX"}
	for bus_key: String in ["Master", "BGM", "SFX"]:
		if _audio_name_labels.has(bus_key):
			(_audio_name_labels[bus_key] as Label).text = tr(label_keys[bus_key])
		var vol := float(_sm.call("get_bus_volume", bus_key))
		var muted := bool(_sm.call("is_bus_muted", bus_key))
		var pct := int(round(vol * 100.0))
		if _audio_sliders.has(bus_key):
			(_audio_sliders[bus_key] as HSlider).value = pct
		if _audio_val_labels.has(bus_key):
			var vlbl := _audio_val_labels[bus_key] as Label
			if muted:
				vlbl.text = "MUTED" if not id_loc else "BISU"
				vlbl.add_theme_color_override("font_color", Color(1.0, 0.38, 0.38))
			else:
				vlbl.text = "%d%%" % pct
				vlbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
		if _audio_mute_btns.has(bus_key):
			var mbtn := _audio_mute_btns[bus_key] as Button
			var st_txt := ("ON (BISU)" if id_loc else "MUTED") if muted else ("AKTIF" if id_loc else "ACTIVE")
			mbtn.text = "%s: %s" % [short_names[bus_key], st_txt]
			_style_button(mbtn, false, muted)
	if _audio_note_lbl:
		_audio_note_lbl.text = (
			"Catatan: Suara announcer Match Intro diputar melalui kanal Efek Suara (SFX)."
			if id_loc
			else "Note: Match Intro announcer cues play through the SFX channel."
		)
	_is_refreshing_ui = false

func _refresh_display_tab() -> void:
	var id_loc := _is_id()
	if _disp_mode_lbl:
		_disp_mode_lbl.text = "MODE LAYAR" if id_loc else "WINDOW MODE"
	if _disp_mode_btn:
		_disp_mode_btn.text = ("< LAYAR PENUH >" if id_loc else "< FULLSCREEN >") if _pending_fullscreen else ("< JENDELA (WINDOWED) >" if id_loc else "< WINDOWED >")
	if _disp_res_lbl:
		_disp_res_lbl.text = "RESOLUSI JENDELA" if id_loc else "WINDOWED RESOLUTION"
	if _disp_res_btn:
		var r: Vector2i = SettingsManagerScript.SUPPORTED_RESOLUTIONS[clampi(_pending_res_idx, 0, SettingsManagerScript.SUPPORTED_RESOLUTIONS.size() - 1)]
		_disp_res_btn.text = "< %d × %d >" % [r.x, r.y]
	if _disp_vsync_lbl:
		_disp_vsync_lbl.text = "VERTICAL SYNC (VSYNC)"
	if _disp_vsync_btn:
		_disp_vsync_btn.text = ("< AKTIF (ON) >" if id_loc else "< ENABLED (ON) >") if _pending_vsync else ("< NONAKTIF (OFF) >" if id_loc else "< DISABLED (OFF) >")
	if _disp_apply_btn:
		_disp_apply_btn.text = "TERAPKAN TAMPILAN" if id_loc else "APPLY DISPLAY"
	if _disp_revert_btn:
		_disp_revert_btn.text = "BATALKAN" if id_loc else "REVERT"
	if _disp_note_lbl:
		_disp_note_lbl.text = (
			"Layar penuh mengikuti monitor. Resolusi jendela disesuaikan dengan area layar yang tersedia."
			if id_loc
			else "Fullscreen uses the monitor resolution. Windowed mode scales to fit the available screen area."
		)

func _refresh_connected_pads() -> void:
	if not _sm or not _ctrl_grid:
		return
	var id_loc := _is_id()
	var pads: Array = _sm.call("get_connected_controllers_info")
	if _ctrl_pad_status_lbl:
		if pads.is_empty():
			_ctrl_pad_status_lbl.text = (
				"CONTROLLER: Tidak ada controller terdeteksi  •  Hubungkan controller kapan saja (Auto-Detect)"
				if id_loc
				else "CONTROLLERS: No controller detected  •  Plug in a controller at any time (Auto-Detect)"
			)
		else:
			var parts: Array[String] = []
			for p in pads:
				if typeof(p) == TYPE_DICTIONARY:
					parts.append("PAD %d: %s" % [int(p["device_id"]) + 1, str(p["name"])])
			_ctrl_pad_status_lbl.text = ("CONTROLLER TERHUBUNG: " if id_loc else "CONNECTED CONTROLLERS: ") + "   |   ".join(parts)

func _refresh_controls_tab() -> void:
	if not _sm or not _ctrl_grid:
		return
	_refresh_connected_pads()
	var id_loc := _is_id()
	if _ctrl_feedback_lbl and _ctrl_feedback_lbl.text.is_empty():
		_ctrl_feedback_lbl.text = (
			"Pilih aksi untuk mengubah tombol. Konflik antar-pemain dicegah secara otomatis."
			if id_loc
			else "Select an action below to rebind. Cross-player & duplicate key conflicts are validated automatically."
		)
		_ctrl_feedback_lbl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.90))

	var prof_labels_en := ["P1 KEYBOARD", "P2 KEYBOARD", "P1 CONTROLLER", "P2 CONTROLLER"]
	var prof_labels_id := ["KEYBOARD P1", "KEYBOARD P2", "CONTROLLER P1", "CONTROLLER P2"]
	for i in range(_ctrl_profile_btns.size()):
		_ctrl_profile_btns[i].text = prof_labels_id[i] if id_loc else prof_labels_en[i]
		_style_button(_ctrl_profile_btns[i], i == _active_profile_idx, false)

	# Rebuild binding rows for active profile
	for child in _ctrl_grid.get_children():
		child.queue_free()
	_ctrl_rebind_btns.clear()

	var cur_prof: String = CONTROL_PROFILES[_active_profile_idx]
	var is_kb := cur_prof.begins_with("keyboard_")

	if is_kb:
		for act: String in SettingsManagerScript.KB_ACTIONS:
			var kcode: int = int(_sm.call("get_keyboard_binding", cur_prof, act))
			var kname := SettingsManagerScript.format_key_name(kcode)
			var act_title := SettingsManagerScript.get_action_display_name(act, id_loc)
			var rbtn := _create_rebind_button(act_title, "[ %s ]" % kname)
			var target_act := act
			rbtn.pressed.connect(func(): _begin_rebind_capture(cur_prof, target_act, rbtn))
			_ctrl_grid.add_child(rbtn)
			_ctrl_rebind_btns.append(rbtn)

		if _ctrl_info_lbl:
			_ctrl_info_lbl.text = (
				"Start/Join: [SPACE] (P1) / [ENTER] (P2)   •   Pause: [ESC]   •   Rematch: [R]"
				if not id_loc
				else "Start/Gabung: [SPACE] (P1) / [ENTER] (P2)   •   Jeda: [ESC]   •   Tanding Ulang: [R]"
			)
	else:
		# Read-only standard controller badges so complete mapping is transparent
		_ctrl_grid.add_child(_create_readonly_map_badge(
			"GERAKAN & MENU" if id_loc else "MOVE & NAVIGATE",
			"LEFT STICK / D-PAD"
		))
		_ctrl_grid.add_child(_create_readonly_map_badge(
			"MENU KONFIRMASI / KEMBALI" if id_loc else "MENU CONFIRM / BACK",
			"A (CROSS)  /  B (CIRCLE)"
		))
		_ctrl_grid.add_child(_create_readonly_map_badge(
			"JEDA / GABUNG" if id_loc else "PAUSE / JOIN",
			"START / OPTIONS"
		))
		for act: String in SettingsManagerScript.JOY_ACTIONS:
			var bcode: int = int(_sm.call("get_joypad_binding", cur_prof, act))
			var bname := SettingsManagerScript.format_joy_button_name(bcode)
			if act == "dodge":
				bname += " (+ R2)"
			var act_title := SettingsManagerScript.get_action_display_name(act, id_loc)
			var rbtn := _create_rebind_button(act_title, "[ %s ]" % bname)
			var target_act := act
			rbtn.pressed.connect(func(): _begin_rebind_capture(cur_prof, target_act, rbtn))
			_ctrl_grid.add_child(rbtn)
			_ctrl_rebind_btns.append(rbtn)

		if _ctrl_info_lbl:
			_ctrl_info_lbl.text = (
				"Profil Controller P1 dan P2 terisolasi — perubahan P1 tidak mengubah P2."
				if id_loc
				else "P1 and P2 Controller profiles are isolated — changing P1 never alters P2."
			)

	if _ctrl_reset_profile_btn:
		_ctrl_reset_profile_btn.text = "RESET PROFIL INI" if id_loc else "RESET THIS PROFILE"

func _create_rebind_button(action_label: String, binding_badge: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0.0, 50.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn, false, false)
	btn.text = "%s   :   %s" % [action_label, binding_badge]
	_wire_sfx(btn, "confirm")
	return btn

func _create_readonly_map_badge(title_txt: String, val_txt: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(0.0, 50.0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override(
		"panel",
		_make_box(Color(0.045, 0.04, 0.06, 0.85), Color(0.34, 0.30, 0.26, 0.55), 1, 5, 0)
	)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	p.add_child(m)
	var lbl := _make_label(15, Color(0.76, 0.74, 0.68), 2)
	lbl.text = "%s :  %s" % [title_txt, val_txt]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	m.add_child(lbl)
	return p

func _refresh_gameplay_tab() -> void:
	if not _sm:
		return
	var id_loc := _is_id()
	var lm := get_node_or_null("/root/LocalizationManager")
	var lang_disp: String = String(lm.call("get_locale_display_name")) if (lm and lm.has_method("get_locale_display_name")) else ("Bahasa Indonesia" if id_loc else "English")

	if _gp_lang_lbl:
		_gp_lang_lbl.text = tr("OPT_SECTION_LANGUAGE")
	if _gp_lang_btn:
		_gp_lang_btn.text = "< %s >" % lang_disp

	var st := int(_sm.get("default_vs_stocks"))
	if _gp_stocks_lbl:
		_gp_stocks_lbl.text = "JUMLAH SOUL DEFAULT (VS)" if id_loc else "DEFAULT VS SOUL STOCKS"
	if _gp_stocks_btn:
		_gp_stocks_btn.text = "< %d %s >" % [st, "SOUL" if st == 1 else "SOULS"]

	var tm := int(_sm.get("default_vs_time_limit"))
	if _gp_timer_lbl:
		_gp_timer_lbl.text = "DURASI WAKTU DEFAULT (VS)" if id_loc else "DEFAULT VS MATCH TIMER"
	if _gp_timer_btn:
		if tm <= 0:
			_gp_timer_btn.text = "< TANPA BATAS (∞) >" if id_loc else "< UNLIMITED (∞) >"
		else:
			_gp_timer_btn.text = ("< %d DETIK >" if id_loc else "< %d SECONDS >") % tm

	_refresh_training_regen()

func _on_training_settings_changed(category: String) -> void:
	if category in ["gameplay", "all"]:
		_refresh_training_regen()

func _refresh_training_regen() -> void:
	var id_loc := _is_id()
	var rg := bool(_sm.get("training_auto_regen"))
	if _gp_regen_lbl:
		_gp_regen_lbl.text = "REGENERASI OTOMATIS DUMMY (TRAINING)" if id_loc else "TRAINING DUMMY AUTO-REGEN"
	if _gp_regen_btn:
		_gp_regen_btn.text = ("< AKTIF (ON) >" if id_loc else "< ON >") if rg else ("< NONAKTIF (OFF) >" if id_loc else "< OFF >")

func _select_tab(tab_idx: int, grab_first_focus: bool = true) -> void:
	_active_tab = clampi(tab_idx, 0, _tab_pages.size() - 1)
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
		_style_button(_tab_buttons[i], i == _active_tab, false)
	_wire_active_tab_focus()
	if grab_first_focus and visible:
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.call("suppress_select_for", 80)
		var first := _get_active_tab_first_focusable()
		if first:
			first.grab_focus()

func _select_control_profile(prof_idx: int, focus_profile_btn: bool = false) -> void:
	_active_profile_idx = clampi(prof_idx, 0, CONTROL_PROFILES.size() - 1)
	_refresh_controls_tab()
	_wire_active_tab_focus()
	if focus_profile_btn and _active_profile_idx < _ctrl_profile_btns.size():
		_ctrl_profile_btns[_active_profile_idx].grab_focus()

func _get_active_tab_first_focusable() -> Control:
	match _active_tab:
		TabId.AUDIO:
			return _audio_sliders.get("Master", _btn_close)
		TabId.DISPLAY:
			return _disp_mode_btn
		TabId.CONTROLS:
			if not _ctrl_rebind_btns.is_empty():
				return _ctrl_rebind_btns[0]
			return _ctrl_profile_btns[_active_profile_idx] if not _ctrl_profile_btns.is_empty() else _btn_close
		TabId.GAMEPLAY:
			return _gp_lang_btn
	return _btn_close

func _wire_active_tab_focus() -> void:
	# Tab bar horizontal & down wiring
	var first_body := _get_active_tab_first_focusable()
	for i in range(_tab_buttons.size()):
		var prev_t := _tab_buttons[(i - 1 + _tab_buttons.size()) % _tab_buttons.size()]
		var next_t := _tab_buttons[(i + 1) % _tab_buttons.size()]
		_tab_buttons[i].focus_neighbor_left = prev_t.get_path()
		_tab_buttons[i].focus_neighbor_right = next_t.get_path()
		if first_body:
			_tab_buttons[i].focus_neighbor_bottom = first_body.get_path()

	var cur_tab_btn := _tab_buttons[_active_tab]

	# Footer buttons
	_btn_reset_all.focus_neighbor_right = _btn_close.get_path()
	_btn_reset_all.focus_neighbor_left = _btn_close.get_path()
	_btn_close.focus_neighbor_left = _btn_reset_all.get_path()
	_btn_close.focus_neighbor_right = _btn_reset_all.get_path()

	match _active_tab:
		TabId.AUDIO:
			var s_master: HSlider = _audio_sliders["Master"]
			var s_bgm: HSlider = _audio_sliders["BGM"]
			var s_sfx: HSlider = _audio_sliders["SFX"]
			var m_master: Button = _audio_mute_btns["Master"]
			var m_bgm: Button = _audio_mute_btns["BGM"]
			var m_sfx: Button = _audio_mute_btns["SFX"]

			s_master.focus_neighbor_top = cur_tab_btn.get_path()
			s_master.focus_neighbor_bottom = s_bgm.get_path()
			s_bgm.focus_neighbor_top = s_master.get_path()
			s_bgm.focus_neighbor_bottom = s_sfx.get_path()
			s_sfx.focus_neighbor_top = s_bgm.get_path()
			s_sfx.focus_neighbor_bottom = m_master.get_path()

			var m_arr: Array[Button] = [m_master, m_bgm, m_sfx]
			for i in range(3):
				m_arr[i].focus_neighbor_top = s_sfx.get_path()
				m_arr[i].focus_neighbor_bottom = _btn_close.get_path()
				m_arr[i].focus_neighbor_left = m_arr[(i + 2) % 3].get_path()
				m_arr[i].focus_neighbor_right = m_arr[(i + 1) % 3].get_path()

			_btn_reset_all.focus_neighbor_top = m_master.get_path()
			_btn_close.focus_neighbor_top = m_sfx.get_path()

		TabId.DISPLAY:
			_disp_mode_btn.focus_neighbor_top = cur_tab_btn.get_path()
			_disp_mode_btn.focus_neighbor_bottom = _disp_res_btn.get_path()
			_disp_res_btn.focus_neighbor_top = _disp_mode_btn.get_path()
			_disp_res_btn.focus_neighbor_bottom = _disp_vsync_btn.get_path()
			_disp_vsync_btn.focus_neighbor_top = _disp_res_btn.get_path()
			_disp_vsync_btn.focus_neighbor_bottom = _disp_apply_btn.get_path()

			_disp_apply_btn.focus_neighbor_top = _disp_vsync_btn.get_path()
			_disp_apply_btn.focus_neighbor_right = _disp_revert_btn.get_path()
			_disp_apply_btn.focus_neighbor_left = _disp_revert_btn.get_path()
			_disp_apply_btn.focus_neighbor_bottom = _btn_reset_all.get_path()

			_disp_revert_btn.focus_neighbor_top = _disp_vsync_btn.get_path()
			_disp_revert_btn.focus_neighbor_left = _disp_apply_btn.get_path()
			_disp_revert_btn.focus_neighbor_right = _disp_apply_btn.get_path()
			_disp_revert_btn.focus_neighbor_bottom = _btn_close.get_path()

			_btn_reset_all.focus_neighbor_top = _disp_apply_btn.get_path()
			_btn_close.focus_neighbor_top = _disp_revert_btn.get_path()

		TabId.CONTROLS:
			var first_rebind: Control = _ctrl_rebind_btns[0] if not _ctrl_rebind_btns.is_empty() else _ctrl_reset_profile_btn
			for i in range(_ctrl_profile_btns.size()):
				var pbtn := _ctrl_profile_btns[i]
				pbtn.focus_neighbor_top = cur_tab_btn.get_path()
				pbtn.focus_neighbor_bottom = first_rebind.get_path()
				pbtn.focus_neighbor_left = _ctrl_profile_btns[(i - 1 + _ctrl_profile_btns.size()) % _ctrl_profile_btns.size()].get_path()
				pbtn.focus_neighbor_right = _ctrl_profile_btns[(i + 1) % _ctrl_profile_btns.size()].get_path()

			var active_prof_btn := _ctrl_profile_btns[_active_profile_idx]
			var count := _ctrl_rebind_btns.size()
			for i in range(count):
				var rb := _ctrl_rebind_btns[i]
				var is_kb := CONTROL_PROFILES[_active_profile_idx].begins_with("keyboard_")
				if is_kb:
					# 2-column grid layout
					var col := i % 2
					var partner_idx := (i + 1) if col == 0 else (i - 1)
					if partner_idx >= 0 and partner_idx < count:
						rb.focus_neighbor_left = _ctrl_rebind_btns[partner_idx].get_path()
						rb.focus_neighbor_right = _ctrl_rebind_btns[partner_idx].get_path()
					rb.focus_neighbor_top = active_prof_btn.get_path() if i < 2 else _ctrl_rebind_btns[i - 2].get_path()
					rb.focus_neighbor_bottom = _ctrl_reset_profile_btn.get_path() if (i + 2 >= count) else _ctrl_rebind_btns[i + 2].get_path()
				else:
					# 3 controller rebind buttons sit at grid indices 3, 4, 5 (row 1 col 1, row 2 col 0, row 2 col 1)
					rb.focus_neighbor_top = active_prof_btn.get_path() if i == 0 else _ctrl_rebind_btns[i - 1].get_path()
					rb.focus_neighbor_bottom = _ctrl_reset_profile_btn.get_path() if i == count - 1 else _ctrl_rebind_btns[i + 1].get_path()
					var prev_rb := _ctrl_rebind_btns[(i - 1 + count) % count]
					var next_rb := _ctrl_rebind_btns[(i + 1) % count]
					rb.focus_neighbor_left = prev_rb.get_path()
					rb.focus_neighbor_right = next_rb.get_path()

			var last_rb: Control = _ctrl_rebind_btns.back() if not _ctrl_rebind_btns.is_empty() else active_prof_btn
			_ctrl_reset_profile_btn.focus_neighbor_top = last_rb.get_path()
			_ctrl_reset_profile_btn.focus_neighbor_bottom = _btn_close.get_path()
			_btn_reset_all.focus_neighbor_top = _ctrl_reset_profile_btn.get_path()
			_btn_close.focus_neighbor_top = _ctrl_reset_profile_btn.get_path()

		TabId.GAMEPLAY:
			var gp_btns: Array[Button] = [_gp_lang_btn, _gp_stocks_btn, _gp_timer_btn, _gp_regen_btn]
			for i in range(gp_btns.size()):
				gp_btns[i].focus_neighbor_top = cur_tab_btn.get_path() if i == 0 else gp_btns[i - 1].get_path()
				gp_btns[i].focus_neighbor_bottom = _btn_close.get_path() if i == gp_btns.size() - 1 else gp_btns[i + 1].get_path()
			_btn_reset_all.focus_neighbor_top = _gp_regen_btn.get_path()
			_btn_close.focus_neighbor_top = _gp_regen_btn.get_path()

# ==============================================================================
# CALLBACKS: AUDIO, DISPLAY, REBIND, GAMEPLAY, RESET
# ==============================================================================

func _on_audio_slider_changed(bus_key: String, val: float) -> void:
	if _is_refreshing_ui or not _sm:
		return
	var pct := clampi(int(round(val)), 0, 100)
	_sm.call("set_bus_volume", bus_key, float(pct) / 100.0, true)
	_refresh_audio_tab()
	if bus_key in ["Master", "SFX"]:
		var now := Time.get_ticks_msec()
		if now - _last_sfx_chime_ms >= 120:
			_last_sfx_chime_ms = now
			_play_select_sfx()

func _on_toggle_bus_mute(bus_key: String) -> void:
	if not _sm:
		return
	var cur := bool(_sm.call("is_bus_muted", bus_key))
	_sm.call("set_bus_muted", bus_key, not cur, true)
	_refresh_audio_tab()

func _step_display_mode(dir: int) -> void:
	if dir == 0:
		return
	_pending_fullscreen = not _pending_fullscreen
	_refresh_display_tab()

func _step_display_resolution(dir: int) -> void:
	var total := SettingsManagerScript.SUPPORTED_RESOLUTIONS.size()
	_pending_res_idx = posmod(_pending_res_idx + dir, total)
	_refresh_display_tab()

func _step_display_vsync() -> void:
	_pending_vsync = not _pending_vsync
	_refresh_display_tab()

func _apply_pending_display() -> void:
	if not _sm:
		return
	var target_res: Vector2i = SettingsManagerScript.SUPPORTED_RESOLUTIONS[clampi(_pending_res_idx, 0, SettingsManagerScript.SUPPORTED_RESOLUTIONS.size() - 1)]
	_sm.call("set_display_config", _pending_fullscreen, target_res, _pending_vsync, true)
	_refresh_display_tab()
	_show_toast(
		"PENGATURAN TAMPILAN DISIMPAN" if _is_id() else "DISPLAY SETTINGS APPLIED & SAVED",
		Color(1.0, 0.86, 0.36)
	)

func _revert_pending_display() -> void:
	_load_pending_display_from_sm()
	_refresh_display_tab()

func _begin_rebind_capture(profile: String, action: String, source_btn: Button) -> void:
	if _post_modal_guard_sec > 0.0:
		return
	_is_capturing = true
	_capture_profile = profile
	_capture_action = action
	_capture_return_btn = source_btn

	var id_loc := _is_id()
	var is_kb := profile.begins_with("keyboard_")
	var act_name := SettingsManagerScript.get_action_display_name(action, id_loc)
	var prof_tag := profile.replace("keyboard_wasd", "P1 KEYBOARD").replace("keyboard_arrows", "P2 KEYBOARD").replace("joypad_p1", "P1 CONTROLLER").replace("joypad_p2", "P2 CONTROLLER")

	_capture_title_lbl.text = "MENUNGGU INPUT..." if id_loc else "LISTENING FOR INPUT..."
	if is_kb:
		_capture_prompt_lbl.text = (
			("Tekan tombol KEYBOARD baru untuk\n%s — %s" if id_loc else "Press a new KEYBOARD key for\n%s — %s")
			% [prof_tag, act_name]
		)
		_capture_cancel_lbl.text = "[ESC] Batalkan" if id_loc else "[ESC] Cancel"
	else:
		_capture_prompt_lbl.text = (
			("Tekan tombol CONTROLLER baru untuk\n%s — %s" if id_loc else "Press a new CONTROLLER button for\n%s — %s")
			% [prof_tag, act_name]
		)
		_capture_cancel_lbl.text = "[ESC] atau [START] Batalkan" if id_loc else "[ESC] or [START] Cancel"

	_capture_backdrop.visible = true

func _cancel_rebind_capture() -> void:
	_is_capturing = false
	_post_modal_guard_sec = 0.14
	if _capture_backdrop:
		_capture_backdrop.visible = false
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("play_sfx", "back")
		am.call("suppress_select_for", 80)
	if _capture_return_btn and is_instance_valid(_capture_return_btn):
		_capture_return_btn.grab_focus()

func _finish_rebind_attempt(result: Dictionary, new_badge: String) -> void:
	_is_capturing = false
	_post_modal_guard_sec = 0.16
	if _capture_backdrop:
		_capture_backdrop.visible = false

	var id_loc := _is_id()
	var am := get_node_or_null("/root/AudioManager")
	var action_idx := _ctrl_rebind_btns.find(_capture_return_btn)

	if bool(result.get("ok", false)):
		if am:
			am.call("play_sfx", "confirm")
			am.call("suppress_select_for", 80)
		var msg := ("BERHASIL DIUBAH KE [%s]" if id_loc else "BOUND TO [%s]") % new_badge
		_ctrl_feedback_lbl.text = msg
		_ctrl_feedback_lbl.add_theme_color_override("font_color", Color(0.38, 0.96, 0.54))
		_refresh_controls_tab()
		_wire_active_tab_focus()
	else:
		if am:
			am.call("play_sfx", "error")
			am.call("suppress_select_for", 80)
		var reason := str(result.get("reason", ""))
		var err_txt := ""
		match reason:
			"reserved":
				err_txt = (
					("TOMBOL [%s] DICADANGKAN UNTUK SISTEM (PAUSE / START / REMATCH)!" if id_loc else "RESERVED SYSTEM INPUT [%s] CANNOT BE REBOUND!")
					% new_badge
				)
			"conflict_same_player", "conflict_same_controller":
				var c_act := SettingsManagerScript.get_action_display_name(str(result.get("conflict_action", "")), id_loc)
				err_txt = (
					("KONFLIK: [%s] SUDAH DIPAKAI OLEH %s!" if id_loc else "CONFLICT: [%s] IS ALREADY ASSIGNED TO %s!")
					% [new_badge, c_act]
				)
			"conflict_other_player":
				var c_prof := "P2 KEYBOARD" if str(result.get("conflict_profile", "")) == "keyboard_arrows" else "P1 KEYBOARD"
				var c_act2 := SettingsManagerScript.get_action_display_name(str(result.get("conflict_action", "")), id_loc)
				err_txt = (
					("KONFLIK ANTAR-PEMAIN: [%s] SUDAH DIPAKAI %s (%s)!" if id_loc else "CROSS-PLAYER CONFLICT: [%s] IS USED BY %s (%s)!")
					% [new_badge, c_prof, c_act2]
				)
			_:
				err_txt = "INPUT TIDAK VALID!" if id_loc else "INVALID INPUT!"
		_ctrl_feedback_lbl.text = err_txt
		_ctrl_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.36))

	if action_idx >= 0 and action_idx < _ctrl_rebind_btns.size():
		_ctrl_rebind_btns[action_idx].grab_focus()
	elif not _ctrl_rebind_btns.is_empty():
		_ctrl_rebind_btns[0].grab_focus()

func _on_reset_active_profile_pressed() -> void:
	if not _sm:
		return
	var cur_prof: String = CONTROL_PROFILES[_active_profile_idx]
	var res: Dictionary = _sm.call("reset_control_profile", cur_prof, true)
	var id_loc := _is_id()
	if bool(res.get("ok", false)):
		_ctrl_feedback_lbl.text = "PROFIL DIKEMBALIKAN KE DEFAULT." if id_loc else "PROFILE RESTORED TO DEFAULT."
		_ctrl_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
		_refresh_controls_tab()
		_wire_active_tab_focus()
		if _ctrl_reset_profile_btn:
			_ctrl_reset_profile_btn.grab_focus()
	else:
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.call("play_sfx", "error")
		var kname := str(res.get("key_name", ""))
		_ctrl_feedback_lbl.text = (
			("KONFLIK: Tombol default [%s] sedang dipakai pemain lain. Reset Semua atau ubah pemain lain dulu." if id_loc else "CONFLICT: Default key [%s] is currently used by the other keyboard player.")
			% kname
		)
		_ctrl_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.36))

func _on_cycle_language() -> void:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("toggle_locale"):
		lm.call("toggle_locale")

func _step_default_stocks(dir: int) -> void:
	if not _sm:
		return
	var arr := SettingsManagerScript.STOCK_CHOICES
	var cur := int(_sm.get("default_vs_stocks"))
	var idx := maxi(0, arr.find(cur))
	var next_st: int = arr[posmod(idx + dir, arr.size())]
	_sm.call("set_default_vs_stocks", next_st, true)
	_refresh_gameplay_tab()

func _step_default_timer(dir: int) -> void:
	if not _sm:
		return
	var arr := SettingsManagerScript.TIMER_CHOICES
	var cur := int(_sm.get("default_vs_time_limit"))
	var idx := maxi(0, arr.find(cur))
	var next_tm: int = arr[posmod(idx + dir, arr.size())]
	_sm.call("set_default_vs_time_limit", next_tm, true)
	_refresh_gameplay_tab()

func _on_toggle_training_regen() -> void:
	if not _sm:
		return
	var cur := bool(_sm.get("training_auto_regen"))
	_sm.call("set_training_auto_regen", not cur, true)

func _open_reset_confirm() -> void:
	_is_reset_confirm_open = true
	var id_loc := _is_id()
	_reset_title_lbl.text = "RESET SEMUA PENGATURAN?" if id_loc else "RESET ALL SETTINGS?"
	_reset_msg_lbl.text = (
		"Kembalikan seluruh pengaturan Audio, Tampilan, Kontrol, dan Permainan ke bawaan awal?\nData progres Story/Campaign TIDAK akan dihapus."
		if id_loc
		else "Restore all Audio, Display, Controls, and Gameplay settings to factory defaults?\nYour Story/Campaign save progress will NOT be affected."
	)
	_reset_yes_btn.text = "YA, RESET" if id_loc else "YES, RESET"
	_reset_no_btn.text = "BATAL" if id_loc else "CANCEL"
	_reset_backdrop.visible = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.call("suppress_select_for", 80)
	_reset_no_btn.grab_focus()

func _close_reset_confirm(restore_focus: bool) -> void:
	_is_reset_confirm_open = false
	_post_modal_guard_sec = 0.12
	if _reset_backdrop:
		_reset_backdrop.visible = false
	if restore_focus and _btn_reset_all:
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.call("suppress_select_for", 80)
		_btn_reset_all.grab_focus()

func _confirm_reset_all() -> void:
	if _sm:
		_sm.call("reset_all_settings")
	_load_pending_display_from_sm()
	if _ctrl_feedback_lbl:
		_ctrl_feedback_lbl.text = ""
	_close_reset_confirm(false)
	refresh_all()
	_show_toast(
		"SELURUH PENGATURAN DIKEMBALIKAN KE DEFAULT" if _is_id() else "ALL SETTINGS RESTORED TO DEFAULT",
		Color(1.0, 0.86, 0.36)
	)
	var first := _get_active_tab_first_focusable()
	if first:
		first.grab_focus()

func _on_close_pressed() -> void:
	close_overlay()

# ==============================================================================
# UNIFIED INPUT & CONTROLLER NAVIGATION (ZERO DOUBLE-INPUT / ZERO FOCUS LOSS)
# ==============================================================================

func _input(event: InputEvent) -> void:
	if not visible:
		return

	if _sm:
		_sm.call("observe_input_event", event)
	if event is InputEventKey and (event.echo or event.physical_keycode == KEY_TAB):
		get_viewport().set_input_as_handled()
		return

	# 1. REBIND CAPTURE INTERCEPT
	if _is_capturing:
		if event is InputEventMouseMotion:
			return
		var is_kb := _capture_profile.begins_with("keyboard_")
		if event is InputEventKey and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			var k := int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
			if k == KEY_ESCAPE:
				_cancel_rebind_capture()
				return
			if is_kb and _sm:
				var res: Dictionary = _sm.call("rebind_keyboard_action", _capture_profile, _capture_action, k, true)
				_finish_rebind_attempt(res, SettingsManagerScript.format_key_name(k))
			return
		if event is InputEventJoypadButton and event.pressed:
			get_viewport().set_input_as_handled()
			var b := int(event.button_index)
			if b == JOY_BUTTON_START:
				_cancel_rebind_capture()
				return
			if not is_kb and _sm:
				var res2: Dictionary = _sm.call("rebind_joypad_action", _capture_profile, _capture_action, b, true)
				_finish_rebind_attempt(res2, SettingsManagerScript.format_joy_button_name(b))
			return
		if event is InputEventJoypadMotion or (event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()
		return

	# Swallow stray echoes right after closing capture/reset modal
	if _post_modal_guard_sec > 0.0:
		if (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed):
			get_viewport().set_input_as_handled()
		return

	# 2. RESET CONFIRMATION MODAL INTERCEPT
	if _is_reset_confirm_open:
		var modal_dir := _extract_nav_dir(event)
		if modal_dir != Vector2i.ZERO:
			get_viewport().set_input_as_handled()
			if modal_dir.x != 0:
				var cur_f := get_viewport().gui_get_focus_owner()
				(_reset_yes_btn if cur_f == _reset_no_btn else _reset_no_btn).grab_focus()
			return
		if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			get_viewport().set_input_as_handled()
			return
		if _is_cancel_event(event):
			get_viewport().set_input_as_handled()
			var am := get_node_or_null("/root/AudioManager")
			if am:
				am.call("play_sfx", "back")
			_close_reset_confirm(true)
			return
		if _is_confirm_event(event):
			get_viewport().set_input_as_handled()
			var cur_f2 := get_viewport().gui_get_focus_owner()
			if cur_f2 == _reset_yes_btn:
				_reset_yes_btn.emit_signal("pressed")
			else:
				_reset_no_btn.emit_signal("pressed")
			return
		return

	# 3. QUICK TAB SWITCHING ([Q / E] or Controller [LB / RB])
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q:
			get_viewport().set_input_as_handled()
			_play_select_sfx()
			_select_tab(posmod(_active_tab - 1, 4), true)
			return
		if event.physical_keycode == KEY_E:
			get_viewport().set_input_as_handled()
			_play_select_sfx()
			_select_tab(posmod(_active_tab + 1, 4), true)
			return
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			get_viewport().set_input_as_handled()
			_play_select_sfx()
			_select_tab(posmod(_active_tab - 1, 4), true)
			return
		if event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			get_viewport().set_input_as_handled()
			_play_select_sfx()
			_select_tab(posmod(_active_tab + 1, 4), true)
			return

	# 4. CANCEL / CLOSE OVERLAY ([ESC] / [B / Circle])
	if _is_cancel_event(event):
		get_viewport().set_input_as_handled()
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.call("play_sfx", "back")
		close_overlay()
		return

	# 5. DIRECTIONAL NAVIGATION (D-PAD, LEFT STICK WITH HYSTERESIS, KEYBOARD)
	var nav_dir := _extract_nav_dir(event)
	if nav_dir != Vector2i.ZERO:
		get_viewport().set_input_as_handled()
		_handle_directional_step(nav_dir)
		return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		# Swallow raw stick motion so Godot's internal GUI never double-fires near 0.50 deadzone
		get_viewport().set_input_as_handled()
		return

	# 6. CONFIRM ([A / Cross] / [Enter / Space / F / H])
	if _is_confirm_event(event):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_ancestor_of(focused):
			var first := _get_active_tab_first_focusable()
			if first:
				first.grab_focus()
			return
		if focused is Button and not (focused as Button).disabled:
			(focused as Button).emit_signal("pressed")
		elif focused is HSlider:
			# Confirm on an Audio HSlider toggles Mute for that bus conveniently
			for b_key: String in _audio_sliders:
				if _audio_sliders[b_key] == focused:
					_on_toggle_bus_mute(b_key)
					break
		return
	# Do not let throttled navigation fall through to Godot's default focus handling.
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

func _handle_directional_step(dir: Vector2i) -> void:
	var vp := get_viewport()
	var focused := vp.gui_get_focus_owner() if vp else null
	if focused == null or not is_ancestor_of(focused):
		var first := _get_active_tab_first_focusable()
		if first:
			first.grab_focus()
		return

	# Horizontal adjustments on Sliders & Cycle Selectors
	if dir.x != 0:
		if focused is HSlider:
			var sl := focused as HSlider
			sl.value = clampf(sl.value + float(dir.x) * 5.0, sl.min_value, sl.max_value)
			return
		if focused == _disp_mode_btn:
			_play_select_sfx()
			_step_display_mode(dir.x)
			return
		if focused == _disp_res_btn:
			_play_select_sfx()
			_step_display_resolution(dir.x)
			return
		if focused == _disp_vsync_btn:
			_play_select_sfx()
			_step_display_vsync()
			return
		if focused == _gp_lang_btn:
			_play_select_sfx()
			_on_cycle_language()
			return
		if focused == _gp_stocks_btn:
			_play_select_sfx()
			_step_default_stocks(dir.x)
			return
		if focused == _gp_timer_btn:
			_play_select_sfx()
			_step_default_timer(dir.x)
			return
		if focused == _gp_regen_btn:
			_play_select_sfx()
			_on_toggle_training_regen()
			return
		if focused in _tab_buttons:
			var tidx := _tab_buttons.find(focused as Button)
			var next_t := posmod(tidx + dir.x, _tab_buttons.size())
			_select_tab(next_t, false)
			_tab_buttons[next_t].grab_focus()
			return
		if focused in _ctrl_profile_btns:
			var pidx := _ctrl_profile_btns.find(focused as Button)
			var next_p := posmod(pidx + dir.x, _ctrl_profile_btns.size())
			_select_control_profile(next_p, true)
			return

	# Standard focus_neighbor step
	var path := NodePath("")
	if dir.x < 0:
		path = focused.focus_neighbor_left
	elif dir.x > 0:
		path = focused.focus_neighbor_right
	elif dir.y < 0:
		path = focused.focus_neighbor_top
	elif dir.y > 0:
		path = focused.focus_neighbor_bottom

	if not path.is_empty():
		var target := focused.get_node_or_null(path) as Control
		if target and target.is_visible_in_tree() and target.focus_mode != Control.FOCUS_NONE:
			target.grab_focus()

func _extract_nav_dir(event: InputEvent) -> Vector2i:
	var now_ms := Time.get_ticks_msec()

	if event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var akey := "%d:%d" % [event.device, event.axis]
			var val: float = event.axis_value
			var prev: int = int(_stick_latched.get(akey, 0))
			if absf(val) <= STICK_RELEASE:
				_stick_latched[akey] = 0
				return Vector2i.ZERO
			if prev == 0 and absf(val) >= STICK_ENGAGE:
				var sdir := -1 if val < 0.0 else 1
				_stick_latched[akey] = sdir
				if now_ms - _last_nav_ms >= STICK_COOLDOWN_MS:
					_last_nav_ms = now_ms
					return Vector2i(sdir, 0) if event.axis == JOY_AXIS_LEFT_X else Vector2i(0, sdir)
		return Vector2i.ZERO

	if event is InputEventJoypadButton and event.pressed:
		if now_ms - _last_nav_ms < 90:
			return Vector2i.ZERO
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT:
				_last_nav_ms = now_ms
				return Vector2i(-1, 0)
			JOY_BUTTON_DPAD_RIGHT:
				_last_nav_ms = now_ms
				return Vector2i(1, 0)
			JOY_BUTTON_DPAD_UP:
				_last_nav_ms = now_ms
				return Vector2i(0, -1)
			JOY_BUTTON_DPAD_DOWN:
				_last_nav_ms = now_ms
				return Vector2i(0, 1)

	if event is InputEventKey and event.pressed and not event.echo:
		if now_ms - _last_nav_ms < 65:
			return Vector2i.ZERO
		var k := int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		if k == KEY_LEFT or event.is_action_pressed("ui_left"):
			_last_nav_ms = now_ms
			return Vector2i(-1, 0)
		if k == KEY_RIGHT or event.is_action_pressed("ui_right"):
			_last_nav_ms = now_ms
			return Vector2i(1, 0)
		if k == KEY_UP or event.is_action_pressed("ui_up"):
			_last_nav_ms = now_ms
			return Vector2i(0, -1)
		if k == KEY_DOWN or event.is_action_pressed("ui_down"):
			_last_nav_ms = now_ms
			return Vector2i(0, 1)

	return Vector2i.ZERO

func _is_confirm_event(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_A
	if event is InputEventKey and event.pressed and not event.echo:
		var k := int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			return true
		return event.is_action_pressed("ui_accept")
	return false

func _is_cancel_event(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_B
	if event is InputEventKey and event.pressed and not event.echo:
		var k := int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		return k == KEY_ESCAPE
	return false

# ==============================================================================
# VISUAL STYLING HELPERS
# ==============================================================================

static func _make_box(bg: Color, border: Color, bw: int = 2, rad: int = 6, shadow_sz: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(bw)
	sb.border_color = border
	sb.set_corner_radius_all(rad)
	if shadow_sz > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
		sb.shadow_size = shadow_sz
	return sb

static func _make_label(font_sz: int, col: Color, outline_sz: int = 2) -> Label:
	var lbl := Label.new()
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.add_theme_font_override("font", MetalFont)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	if outline_sz > 0:
		lbl.add_theme_constant_override("outline_size", outline_sz)
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.03, 0.96))
	return lbl

static func _style_button(btn: Button, is_active_gold: bool, is_crimson: bool) -> void:
	if not btn:
		return
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", MetalFont)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_constant_override("outline_size", 3)
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.03, 0.96))

	var norm_bg := Color(0.19, 0.13, 0.05, 0.98) if is_active_gold else (Color(0.17, 0.05, 0.07, 0.96) if is_crimson else Color(0.085, 0.075, 0.11, 0.95))
	var norm_bd := Color(0.94, 0.72, 0.24, 0.98) if is_active_gold else (Color(0.80, 0.20, 0.24, 0.94) if is_crimson else Color(0.42, 0.36, 0.30, 0.85))
	var hov_bg := Color(0.28, 0.19, 0.07, 1.0) if not is_crimson else Color(0.28, 0.07, 0.09, 1.0)
	var foc_bd := Color(1.0, 0.88, 0.38, 1.0) if not is_crimson else Color(1.0, 0.42, 0.40, 1.0)

	var sb_n := _make_box(norm_bg, norm_bd, 2 if is_active_gold else 1, 5, 0)
	sb_n.content_margin_left = 14.0
	sb_n.content_margin_right = 14.0
	sb_n.content_margin_top = 6.0
	sb_n.content_margin_bottom = 6.0

	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = hov_bg
	sb_h.border_color = foc_bd
	sb_h.set_border_width_all(2)

	var sb_f := sb_h.duplicate() as StyleBoxFlat
	sb_f.set_border_width_all(3)
	sb_f.shadow_color = Color(foc_bd.r, foc_bd.g, foc_bd.b, 0.30)
	sb_f.shadow_size = 12

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("focus", sb_f)
	btn.add_theme_stylebox_override("pressed", sb_f)
	btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78) if is_active_gold else Color(0.95, 0.91, 0.84))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.86))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.97, 0.82))

func _wire_sfx(btn: BaseButton, press_key: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("wire_button_sfx"):
		am.call("wire_button_sfx", btn, press_key, true)

func _play_select_sfx() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.call("play_sfx", "select")
