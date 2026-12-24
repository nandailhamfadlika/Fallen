class_name TutorialOverlay
extends CanvasLayer

## Lost Saga-style Guided Interactive Tutorial Overlay
## Guides P1 (Aron) through 7 playable combat lessons with Butler as sparring AI
## in Temple Ruin. Supports bilingual EN (default) and ID via LocalizationManager.

enum Step {
	INTRO,
	MOVE,
	JUMP,
	DROP_THROUGH,
	GROUND_COMBO,
	AIR_COMBO,
	BLOCK,
	DASH,
	COMPLETE
}

const FONT_PATH: String = "res://assets/fonts/MetalMania-Regular.ttf"
const ARON_PORTRAIT_PATH: String = "res://assets/ui/portraits/portrait_aron.png"
const TYPEWRITER_CPS: float = 54.0

var _stage: BaseStage = null
var _p1: FighterBase = null
var _p2: FighterBase = null

var _current_step: Step = Step.INTRO
var _in_dialogue: bool = true
var _step_transitioning: bool = false

# Dialogue typewriter state
var _dialogue_queue: Array[String] = []
var _dialogue_index: int = 0
var _full_dialogue_text: String = ""
var _visible_chars: float = 0.0
var _is_typing: bool = false
var _blip_accum: int = 0
var _input_cooldown: float = 0.25

# Step progress state
var _progress_current: int = 0
var _progress_target: int = 1
var _move_left_timer: float = 0.0
var _move_right_timer: float = 0.0
var _did_move_left: bool = false
var _did_move_right: bool = false
var _did_ground_jump: bool = false
var _did_double_jump: bool = false

# UI Nodes
var _root: Control
var _tracker_panel: PanelContainer
var _tracker_step_lbl: Label
var _tracker_count_lbl: Label
var _tracker_title_lbl: Label
var _tracker_hint_lbl: Label

var _dialogue_panel: PanelContainer
var _speaker_lbl: Label
var _dialogue_lbl: Label
var _advance_lbl: Label

var _victory_backdrop: ColorRect
var _victory_title_lbl: Label
var _victory_body_lbl: Label
var _btn_main_menu: Button
var _btn_replay: Button

var _title_font: FontFile = null


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if ResourceLoader.exists(FONT_PATH):
		_title_font = load(FONT_PATH) as FontFile
	_build_ui()
	GameManager.practice_controls.device_changed.connect(_refresh_prompts)
	GameManager.ensure_settings_manager().bindings_changed.connect(_on_binding_changed)

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed"):
		lm.locale_changed.connect(_on_locale_changed)


func setup(stage_ref: BaseStage, player_one: FighterBase, player_two: FighterBase) -> void:
	_stage = stage_ref
	_p1 = player_one
	_p2 = player_two

	if _stage and not _stage.match_hit_landed.is_connected(_on_match_hit_landed):
		_stage.match_hit_landed.connect(_on_match_hit_landed)

	if _p1:
		if not _p1.jumped.is_connected(_on_p1_jumped):
			_p1.jumped.connect(_on_p1_jumped)
		if not _p1.platform_dropped_through.is_connected(_on_p1_dropped_through):
			_p1.platform_dropped_through.connect(_on_p1_dropped_through)
		if not _p1.attack_blocked.is_connected(_on_p1_attack_blocked):
			_p1.attack_blocked.connect(_on_p1_attack_blocked)
		if not _p1.state_changed.is_connected(_on_p1_state_changed):
			_p1.state_changed.connect(_on_p1_state_changed)

	_enter_step(Step.INTRO)


