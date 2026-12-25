class_name CampaignEndingOverlay
extends Control

## Post-Epilogue Ending Credits (Noxvera Studio) -> Story Mode Completion Congrats Panel.
## Supports bilingual ID/EN localization, fast-forward hold during credits, skip to congrats,
## dynamic X/8 completion tracking, and smooth fade transitions.

signal return_to_menu_requested

enum Phase {
	HIDDEN,
	CREDITS,
	CONGRATS,
	EXITING
}

const MatchResultViewScript = preload("res://src/ui/MatchResultView.gd")
const MetalFont: FontFile = preload("res://assets/fonts/MetalMania-Regular.ttf")
const GemActiveTex: Texture2D = preload("res://assets/ui/gem_active.png")
const GemEmptyTex: Texture2D = preload("res://assets/ui/gem_empty.png")

const CREDITS_SCROLL_SPEED: float = 58.0
const CREDITS_FAST_SPEED: float = 240.0
const CONGRATS_COOLDOWN_SEC: float = 0.65

const CAST_ORDER: Array[String] = [
	"aron", "om_hami", "kemet", "butler", "mike", "muslan", "rin", "sunkibo", "the_first_fallen"
]

var _phase: Phase = Phase.HIDDEN
var _hero_id: String = "aron"
var _difficulty: String = "medium"
var _hero_color: Color = Color(0.95, 0.78, 0.35)
var _completed_count: int = 0
var _total_heroes: int = 8
var _congrats_cooldown: float = 0.0
var _fast_forward_held: bool = false
var _transition_tween: Tween = null
var _return_emitted: bool = false

# UI nodes
var _bg_rect: ColorRect
var _top_glow: ColorRect
var _bottom_glow: ColorRect
var _credits_root: Control
var _credits_clip: Control
var _credits_vbox: VBoxContainer
var _hint_label: Label
var _skip_button: Button

var _congrats_root: CenterContainer
var _congrats_card: PanelContainer
var _eyebrow_label: Label
var _headline_label: Label
var _portrait_frame: PanelContainer
var _portrait_rect: TextureRect
var _hero_name_label: Label
var _hero_title_label: Label
var _difficulty_label: Label
var _progress_badge_label: Label
var _gems_hbox: HBoxContainer
var _progress_sub_label: Label
var _hook_label: Label
var _studio_sig_label: Label
var _menu_button: Button

var _fade_overlay: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	var lm: Node = get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed"):
		if not lm.locale_changed.is_connected(_on_locale_changed):
			lm.locale_changed.connect(_on_locale_changed)
	visible = false


func _exit_tree() -> void:
	var lm: Node = get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed"):
		if lm.locale_changed.is_connected(_on_locale_changed):
			lm.locale_changed.disconnect(_on_locale_changed)


func get_phase() -> Phase:
	return _phase


func get_menu_button() -> Button:
	return _menu_button


func get_skip_button() -> Button:
	return _skip_button


func get_congrats_text_dump() -> String:
	var parts: Array[String] = []
	for lbl: Label in [
		_eyebrow_label,
		_headline_label,
		_hero_name_label,
		_hero_title_label,
		_difficulty_label,
		_progress_badge_label,
		_progress_sub_label,
		_hook_label,
		_studio_sig_label,
	]:
		if lbl:
			parts.append(lbl.text)
	if _menu_button:
		parts.append(_menu_button.text)
	return "\n".join(parts)


func start_ending(hero_id: String, difficulty: String = "medium") -> void:
	_hero_id = hero_id.strip_edges().to_lower()
	if _hero_id.is_empty():
		_hero_id = "aron"
	_difficulty = difficulty.strip_edges().to_lower()
	if _difficulty.is_empty():
		_difficulty = "medium"
	_return_emitted = false
	_fast_forward_held = false

	_refresh_save_and_hero_meta()
	_rebuild_credits_content()
	_refresh_congrats_texts()
	_apply_accent_styling()

	visible = true
	_credits_root.visible = true
	_congrats_root.visible = false
	_congrats_root.modulate.a = 0.0
	_phase = Phase.CREDITS

	call_deferred("_reset_credits_scroll_position")

	var am: Node = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_bgm"):
		am.call("play_bgm", "story_ending", 0.8)

	_kill_tween()
	_fade_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	_transition_tween = create_tween()
	_transition_tween.set_trans(Tween.TRANS_SINE)
	_transition_tween.set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_fade_overlay, "color:a", 0.0, 0.6)


