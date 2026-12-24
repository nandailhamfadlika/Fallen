extends CampaignCharacterSelect

## Character & Arena Selection for Training Mode.
## Inherits shared animated idle preview, 4x2 focus-neighbor grid lock, header spacing,
## true character accent styling, and Left Stick Schmitt-trigger hysteresis from CampaignCharacterSelect.
## Reused both as:
## 1) Standalone scene opened from Main Menu -> VS MODE -> TRAINING
## 2) Embedded overlay opened from Pause Menu -> Change Character / Change Map in Training Arena

signal cancelled
signal confirmed(character_id: String, stage_id: String)

var map_only := false
var _arena_id: String
var _arena_buttons: Dictionary = {}
var _arena_order: Array[String] = []

@onready var arena_page: HBoxContainer = $ArenaPage
@onready var preview: TextureRect = $ArenaPage/Showcase/Frame/Preview

func _is_standalone_scene() -> bool:
	return get_parent() == get_tree().root

# Reuse the Campaign portraits, animated idle showcase, and focus helpers without running campaign control gate.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_awaiting_control_bind = false
	if _is_standalone_scene():
		GameManager.game_mode = "training"
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_bgm("main_menu", 0.4)

	if not GameManager.practice_controls.device_changed.is_connected(_update_hint):
		GameManager.practice_controls.device_changed.connect(_update_hint)

	_arena_id = GameManager.selected_stage
	_apply_header_frame_spacing()
	_ensure_showcase_idle_preview()

	btn_back.focus_mode = Control.FOCUS_NONE
	btn_start.focus_mode = Control.FOCUS_NONE

	_setup_roster_buttons()
	_wire_roster_focus_neighbors()
	for i in CHARACTERS.size():
		if CHARACTERS[i].id == GameManager.p1_character:
			selected_index = i

	btn_back.pressed.connect(_on_back_pressed)
	btn_start.pressed.connect(_on_start_pressed)
	for button in [btn_back, btn_start]:
		AudioManager.wire_button_sfx(button, "", true)
	btn_back.text = "◀ " + tr("UI_BACK")
	$HeaderTitle.text = tr("UI_TRAINING")
	$MainHBox/RightRoster/RosterHeader.text = "PETARUNG" if _is_indonesian() else "ROSTER OF WARRIORS"

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and not lm.locale_changed.is_connected(_on_training_locale_changed):
		lm.locale_changed.connect(_on_training_locale_changed)

	_select_character(selected_index)
	_show_page(map_only)

func _exit_tree() -> void:
	super._exit_tree()
	if GameManager and GameManager.practice_controls:
		if GameManager.practice_controls.device_changed.is_connected(_update_hint):
			GameManager.practice_controls.device_changed.disconnect(_update_hint)
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and lm.locale_changed.is_connected(_on_training_locale_changed):
		lm.locale_changed.disconnect(_on_training_locale_changed)

func _on_training_locale_changed(_locale: String) -> void:
	_apply_header_frame_spacing()
	btn_back.text = "◀ " + tr("UI_BACK")
	$HeaderTitle.text = tr("UI_TRAINING")
	$MainHBox/RightRoster/RosterHeader.text = "PETARUNG" if _is_indonesian() else "ROSTER OF WARRIORS"
	if arena_page.visible:
		$HeaderSubtitle.text = "PILIH ARENA" if _is_indonesian() else "SELECT ARENA"
	else:
		$HeaderSubtitle.text = tr("CS_HEADER")
	_select_character(selected_index)
	_update_hint()

func _select_character(idx: int) -> void:
	super._select_character(idx)
	btn_start.text = tr("UI_CONFIRM") + " ▶"

func _on_button_clicked(idx: int) -> void:
	_select_character(idx)
	_on_start_pressed()

func _show_page(choose_map: bool) -> void:
	$MainHBox.visible = not choose_map
	arena_page.visible = choose_map
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(60)
	if choose_map:
		if _arena_buttons.is_empty():
			_build_arena_list()
		if not _arena_buttons.has(_arena_id) and not _arena_order.is_empty():
			_arena_id = _arena_order[0]
		$HeaderSubtitle.text = "PILIH ARENA" if _is_indonesian() else "SELECT ARENA"
		if _arena_buttons.has(_arena_id):
			_preview_arena(_arena_id)
			_arena_buttons[_arena_id].grab_focus()
	else:
		$HeaderSubtitle.text = tr("CS_HEADER")
		if selected_index >= 0 and selected_index < button_nodes.size():
			button_nodes[selected_index].grab_focus()
	_update_hint()

func _restore_page_or_roster_focus() -> bool:
	return _restore_page_focus_if_lost()

func _restore_page_focus_if_lost() -> bool:
	if get_viewport().gui_get_focus_owner() != null:
		return false
	if arena_page.visible:
		if _arena_buttons.has(_arena_id):
			_arena_buttons[_arena_id].grab_focus()
			return true
	return _restore_roster_focus_if_lost()