func _is_indonesian() -> bool:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("get_locale"):
		return String(lm.call("get_locale")) == "id"
	return TranslationServer.get_locale().begins_with("id")


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "TutorialRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# -------------------------------------------------------------------------
	# 1. TOP MISSION TRACKER CARD
	# -------------------------------------------------------------------------
	var tracker_center := CenterContainer.new()
	tracker_center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tracker_center.offset_top = 86.0
	tracker_center.offset_bottom = 186.0
	tracker_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tracker_center)

	_tracker_panel = PanelContainer.new()
	_tracker_panel.custom_minimum_size = Vector2(480.0, 0.0)
	_tracker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tracker_style := StyleBoxFlat.new()
	tracker_style.bg_color = Color(0.05, 0.07, 0.11, 0.90)
	tracker_style.border_width_left = 2
	tracker_style.border_width_top = 2
	tracker_style.border_width_right = 2
	tracker_style.border_width_bottom = 2
	tracker_style.border_color = Color(0.20, 0.82, 1.0, 0.85)
	tracker_style.corner_radius_top_left = 8
	tracker_style.corner_radius_top_right = 8
	tracker_style.corner_radius_bottom_left = 8
	tracker_style.corner_radius_bottom_right = 8
	tracker_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	tracker_style.shadow_size = 6
	_tracker_panel.add_theme_stylebox_override("panel", tracker_style)
	tracker_center.add_child(_tracker_panel)

	var tracker_margin := MarginContainer.new()
	tracker_margin.add_theme_constant_override("margin_left", 18)
	tracker_margin.add_theme_constant_override("margin_right", 18)
	tracker_margin.add_theme_constant_override("margin_top", 10)
	tracker_margin.add_theme_constant_override("margin_bottom", 10)
	tracker_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_panel.add_child(tracker_margin)

	var tracker_vbox := VBoxContainer.new()
	tracker_vbox.add_theme_constant_override("separation", 4)
	tracker_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tracker_margin.add_child(tracker_vbox)

	var tracker_header := HBoxContainer.new()
	tracker_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tracker_vbox.add_child(tracker_header)

	_tracker_step_lbl = Label.new()
	if _title_font:
		_tracker_step_lbl.add_theme_font_override("font", _title_font)
	_tracker_step_lbl.add_theme_font_size_override("font_size", 16)
	_tracker_step_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.30))
	tracker_header.add_child(_tracker_step_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tracker_header.add_child(spacer)

	_tracker_count_lbl = Label.new()
	if _title_font:
		_tracker_count_lbl.add_theme_font_override("font", _title_font)
	_tracker_count_lbl.add_theme_font_size_override("font_size", 18)
	_tracker_count_lbl.add_theme_color_override("font_color", Color(0.25, 0.90, 1.0))
	tracker_header.add_child(_tracker_count_lbl)

	_tracker_title_lbl = Label.new()
	_tracker_title_lbl.add_theme_font_size_override("font_size", 16)
	_tracker_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	_tracker_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tracker_vbox.add_child(_tracker_title_lbl)

	_tracker_hint_lbl = Label.new()
	_tracker_hint_lbl.add_theme_font_size_override("font_size", 13)
	_tracker_hint_lbl.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90))
	_tracker_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tracker_vbox.add_child(_tracker_hint_lbl)

	_tracker_panel.visible = false

	# -------------------------------------------------------------------------
	# 2. LOST SAGA / STORY DIALOGUE PANEL (ARON ON LEFT)
	# -------------------------------------------------------------------------
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.06
	_dialogue_panel.anchor_right = 0.94
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_top = -196.0
	_dialogue_panel.offset_bottom = -24.0
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var dlg_style := StyleBoxFlat.new()
	dlg_style.bg_color = Color(0.04, 0.05, 0.09, 0.94)
	dlg_style.border_width_left = 2
	dlg_style.border_width_top = 2
	dlg_style.border_width_right = 2
	dlg_style.border_width_bottom = 2
	dlg_style.border_color = Color(0.88, 0.72, 0.28, 0.92)
	dlg_style.corner_radius_top_left = 10
	dlg_style.corner_radius_top_right = 10
	dlg_style.corner_radius_bottom_left = 10
	dlg_style.corner_radius_bottom_right = 10
	dlg_style.shadow_color = Color(0.0, 0.0, 0.0, 0.6)
	dlg_style.shadow_size = 10
	_dialogue_panel.add_theme_stylebox_override("panel", dlg_style)
	_root.add_child(_dialogue_panel)

	var dlg_margin := MarginContainer.new()
	dlg_margin.add_theme_constant_override("margin_left", 18)
	dlg_margin.add_theme_constant_override("margin_right", 22)
	dlg_margin.add_theme_constant_override("margin_top", 14)
	dlg_margin.add_theme_constant_override("margin_bottom", 14)
	_dialogue_panel.add_child(dlg_margin)

	var dlg_hbox := HBoxContainer.new()
	dlg_hbox.add_theme_constant_override("separation", 18)
	dlg_margin.add_child(dlg_hbox)

	# Aron portrait box on the left
	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(132.0, 132.0)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color(0.08, 0.12, 0.18, 1.0)
	p_style.border_width_left = 2
	p_style.border_width_top = 2
	p_style.border_width_right = 2
	p_style.border_width_bottom = 2
	p_style.border_color = Color(0.20, 0.85, 1.0, 0.95)
	p_style.corner_radius_top_left = 6
	p_style.corner_radius_top_right = 6
	p_style.corner_radius_bottom_left = 6
	p_style.corner_radius_bottom_right = 6
	portrait_frame.add_theme_stylebox_override("panel", p_style)
	dlg_hbox.add_child(portrait_frame)

	var portrait_rect := TextureRect.new()
	portrait_rect.custom_minimum_size = Vector2(124.0, 124.0)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists(ARON_PORTRAIT_PATH):
		portrait_rect.texture = load(ARON_PORTRAIT_PATH) as Texture2D
	portrait_frame.add_child(portrait_rect)

	var text_vbox := VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_vbox.add_theme_constant_override("separation", 8)
	dlg_hbox.add_child(text_vbox)

	_speaker_lbl = Label.new()
	if _title_font:
		_speaker_lbl.add_theme_font_override("font", _title_font)
	_speaker_lbl.add_theme_font_size_override("font_size", 22)
	_speaker_lbl.add_theme_color_override("font_color", Color(0.20, 0.86, 1.0))
	text_vbox.add_child(_speaker_lbl)

	_dialogue_lbl = Label.new()
	_dialogue_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue_lbl.add_theme_font_size_override("font_size", 18)
	_dialogue_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_vbox.add_child(_dialogue_lbl)

	_advance_lbl = Label.new()
	_advance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_advance_lbl.add_theme_font_size_override("font_size", 14)
	_advance_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	text_vbox.add_child(_advance_lbl)

	# -------------------------------------------------------------------------
	# 3. TUTORIAL COMPLETE / VICTORY MODAL
	# -------------------------------------------------------------------------
	_victory_backdrop = ColorRect.new()
	_victory_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_backdrop.color = Color(0.02, 0.03, 0.06, 0.78)
	_victory_backdrop.visible = false
	_root.add_child(_victory_backdrop)

	var vic_center := CenterContainer.new()
	vic_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_backdrop.add_child(vic_center)

	var vic_panel := PanelContainer.new()
	vic_panel.custom_minimum_size = Vector2(540.0, 280.0)
	var vic_style := StyleBoxFlat.new()
	vic_style.bg_color = Color(0.06, 0.07, 0.12, 0.97)
	vic_style.border_width_left = 3
	vic_style.border_width_top = 3
	vic_style.border_width_right = 3
	vic_style.border_width_bottom = 3
	vic_style.border_color = Color(0.96, 0.80, 0.28, 1.0)
	vic_style.corner_radius_top_left = 12
	vic_style.corner_radius_top_right = 12
	vic_style.corner_radius_bottom_left = 12
	vic_style.corner_radius_bottom_right = 12
	vic_style.shadow_color = Color(0.0, 0.0, 0.0, 0.7)
	vic_style.shadow_size = 14
	vic_panel.add_theme_stylebox_override("panel", vic_style)
	vic_center.add_child(vic_panel)

	var vic_margin := MarginContainer.new()
	vic_margin.add_theme_constant_override("margin_left", 28)
	vic_margin.add_theme_constant_override("margin_right", 28)
	vic_margin.add_theme_constant_override("margin_top", 26)
	vic_margin.add_theme_constant_override("margin_bottom", 26)
	vic_panel.add_child(vic_margin)

	var vic_vbox := VBoxContainer.new()
	vic_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vic_vbox.add_theme_constant_override("separation", 18)
	vic_margin.add_child(vic_vbox)

	_victory_title_lbl = Label.new()
	_victory_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _title_font:
		_victory_title_lbl.add_theme_font_override("font", _title_font)
	_victory_title_lbl.add_theme_font_size_override("font_size", 36)
	_victory_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.28))
	vic_vbox.add_child(_victory_title_lbl)

	_victory_body_lbl = Label.new()
	_victory_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_body_lbl.add_theme_font_size_override("font_size", 17)
	_victory_body_lbl.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98))
	vic_vbox.add_child(_victory_body_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	vic_vbox.add_child(btn_row)

	_btn_main_menu = _create_styled_button(Color(0.16, 0.45, 0.68), Color(0.25, 0.85, 1.0))
	_btn_main_menu.pressed.connect(_on_return_main_menu_pressed)
	btn_row.add_child(_btn_main_menu)

	_btn_replay = _create_styled_button(Color(0.14, 0.16, 0.24), Color(0.75, 0.65, 0.32))
	_btn_replay.pressed.connect(_on_replay_tutorial_pressed)
	btn_row.add_child(_btn_replay)

	_btn_main_menu.focus_neighbor_right = _btn_replay.get_path()
	_btn_replay.focus_neighbor_left = _btn_main_menu.get_path()

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.wire_button_sfx(_btn_main_menu, "confirm")
		am.wire_button_sfx(_btn_replay, "confirm")


func _create_styled_button(bg_col: Color, border_col: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(210.0, 46.0)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = border_col
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.18)
	hover.border_color = border_col.lightened(0.25)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", normal)
	return btn


func _process(delta: float) -> void:
	if _input_cooldown > 0.0:
		_input_cooldown = maxf(0.0, _input_cooldown - delta)

	# Auto-regenerate HP smoothly in tutorial so neither fighter can ever die
	for f in [_p1, _p2]:
		if is_instance_valid(f) and f.current_hp < f.max_hp:
			if f.current_state not in [FighterBase.State.HURT, FighterBase.State.DEAD]:
				f.current_hp = minf(f.max_hp, f.current_hp + 95.0 * delta)
				f.hp_changed.emit(f.current_hp, f.max_hp)

	# Typewriter reveal
	if _in_dialogue and _is_typing:
		_visible_chars += TYPEWRITER_CPS * delta
		var count: int = int(_visible_chars)
		if count >= _full_dialogue_text.length():
			_dialogue_lbl.visible_characters = -1
			_is_typing = false
		else:
			_dialogue_lbl.visible_characters = count
			if count - _blip_accum >= 4:
				_blip_accum = count
				var am := get_node_or_null("/root/AudioManager")
				if am:
					am.play_sfx("select", 0.04)
		return

	# Active practice polling for movement step
	if not _in_dialogue and not _step_transitioning and _current_step == Step.MOVE:
		if is_instance_valid(_p1) and _p1.input_enabled:
			if not _did_move_left and _p1.velocity.x < -45.0:
				_move_left_timer += delta
				if _move_left_timer >= 0.20:
					_did_move_left = true
					_increment_progress()
			if not _did_move_right and _p1.velocity.x > 45.0:
				_move_right_timer += delta
				if _move_right_timer >= 0.20:
					_did_move_right = true
					_increment_progress()


func _input(event: InputEvent) -> void:
	GameManager.practice_controls.observe(event)
	if _victory_backdrop and _victory_backdrop.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_on_return_main_menu_pressed()
		return
	if _in_dialogue and event.is_action_pressed("ui_cancel") and event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		_stage.pause_menu.toggle_pause()
		return
	if not _in_dialogue or _input_cooldown > 0.0:
		return

	var advance_pressed: bool = false
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_attack"):
		advance_pressed = true
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			advance_pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance_pressed = true

	if advance_pressed:
		get_viewport().set_input_as_handled()
		_handle_dialogue_advance()


func _handle_dialogue_advance() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if _is_typing:
		_is_typing = false
		_dialogue_lbl.visible_characters = -1
		if am:
			am.play_sfx("select")
		return

	if am:
		am.play_sfx("confirm")

	_dialogue_index += 1
	if _dialogue_index < _dialogue_queue.size():
		_show_dialogue_line(_dialogue_queue[_dialogue_index])
		return

	# Finished current step's dialogue queue
	if _current_step == Step.INTRO:
		_enter_step(Step.MOVE)
	elif _current_step == Step.COMPLETE:
		_open_victory_modal()
	else:
		_begin_step_practice()


func _enter_step(new_step: Step) -> void:
	_current_step = new_step
	_step_transitioning = false
	_progress_current = 0
	_move_left_timer = 0.0
	_move_right_timer = 0.0
	_did_move_left = false
	_did_move_right = false
	_did_ground_jump = false
	_did_double_jump = false

	_set_fighters_active(false)
	_set_butler_behavior("idle")

	var is_id: bool = _is_indonesian()
	_speaker_lbl.text = "ARON  •  PEMANDU LATIHAN" if is_id else "ARON  •  COMBAT GUIDE"
	_update_advance_hint()

	match new_step:
		Step.INTRO:
			_tracker_panel.visible = false
			if is_id:
				_dialogue_queue = [
					"Selamat datang di Temple Ruin! Aku Aron. Sebelum kamu turun ke pertarungan sesungguhnya, ayo kita kuasai teknik dasar bersama di sini.",
					"Di seberang sana ada Butler yang bersedia menjadi partner latihan kita. Sudah siap? Ayo kita mulai dari langkah dasar!"
				]
			else:
				_dialogue_queue = [
					"Welcome to the Temple Ruin! I'm Aron. Before you step into real battles for the Throne, let's master the fundamentals together right here.",
					"Over there is Butler, who agreed to be our sparring partner today. Ready? Let's start with basic footwork!"
				]

		Step.MOVE:
			_progress_target = 2
			if is_id:
				_dialogue_queue = ["Pertama, biasakan langkah kakimu. Tekan [A] untuk bergerak ke kiri dan [D] untuk bergerak ke kanan!"]
			else:
				_dialogue_queue = ["First, get comfortable with your movement. Press [A] to move left and [D] to move right!"]

		Step.JUMP:
			_progress_target = 2
			if is_id:
				_dialogue_queue = ["Langkah yang lincah! Sekarang tekan [W] atau [Space] untuk melompat, lalu tekan sekali lagi di udara untuk Double Jump!"]
			else:
				_dialogue_queue = ["Good footwork! Now press [W] or [Space] to jump, then press it once more in mid-air to perform a Double Jump!"]

		Step.DROP_THROUGH:
			_progress_target = 1
			if is_id:
				_dialogue_queue = ["Lihat platform batu tinggi di sisi kiri dan kanan? Lompatlah ke atasnya, lalu tekan [S] untuk turun menembus platform!"]
			else:
				_dialogue_queue = ["See the raised stone platforms on the left and right? Jump up onto one, then press [S] to drop straight down through it!"]

		Step.GROUND_COMBO:
			_progress_target = 3
			_ensure_butler_on_main_floor()
			if is_id:
				_dialogue_queue = ["Saatnya menyerang! Dekati Butler dan tekan [F] berulang kali di darat untuk mendaratkan 3-Hit Ground Combo!"]
			else:
				_dialogue_queue = ["Time to go on the offensive! Approach Butler and press [F] repeatedly on the ground to land a 3-Hit Ground Combo!"]

		Step.AIR_COMBO:
			_progress_target = 2
			_ensure_butler_on_main_floor()
			if is_id:
				_dialogue_queue = ["Pukulan yang mantap! Kamu juga bisa menyerang sambil melayang. Lompat di dekat Butler dengan [W]/[Space] lalu tekan [F] di udara untuk Air Combo!"]
			else:
				_dialogue_queue = ["Solid hits! You can also strike mid-air. Jump near Butler with [W]/[Space] and press [F] while airborne to land an Air Combo!"]

		Step.BLOCK:
			_progress_target = 2
			_ensure_butler_on_main_floor()
			if is_id:
				_dialogue_queue = ["Hati-hati—sekarang Butler akan mulai membalas memukul! Berdiri diam dan tahan [Shift] untuk menahan (Block) serangannya 2 kali!"]
			else:
				_dialogue_queue = ["Heads up—now Butler is going to strike back! Stand still and hold [Shift] to Block 2 of his attacks!"]

		Step.DASH:
			_progress_target = 2
			if is_id:
				_dialogue_queue = ["Pertahanan yang kokoh! Terakhir, teknik Dash untuk menghindar atau mengejar lawan dengan cepat. Tekan [Shift] + [A] atau [D] sebanyak 2 kali!"]
			else:
				_dialogue_queue = ["Great defense! One final technique: Dash lets you evade or close gaps in a flash. Press [Shift] + [A] or [D] twice!"]

		Step.COMPLETE:
			_tracker_panel.visible = false
			if is_id:
				_dialogue_queue = ["Luar biasa! Kamu sudah menguasai semua teknik dasar bertarung di FALLEN. Sekarang kamu siap menghadapi para penantang sesungguhnya. Sampai jumpa di arena!"]
			else:
				_dialogue_queue = ["Outstanding! You have mastered every core fighting technique in FALLEN. You're ready to face real challengers now. See you in the arena!"]

	_update_tracker_labels()
	_in_dialogue = true
	_dialogue_panel.visible = true
	_dialogue_index = 0
	_input_cooldown = 0.22
	_show_dialogue_line(_dialogue_queue[0])


func _update_advance_hint() -> void:
	var controls := GameManager.practice_controls
	if controls.joypad_id >= 0:
		_advance_lbl.text = ("[%s] Lanjut   [%s] Menu" if _is_indonesian() else "[%s] Next   [%s] Menu") % [controls.button("ui_accept"), controls.button("ui_cancel")]
	else:
		_advance_lbl.text = _prompt_text("Tekan [F] / [Enter] / [Space] atau Klik untuk lanjut ▶" if _is_indonesian() else "Press [F] / [Enter] / [Space] or Click to continue ▶")

func _on_binding_changed(profile: String) -> void:
	if profile in ["keyboard_wasd", "joypad_p1"]:
		_refresh_prompts()

func _prompt_text(line: String) -> String:
	var controls := GameManager.practice_controls
	if controls.joypad_id < 0:
		var sm := GameManager.ensure_settings_manager()
		var tokens := {"[A]": "move_left", "[D]": "move_right", "[W]": "jump", "[S]": "down", "[F]": "attack", "Shift": "dodge"}
		for token: String in tokens:
			line = line.replace(token, "{" + tokens[token] + "}")
		for action: String in tokens.values():
			var label: String = sm.key_label("keyboard_wasd", action)
			line = line.replace("{" + action + "}", label if action == "dodge" else "[" + label + "]")
		return line
	if _is_indonesian():
		line = line.replace("[A]", "[LS Kiri]").replace("[D]", "[LS Kanan]").replace("[S]", "[LS Bawah]")
	else:
		line = line.replace("[A]", "[LS Left]").replace("[D]", "[LS Right]").replace("[S]", "[LS Down]")
	for jump in ["[W] / [Space]", "[W]/[Space]", "[W] or [Space]", "[W] atau [Space]"]:
		line = line.replace(jump, "[%s]" % controls.button("p1_jump"))
	return line.replace("[F]", "[%s]" % controls.button("p1_attack")).replace("Shift", controls.button("p1_dodge"))

func _refresh_prompts() -> void:
	_update_advance_hint()
	_update_tracker_labels()
	if _in_dialogue and _dialogue_index < _dialogue_queue.size():
		_full_dialogue_text = _prompt_text(_dialogue_queue[_dialogue_index])
		_dialogue_lbl.text = _full_dialogue_text

func _show_dialogue_line(line: String) -> void:
	_full_dialogue_text = _prompt_text(line)
	_dialogue_lbl.text = _full_dialogue_text
	_dialogue_lbl.visible_characters = 0
	_visible_chars = 0.0
	_blip_accum = 0
	_is_typing = true


func _begin_step_practice() -> void:
	_in_dialogue = false
	_dialogue_panel.visible = false
	_tracker_panel.visible = true
	_update_tracker_labels()
	# Consume the edge of the dialogue confirm button before it becomes Jump.
	_p1.player_input.update()
	_set_fighters_active(true)

	if _current_step == Step.BLOCK:
		_set_butler_behavior("scripted_attack")
	else:
		_set_butler_behavior("idle")


func _set_fighters_active(active: bool) -> void:
	if is_instance_valid(_p1):
		_p1.input_enabled = active
		if not active:
			_p1.velocity.x = 0.0
	if is_instance_valid(_p2):
		_p2.input_enabled = active
		if not active:
			_p2.velocity.x = 0.0


func _set_butler_behavior(mode: String) -> void:
	if is_instance_valid(_p2) and "ai_controller" in _p2 and _p2.ai_controller:
		_p2.ai_controller.tutorial_mode = true
		_p2.ai_controller.tutorial_behavior = mode


func _ensure_butler_on_main_floor() -> void:
	if not is_instance_valid(_p2) or not is_instance_valid(_stage):
		return
	var main_plat: Dictionary = _stage._get_main_platform()
	if not main_plat.is_empty():
		var left_bound: float = float(main_plat.get("safe_left", 360.0))
		var right_bound: float = float(main_plat.get("safe_right", 920.0))
		var top_y: float = float(main_plat.get("top_y", 470.0))
		if _p2.global_position.x < left_bound or _p2.global_position.x > right_bound or _p2.global_position.y < top_y - 120.0:
			var target_x: float = float(main_plat.get("left_x", 320.0)) + float(main_plat.get("width", 640.0)) * 0.65
			_p2.global_position = Vector2(target_x, top_y - 50.0)
			_p2.velocity = Vector2.ZERO


func _increment_progress() -> void:
	if _in_dialogue or _step_transitioning:
		return
	_progress_current = mini(_progress_target, _progress_current + 1)
	_update_tracker_labels()

	var am := get_node_or_null("/root/AudioManager")
	if _progress_current >= _progress_target:
		_step_transitioning = true
		_set_butler_behavior("idle")
		if am:
			am.play_sfx("confirm")
		await get_tree().create_timer(0.55).timeout
		if not is_inside_tree():
			return
		_advance_to_next_step()
	else:
		if am:
			am.play_sfx("select")


func _advance_to_next_step() -> void:
	match _current_step:
		Step.MOVE:
			_enter_step(Step.JUMP)
		Step.JUMP:
			_enter_step(Step.DROP_THROUGH)
		Step.DROP_THROUGH:
			_enter_step(Step.GROUND_COMBO)
		Step.GROUND_COMBO:
			_enter_step(Step.AIR_COMBO)
		Step.AIR_COMBO:
			_enter_step(Step.BLOCK)
		Step.BLOCK:
			_enter_step(Step.DASH)
		Step.DASH:
			_enter_step(Step.COMPLETE)


func _update_tracker_labels() -> void:
	var is_id: bool = _is_indonesian()
	var step_num: int = clampi(int(_current_step), 1, 7)
	_tracker_step_lbl.text = ("LATIHAN %d / 7" if is_id else "LESSON %d / 7") % step_num

	var done: bool = _progress_current >= _progress_target
	_tracker_count_lbl.text = "%d / %d%s" % [_progress_current, _progress_target, " ✓" if done else ""]
	_tracker_count_lbl.add_theme_color_override(
		"font_color",
		Color(0.30, 0.95, 0.45) if done else Color(0.25, 0.90, 1.0)
	)

	match _current_step:
		Step.MOVE:
			_tracker_title_lbl.text = "Gerak Kiri & Kanan — Tekan [A] dan [D]" if is_id else "Move Left & Right — Press [A] and [D]"
			_tracker_hint_lbl.text = "Bergerak ke kiri dan ke kanan di arena." if is_id else "Run both left and right across the floor."
		Step.JUMP:
			_tracker_title_lbl.text = "Lompat & Double Jump — Tekan [W] / [Space] 2x" if is_id else "Jump & Double Jump — Press [W] / [Space] twice"
			_tracker_hint_lbl.text = "Lompat dari tanah, lalu tekan sekali lagi saat di udara." if is_id else "Jump from the floor, then jump again while mid-air."
		Step.DROP_THROUGH:
			_tracker_title_lbl.text = "Turun dari Platform — Tekan [S] di Platform Atas" if is_id else "Drop Through Platform — Press [S] on an Upper Platform"
			_tracker_hint_lbl.text = "Lompat dulu ke platform batu di samping kiri/kanan, lalu tekan [S]." if is_id else "Climb onto the left or right side platform first, then press [S]."
		Step.GROUND_COMBO:
			_tracker_title_lbl.text = "Ground Combo — Tekan [F] Berulang di Darat" if is_id else "Ground Combo — Press [F] Repeatedly on the Ground"
			_tracker_hint_lbl.text = "Dekati Butler dan daratkan 3 pukulan darat." if is_id else "Walk up to Butler and land 3 grounded strikes."
		Step.AIR_COMBO:
			_tracker_title_lbl.text = "Air Combo — Lompat + Tekan [F] di Udara" if is_id else "Air Combo — Jump + Press [F] in Mid-Air"
			_tracker_hint_lbl.text = "Serang Butler saat kamu sedang melayang di udara (2 hit)." if is_id else "Hit Butler while airborne using mid-air attacks (2 hits)."
		Step.BLOCK:
			_tracker_title_lbl.text = "Block Serangan — Tahan [Shift] Sambil Diam" if is_id else "Block Attacks — Hold [Shift] While Standing Still"
			_tracker_hint_lbl.text = "Biarkan Butler mendekat dan tahan 2 pukulannya." if is_id else "Let Butler approach and guard against 2 of his strikes."
		Step.DASH:
			_tracker_title_lbl.text = "Dash Cepat — Tekan [Shift] + [A] atau [D]" if is_id else "Quick Dash — Press [Shift] + [A] or [D]"
			_tracker_hint_lbl.text = "Tekan Shift bersamaan dengan arah gerak (cooldown 2 detik)." if is_id else "Press Shift together with a movement direction (2s cooldown)."
	_tracker_title_lbl.text = _prompt_text(_tracker_title_lbl.text)
	_tracker_hint_lbl.text = _prompt_text(_tracker_hint_lbl.text)


# =============================================================================
# SIGNAL CALLBACKS FROM FIGHTER & STAGE
# =============================================================================

func _on_p1_jumped(is_double_jump: bool) -> void:
	if _in_dialogue or _step_transitioning or _current_step != Step.JUMP:
		return
	if not is_double_jump and not _did_ground_jump:
		_did_ground_jump = true
		_increment_progress()
	elif is_double_jump and not _did_double_jump:
		_did_double_jump = true
		_increment_progress()


func _on_p1_dropped_through() -> void:
	if _in_dialogue or _step_transitioning or _current_step != Step.DROP_THROUGH:
		return
	_increment_progress()


func _on_match_hit_landed(target: Node2D, _data: CombatData, attacker: FighterBase) -> void:
	if _in_dialogue or _step_transitioning:
		return
	if attacker != _p1 or target != _p2:
		return

	var airborne_hit: bool = not _p1.is_on_floor() or ("is_air_combo" in _p1 and bool(_p1.is_air_combo))
	if _current_step == Step.GROUND_COMBO and not airborne_hit:
		_increment_progress()
	elif _current_step == Step.AIR_COMBO and airborne_hit:
		_increment_progress()


func _on_p1_attack_blocked(_data: CombatData) -> void:
	if _in_dialogue or _step_transitioning or _current_step != Step.BLOCK:
		return
	_increment_progress()


func _on_p1_state_changed(_old_state: int, new_state: int) -> void:
	if _in_dialogue or _step_transitioning or _current_step != Step.DASH:
		return
	if new_state == FighterBase.State.DASH:
		_increment_progress()


# =============================================================================
# VICTORY MODAL & LOCALIZATION REFRESH
# =============================================================================

func _open_victory_modal() -> void:
	_in_dialogue = false
	_dialogue_panel.visible = false
	_tracker_panel.visible = false
	_set_fighters_active(false)
	_set_butler_behavior("idle")

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("victory")
		am.suppress_select_for(100)

	_refresh_victory_texts()
	_victory_backdrop.visible = true
	if _btn_main_menu:
		_btn_main_menu.grab_focus()


func _refresh_victory_texts() -> void:
	var is_id: bool = _is_indonesian()
	if _victory_title_lbl:
		_victory_title_lbl.text = "TUTORIAL SELESAI!" if is_id else "TUTORIAL COMPLETE!"
	if _victory_body_lbl:
		_victory_body_lbl.text = (
			"Selamat! Kamu telah menyelesaikan seluruh latihan dasar bersama Aron dan Butler.\nSekarang kamu siap bertarung di FALLEN!"
			if is_id
			else "Congratulations! You have completed all basic combat lessons with Aron and Butler.\nYou are ready to battle in FALLEN!"
		)
	if _btn_main_menu:
		_btn_main_menu.text = "KEMBALI KE MAIN MENU" if is_id else "RETURN TO MAIN MENU"
	if _btn_replay:
		_btn_replay.text = "ULANGI TUTORIAL" if is_id else "REPLAY TUTORIAL"


func _on_locale_changed(_new_locale: String) -> void:
	_update_tracker_labels()
	_refresh_victory_texts()


func _on_return_main_menu_pressed() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("go_to_main_menu"):
		gm.call("go_to_main_menu")


func _on_replay_tutorial_pressed() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("start_tutorial"):
		gm.call("start_tutorial")