func skip_to_congrats() -> void:
	if _phase != Phase.CREDITS:
		return
	_enter_congrats_phase()


func refresh_congrats_preview() -> void:
	_refresh_save_and_hero_meta()
	_refresh_congrats_texts()
	_apply_accent_styling()


func _process(delta: float) -> void:
	if _phase == Phase.CREDITS:
		var holding_ff: bool = _fast_forward_held or Input.is_action_pressed("ui_accept") or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		var speed: float = CREDITS_FAST_SPEED if holding_ff else CREDITS_SCROLL_SPEED
		_credits_vbox.position.y -= speed * delta
		if _credits_vbox.size.y > 0.0 and _credits_vbox.position.y + _credits_vbox.size.y < -40.0:
			_enter_congrats_phase()
	elif _phase == Phase.CONGRATS:
		if _congrats_cooldown > 0.0:
			_congrats_cooldown = maxf(0.0, _congrats_cooldown - delta)
			if _congrats_cooldown <= 0.0 and _menu_button and is_instance_valid(_menu_button):
				_menu_button.disabled = false
				_menu_button.grab_focus()


func _input(event: InputEvent) -> void:
	if _phase == Phase.HIDDEN or _phase == Phase.EXITING:
		return

	if _phase == Phase.CREDITS:
		if event is InputEventJoypadButton:
			var jb: InputEventJoypadButton = event as InputEventJoypadButton
			if jb.button_index == JOY_BUTTON_A:
				_fast_forward_held = jb.pressed
			elif jb.pressed and jb.button_index == JOY_BUTTON_B:
				get_viewport().set_input_as_handled()
				_on_skip_pressed()
		elif event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_on_skip_pressed()
	elif _phase == Phase.CONGRATS:
		if _congrats_cooldown > 0.0:
			return
		var accept_pressed: bool = event.is_action_pressed("ui_accept")
		if not accept_pressed and event is InputEventKey:
			var ek: InputEventKey = event as InputEventKey
			if ek.pressed and not ek.echo and (ek.keycode == KEY_ENTER or ek.keycode == KEY_KP_ENTER or ek.keycode == KEY_SPACE):
				accept_pressed = true
		if not accept_pressed and event is InputEventJoypadButton:
			var jb2: InputEventJoypadButton = event as InputEventJoypadButton
			if jb2.pressed and jb2.button_index == JOY_BUTTON_A:
				accept_pressed = true
		if accept_pressed:
			get_viewport().set_input_as_handled()
			_on_menu_button_pressed()


func _is_id_locale() -> bool:
	var lm: Node = get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("get_locale"):
		return str(lm.call("get_locale")).to_lower().begins_with("id")
	return MatchResultViewScript.is_id_locale()


func _on_locale_changed(_new_locale: String) -> void:
	if not is_inside_tree():
		return
	_rebuild_credits_content()
	_refresh_congrats_texts()


func _refresh_save_and_hero_meta() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm:
		if sm.has_method("get_hero_meta"):
			var meta: Dictionary = sm.call("get_hero_meta", _hero_id)
			var col: Variant = meta.get("color", Color(0.95, 0.78, 0.35))
			if col is Color:
				_hero_color = col
		if sm.has_method("get_completed_count"):
			_completed_count = int(sm.call("get_completed_count"))
		if sm.has_method("get_total_playable_heroes"):
			_total_heroes = int(sm.call("get_total_playable_heroes"))
	else:
		_hero_color = Color(0.95, 0.78, 0.35)
		_completed_count = 1
		_total_heroes = 8


func _reset_credits_scroll_position() -> void:
	if not is_instance_valid(_credits_clip) or not is_instance_valid(_credits_vbox):
		return
	_credits_vbox.position.x = 0.0
	_credits_vbox.position.y = maxf(_credits_clip.size.y, 640.0)