func _update_hint() -> void:
	var controls := GameManager.practice_controls
	var prefix := "%s   •   " % CHARACTERS[selected_index].name if arena_page.visible else ""
	if controls.joypad_id >= 0:
		status_hint.text = prefix + "[D-Pad / LS]   [%s]   [%s]" % [controls.button("ui_accept"), controls.button("ui_cancel")]
	else:
		var sm := GameManager.ensure_settings_manager()
		status_hint.text = prefix + "[%s / %s]   [ENTER / %s / %s]   [ESC]" % [sm.direction_label("keyboard_wasd"), sm.direction_label("keyboard_arrows"), sm.key_label("keyboard_wasd", "attack"), sm.key_label("keyboard_arrows", "attack")]

func _build_arena_list() -> void:
	_arena_buttons.clear()
	_arena_order.clear()
	for id: String in GameManager.STAGES:
		if not ResourceLoader.exists(GameManager.STAGES[id]):
			continue
		var button := Button.new()
		button.text = LoadingScreen.STAGE_TITLES.get(id, id.capitalize().to_upper())
		button.custom_minimum_size.y = 42
		button.add_theme_font_size_override("font_size", 20)
		var base_norm: StyleBox = _base_btn_normal_style if _base_btn_normal_style else button_nodes[0].get_theme_stylebox("normal")
		var base_foc: StyleBox = _base_btn_focus_style if _base_btn_focus_style else button_nodes[0].get_theme_stylebox("focus")
		button.add_theme_stylebox_override("normal", base_norm)
		button.add_theme_stylebox_override("focus", base_foc)
		button.add_theme_stylebox_override("hover", base_foc)
		$ArenaPage/Arenas.add_child(button)
		_arena_buttons[id] = button
		_arena_order.append(id)
		button.focus_entered.connect(_preview_arena.bind(id))
		button.mouse_entered.connect(button.grab_focus)
		button.pressed.connect(_on_start_pressed)
		AudioManager.wire_button_sfx(button, "", true)

	var total := _arena_order.size()
	for i in range(total):
		var cur_btn: Button = _arena_buttons[_arena_order[i]]
		var prev_btn: Button = _arena_buttons[_arena_order[(i - 1 + total) % total]]
		var next_btn: Button = _arena_buttons[_arena_order[(i + 1) % total]]
		cur_btn.focus_neighbor_top = prev_btn.get_path()
		cur_btn.focus_neighbor_bottom = next_btn.get_path()
		cur_btn.focus_neighbor_left = cur_btn.get_path()
		cur_btn.focus_neighbor_right = cur_btn.get_path()

	if not _arena_buttons.has(_arena_id) and not _arena_order.is_empty():
		_arena_id = _arena_order[0]

func _preview_arena(id: String) -> void:
	_arena_id = id
	var preview_path: String = str(LoadingScreen.STAGE_PREVIEWS.get(id, ""))
	if not preview_path.is_empty() and ResourceLoader.exists(preview_path):
		preview.texture = load(preview_path)
	if _arena_buttons.has(id):
		$ArenaPage/Showcase/ArenaName.text = _arena_buttons[id].text
	for key in _arena_buttons:
		_arena_buttons[key].modulate = Color(1, 0.82, 0.48) if key == id else Color.WHITE

func _on_start_pressed() -> void:
	if transition_started or btn_start.disabled:
		return
	var data: Dictionary = CHARACTERS[selected_index]
	if data.get("locked", false):
		AudioManager.play_sfx("back")
		return
	AudioManager.play_sfx("confirm")
	if not arena_page.visible:
		_show_page(true)
		return
	transition_started = true
	var chosen_char: String = str(data["id"])
	if _is_standalone_scene():
		GameManager.start_training(chosen_char, _arena_id)
	else:
		confirmed.emit(chosen_char, _arena_id)

func _on_back_pressed() -> void:
	if transition_started:
		return
	AudioManager.play_sfx("back")
	if arena_page.visible and not map_only:
		_show_page(false)
	else:
		transition_started = true
		if _is_standalone_scene():
			GameManager.go_to_main_menu()
		else:
			cancelled.emit()

func _input(event: InputEvent) -> void:
	if transition_started:
		get_viewport().set_input_as_handled()
		return

	GameManager.practice_controls.observe(event)

	if event is InputEventJoypadMotion:
		if _filter_joypad_motion_hysteresis(event as InputEventJoypadMotion):
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
		return

	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		_on_start_pressed()
		return

	if (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
		if _restore_page_focus_if_lost():
			get_viewport().set_input_as_handled()

func _unhandled_input(_event: InputEvent) -> void:
	# Native button focus handles the project's UI actions, including gamepads.
	pass