func _enter_congrats_phase() -> void:
	if _phase == Phase.CONGRATS or _phase == Phase.EXITING:
		return
	_phase = Phase.CONGRATS
	_fast_forward_held = false
	_congrats_cooldown = CONGRATS_COOLDOWN_SEC

	_refresh_save_and_hero_meta()
	_refresh_congrats_texts()
	_apply_accent_styling()

	_credits_root.visible = false
	_congrats_root.visible = true
	_congrats_root.modulate.a = 0.0
	_menu_button.disabled = true

	var am: Node = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.call("play_sfx", "victory")

	_kill_tween()
	_transition_tween = create_tween()
	_transition_tween.set_trans(Tween.TRANS_SINE)
	_transition_tween.set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_congrats_root, "modulate:a", 1.0, 0.55)


func _on_skip_pressed() -> void:
	if _phase != Phase.CREDITS:
		return
	_enter_congrats_phase()


func _on_menu_button_pressed() -> void:
	if _phase != Phase.CONGRATS or _return_emitted or _congrats_cooldown > 0.0:
		return
	_return_emitted = true
	_phase = Phase.EXITING
	_menu_button.disabled = true

	var am: Node = get_node_or_null("/root/AudioManager")
	if am and am.has_method("stop_bgm"):
		am.call("stop_bgm", 0.45)

	_kill_tween()
	_transition_tween = create_tween()
	_transition_tween.set_trans(Tween.TRANS_SINE)
	_transition_tween.set_ease(Tween.EASE_IN_OUT)
	_transition_tween.tween_property(_fade_overlay, "color:a", 1.0, 0.4)
	_transition_tween.tween_callback(_emit_return_to_menu)


func _emit_return_to_menu() -> void:
	return_to_menu_requested.emit()


func _kill_tween() -> void:
	if _transition_tween and _transition_tween.is_valid():
		_transition_tween.kill()
	_transition_tween = null


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.03, 0.03, 0.05, 1.0)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)

	_top_glow = ColorRect.new()
	_top_glow.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_glow.offset_bottom = 6.0
	_top_glow.color = Color(0.95, 0.78, 0.35, 0.75)
	_top_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_glow)

	_bottom_glow = ColorRect.new()
	_bottom_glow.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_glow.offset_top = -6.0
	_bottom_glow.color = Color(0.95, 0.78, 0.35, 0.75)
	_bottom_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bottom_glow)

	_build_credits_ui()
	_build_congrats_ui()

	_fade_overlay = ColorRect.new()
	_fade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_overlay)


func _build_credits_ui() -> void:
	_credits_root = Control.new()
	_credits_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_credits_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_credits_root)

	_credits_clip = Control.new()
	_credits_clip.anchor_left = 0.0
	_credits_clip.anchor_top = 0.0
	_credits_clip.anchor_right = 1.0
	_credits_clip.anchor_bottom = 1.0
	_credits_clip.offset_top = 24.0
	_credits_clip.offset_bottom = -84.0
	_credits_clip.clip_contents = true
	_credits_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_root.add_child(_credits_clip)

	_credits_vbox = VBoxContainer.new()
	_credits_vbox.anchor_left = 0.0
	_credits_vbox.anchor_right = 1.0
	_credits_vbox.offset_left = 80.0
	_credits_vbox.offset_right = -80.0
	_credits_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_credits_vbox.add_theme_constant_override("separation", 18)
	_credits_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_clip.add_child(_credits_vbox)

	var footer_margin: MarginContainer = MarginContainer.new()
	footer_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer_margin.offset_top = -76.0
	footer_margin.offset_bottom = -18.0
	footer_margin.add_theme_constant_override("margin_left", 42)
	footer_margin.add_theme_constant_override("margin_right", 42)
	_credits_root.add_child(footer_margin)

	var footer_hbox: HBoxContainer = HBoxContainer.new()
	footer_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_margin.add_child(footer_hbox)

	_hint_label = Label.new()
	_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_override("font", MetalFont)
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65, 0.85))
	footer_hbox.add_child(_hint_label)

	_skip_button = Button.new()
	_skip_button.custom_minimum_size = Vector2(240.0, 44.0)
	_skip_button.add_theme_font_override("font", MetalFont)
	_skip_button.add_theme_font_size_override("font_size", 20)
	_skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MatchResultViewScript.style_command_button(_skip_button, "victory", false)
	_skip_button.pressed.connect(_on_skip_pressed)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am and am.has_method("wire_button_sfx"):
		am.call("wire_button_sfx", _skip_button, "back", true)
	footer_hbox.add_child(_skip_button)


func _rebuild_credits_content() -> void:
	if not _credits_vbox:
		return
	for child: Node in _credits_vbox.get_children():
		child.queue_free()

	var id_loc: bool = _is_id_locale()
	var hero_name: String = MatchResultViewScript.get_char_display_name(_hero_id)

	_hint_label.text = "[TAHAN SPASI / A] PERCEPAT" if id_loc else "[HOLD SPACE / A] FAST FORWARD"
	_skip_button.text = "LEWATI CREDITS [ESC]" if id_loc else "SKIP CREDITS [ESC]"

	# 1. Title & Hero Chronicle
	var title_lbl: Label = _make_credit_label("FALLEN", 78, Color(1.0, 0.85, 0.35), 4)
	_credits_vbox.add_child(title_lbl)
	var sub_text: String = ("KISAH %s TELAH TAMAT" if id_loc else "%s'S CHRONICLE COMPLETE") % hero_name
	_credits_vbox.add_child(_make_credit_label(sub_text, 26, _hero_color.lightened(0.25), 2))
	_credits_vbox.add_child(_make_spacer(56.0))

	# 2. Studio
	_credits_vbox.add_child(_make_credit_label("DIKEMBANGKAN OLEH" if id_loc else "A GAME BY", 20, Color(0.75, 0.72, 0.65), 1))
	_credits_vbox.add_child(_make_credit_label("NOXVERA STUDIO", 48, Color(1.0, 0.94, 0.76), 3))
	_credits_vbox.add_child(_make_spacer(46.0))

	# 3. Cast of Claimants
	_credits_vbox.add_child(_make_credit_label("PARA PEJUANG TAHTA" if id_loc else "CAST OF CLAIMANTS", 24, Color(1.0, 0.82, 0.38), 2))
	_credits_vbox.add_child(_make_spacer(6.0))
	for cid: String in CAST_ORDER:
		var cname: String = MatchResultViewScript.get_char_display_name(cid)
		var ctitle: String = MatchResultViewScript.get_char_display_title(cid)
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 24)
		var name_col: Label = _make_credit_label(cname, 24, Color(1.0, 0.96, 0.88) if cid != "the_first_fallen" else Color(1.0, 0.42, 0.42), 1)
		name_col.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_col.custom_minimum_size = Vector2(280.0, 0.0)
		var sep_col: Label = _make_credit_label("—", 20, Color(0.65, 0.6, 0.5), 0)
		var title_col: Label = _make_credit_label(ctitle, 22, Color(0.82, 0.78, 0.7), 1)
		title_col.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title_col.custom_minimum_size = Vector2(300.0, 0.0)
		row.add_child(name_col)
		row.add_child(sep_col)
		row.add_child(title_col)
		_credits_vbox.add_child(row)
	_credits_vbox.add_child(_make_spacer(46.0))

	# 4. Ending Theme
	_credits_vbox.add_child(_make_credit_label("MUSIK PENUTUP" if id_loc else "ENDING THEME", 22, Color(1.0, 0.82, 0.38), 2))
	_credits_vbox.add_child(_make_credit_label("Departure — August Wilhelmsson", 28, Color(0.95, 0.92, 0.85), 2))
	_credits_vbox.add_child(_make_spacer(42.0))

	# 5. Engine & Tools
	_credits_vbox.add_child(_make_credit_label("TEKNOLOGI & ENGINE" if id_loc else "POWERED BY", 22, Color(1.0, 0.82, 0.38), 2))
	_credits_vbox.add_child(_make_credit_label("Godot Engine 4.7", 26, Color(0.92, 0.9, 0.85), 1))
	_credits_vbox.add_child(_make_credit_label("Effekseer VFX", 26, Color(0.92, 0.9, 0.85), 1))
	_credits_vbox.add_child(_make_spacer(56.0))

	# 6. Special Thanks
	_credits_vbox.add_child(_make_credit_label("TERIMA KASIH KHUSUS" if id_loc else "SPECIAL THANKS", 24, Color(1.0, 0.82, 0.38), 2))
	var thanks_line: String = "DAN KAMU — YANG TELAH MEREBUT TAHTA" if id_loc else "AND YOU — FOR CLAIMING THE THRONE"
	_credits_vbox.add_child(_make_credit_label(thanks_line, 30, Color(1.0, 0.96, 0.86), 2))
	_credits_vbox.add_child(_make_spacer(36.0))
	_credits_vbox.add_child(_make_credit_label("© NOXVERA STUDIO", 22, Color(0.85, 0.72, 0.42), 1))


func _build_congrats_ui() -> void:
	_congrats_root = CenterContainer.new()
	_congrats_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_congrats_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_congrats_root)

	_congrats_card = PanelContainer.new()
	_congrats_card.custom_minimum_size = Vector2(900.0, 480.0)
	_congrats_card.add_theme_stylebox_override(
		"panel",
		MatchResultViewScript.make_panel_style(Color(0.06, 0.055, 0.09, 0.96), Color(0.95, 0.78, 0.35, 0.95), 3, 10, 24)
	)
	_congrats_root.add_child(_congrats_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 26)
	_congrats_card.add_child(margin)

	var outer_vbox: VBoxContainer = VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 16)
	outer_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(outer_vbox)

	# Eyebrow
	_eyebrow_label = Label.new()
	_eyebrow_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eyebrow_label.add_theme_font_override("font", MetalFont)
	_eyebrow_label.add_theme_font_size_override("font_size", 18)
	_eyebrow_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	outer_vbox.add_child(_eyebrow_label)

	# Main Headline
	_headline_label = Label.new()
	_headline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_headline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline_label.add_theme_font_override("font", MetalFont)
	_headline_label.add_theme_font_size_override("font_size", 38)
	_headline_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	_headline_label.add_theme_color_override("font_outline_color", Color(0.18, 0.08, 0.02, 1.0))
	_headline_label.add_theme_constant_override("outline_size", 5)
	outer_vbox.add_child(_headline_label)

	var sep_line: ColorRect = ColorRect.new()
	sep_line.custom_minimum_size = Vector2(0.0, 2.0)
	sep_line.color = Color(0.95, 0.78, 0.35, 0.45)
	outer_vbox.add_child(sep_line)

	# Two-column body
	var body_hbox: HBoxContainer = HBoxContainer.new()
	body_hbox.add_theme_constant_override("separation", 30)
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(body_hbox)

	# Left column: Portrait + Hero meta
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(210.0, 0.0)
	left_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	left_vbox.add_theme_constant_override("separation", 8)
	body_hbox.add_child(left_vbox)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(180.0, 200.0)
	_portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_portrait_frame.add_theme_stylebox_override(
		"panel",
		MatchResultViewScript.make_panel_style(Color(0.03, 0.03, 0.06, 1.0), _hero_color, 3, 8, 12)
	)
	left_vbox.add_child(_portrait_frame)

	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait_frame.add_child(_portrait_rect)

	_hero_name_label = Label.new()
	_hero_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hero_name_label.add_theme_font_override("font", MetalFont)
	_hero_name_label.add_theme_font_size_override("font_size", 26)
	_hero_name_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	left_vbox.add_child(_hero_name_label)

	_hero_title_label = Label.new()
	_hero_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hero_title_label.add_theme_font_override("font", MetalFont)
	_hero_title_label.add_theme_font_size_override("font_size", 17)
	_hero_title_label.add_theme_color_override("font_color", Color(0.84, 0.8, 0.72))
	left_vbox.add_child(_hero_title_label)

	_difficulty_label = Label.new()
	_difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_difficulty_label.add_theme_font_override("font", MetalFont)
	_difficulty_label.add_theme_font_size_override("font_size", 16)
	_difficulty_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	left_vbox.add_child(_difficulty_label)

	# Right column: Progress + Gems + Epic Replay Hook
	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vbox.add_theme_constant_override("separation", 12)
	body_hbox.add_child(right_vbox)

	var progress_row: HBoxContainer = HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 14)
	progress_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	right_vbox.add_child(progress_row)

	var badge_panel: PanelContainer = PanelContainer.new()
	badge_panel.add_theme_stylebox_override(
		"panel",
		MatchResultViewScript.make_panel_style(Color(0.14, 0.11, 0.05, 0.95), Color(0.95, 0.78, 0.35, 0.9), 2, 6, 0)
	)
	progress_row.add_child(badge_panel)

	var badge_margin: MarginContainer = MarginContainer.new()
	badge_margin.add_theme_constant_override("margin_left", 14)
	badge_margin.add_theme_constant_override("margin_right", 14)
	badge_margin.add_theme_constant_override("margin_top", 5)
	badge_margin.add_theme_constant_override("margin_bottom", 5)
	badge_panel.add_child(badge_margin)

	_progress_badge_label = Label.new()
	_progress_badge_label.add_theme_font_override("font", MetalFont)
	_progress_badge_label.add_theme_font_size_override("font_size", 24)
	_progress_badge_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	badge_margin.add_child(_progress_badge_label)

	_gems_hbox = HBoxContainer.new()
	_gems_hbox.add_theme_constant_override("separation", 6)
	_gems_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	progress_row.add_child(_gems_hbox)

	_progress_sub_label = Label.new()
	_progress_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_progress_sub_label.add_theme_font_override("font", MetalFont)
	_progress_sub_label.add_theme_font_size_override("font_size", 20)
	_progress_sub_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.56))
	right_vbox.add_child(_progress_sub_label)

	var hook_panel: PanelContainer = PanelContainer.new()
	hook_panel.add_theme_stylebox_override(
		"panel",
		MatchResultViewScript.make_panel_style(Color(0.04, 0.04, 0.07, 0.88), Color(0.95, 0.78, 0.35, 0.35), 1, 6, 0)
	)
	right_vbox.add_child(hook_panel)

	var hook_margin: MarginContainer = MarginContainer.new()
	hook_margin.add_theme_constant_override("margin_left", 18)
	hook_margin.add_theme_constant_override("margin_right", 18)
	hook_margin.add_theme_constant_override("margin_top", 14)
	hook_margin.add_theme_constant_override("margin_bottom", 14)
	hook_panel.add_child(hook_margin)

	_hook_label = Label.new()
	_hook_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hook_label.add_theme_font_override("font", MetalFont)
	_hook_label.add_theme_font_size_override("font_size", 20)
	_hook_label.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
	_hook_label.add_theme_constant_override("line_spacing", 6)
	hook_margin.add_child(_hook_label)

	_studio_sig_label = Label.new()
	_studio_sig_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_studio_sig_label.add_theme_font_override("font", MetalFont)
	_studio_sig_label.add_theme_font_size_override("font_size", 18)
	_studio_sig_label.add_theme_color_override("font_color", Color(0.88, 0.74, 0.4))
	right_vbox.add_child(_studio_sig_label)

	# Action Dock (single primary button)
	var btn_center: CenterContainer = CenterContainer.new()
	outer_vbox.add_child(btn_center)

	_menu_button = Button.new()
	_menu_button.custom_minimum_size = Vector2(360.0, 52.0)
	_menu_button.add_theme_font_override("font", MetalFont)
	_menu_button.add_theme_font_size_override("font_size", 24)
	_menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MatchResultViewScript.style_command_button(_menu_button, "victory", true)
	_menu_button.pressed.connect(_on_menu_button_pressed)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am and am.has_method("wire_button_sfx"):
		am.call("wire_button_sfx", _menu_button, "confirm", true)
	btn_center.add_child(_menu_button)


func _refresh_congrats_texts() -> void:
	var id_loc: bool = _is_id_locale()
	var hero_name: String = MatchResultViewScript.get_char_display_name(_hero_id)
	var hero_title: String = MatchResultViewScript.get_char_display_title(_hero_id)
	var diff_upper: String = _difficulty.to_upper()
	var remaining: int = maxi(0, _total_heroes - _completed_count)

	_eyebrow_label.text = "★ MODE CERITA TAMAT ★" if id_loc else "★ STORY MODE CLEAR ★"
	_headline_label.text = (
		"SELAMAT! KISAH %s TAMAT!" % hero_name
		if id_loc else
		"CONGRATULATIONS! %s'S STORY COMPLETE!" % hero_name
	)

	var portrait_tex: Texture2D = MatchResultViewScript.get_portrait_texture(_hero_id)
	if portrait_tex:
		_portrait_rect.texture = portrait_tex
	_hero_name_label.text = hero_name
	_hero_title_label.text = hero_title
	_difficulty_label.text = (
		"TINGKAT KESULITAN: %s" % diff_upper
		if id_loc else
		"DIFFICULTY: %s" % diff_upper
	)

	_progress_badge_label.text = "%d / %d" % [_completed_count, _total_heroes]
	for child: Node in _gems_hbox.get_children():
		child.queue_free()
	for i: int in _total_heroes:
		var gem: TextureRect = TextureRect.new()
		gem.texture = GemActiveTex if i < _completed_count else GemEmptyTex
		gem.custom_minimum_size = Vector2(24.0, 24.0)
		gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_gems_hbox.add_child(gem)

	if remaining > 0:
		_progress_sub_label.text = (
			"%d / %d KISAH DITAMATKAN  •  %d PEJUANG LAIN MENUNGGU" % [_completed_count, _total_heroes, remaining]
			if id_loc else
			"%d / %d STORIES COMPLETED  •  %d CHALLENGERS REMAIN" % [_completed_count, _total_heroes, remaining]
		)
		_hook_label.text = (
			"Tahta Fallen kini berada di tangan %s. Namun %d pejuang lainnya masih menyimpan kisah, luka, dan takdir yang berbeda — siapa yang akan kamu bawa merebut tahta berikutnya? Uji juga kemampuanmu di tingkat kesulitan lebih tinggi atau tantang lawanmu di Mode VS!" % [hero_name, remaining]
			if id_loc else
			"The Fallen Throne now bows to %s. Yet %d other challengers still carry untold stories and destinies of their own — who will you lead to the throne next? Push your limits on a higher difficulty or prove your mastery in VS Mode!" % [hero_name, remaining]
		)
	else:
		_progress_sub_label.text = (
			"%d / %d  •  SELURUH TAKDIR FALLEN TELAH DITULIS!" % [_completed_count, _total_heroes]
			if id_loc else
			"%d / %d  •  EVERY FALLEN DESTINY FULFILLED!" % [_completed_count, _total_heroes]
		)
		_hook_label.text = (
			"Kedelapan pejuang telah menuliskan takdirnya di atas Tahta Fallen. Terima kasih telah menamatkan seluruh kisah FALLEN bersama NOXVERA STUDIO! Tantang dirimu di tingkat kesulitan tertinggi atau adu ketangkasan tanpa batas di Mode VS!"
			if id_loc else
			"All eight challengers have etched their destinies upon the Fallen Throne. Thank you for completing every chronicle of FALLEN with NOXVERA STUDIO! Push yourself on the highest difficulty or battle endlessly in VS Mode!"
		)

	_studio_sig_label.text = "— NOXVERA STUDIO —"
	_menu_button.text = "KEMBALI KE MENU UTAMA" if id_loc else "RETURN TO MAIN MENU"


func _apply_accent_styling() -> void:
	if _top_glow:
		_top_glow.color = Color(_hero_color.r, _hero_color.g, _hero_color.b, 0.85)
	if _bottom_glow:
		_bottom_glow.color = Color(_hero_color.r, _hero_color.g, _hero_color.b, 0.85)
	if _portrait_frame:
		_portrait_frame.add_theme_stylebox_override(
			"panel",
			MatchResultViewScript.make_panel_style(Color(0.03, 0.03, 0.06, 1.0), _hero_color, 3, 8, 14)
		)


func _make_credit_label(text: String, font_size: int, color: Color, outline_size: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", MetalFont)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
		lbl.add_theme_constant_override("outline_size", outline_size)
	return lbl


func _make_spacer(height: float) -> Control:
	var sp: Control = Control.new()
	sp.custom_minimum_size = Vector2(0.0, height)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sp
