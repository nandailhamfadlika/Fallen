extends CampaignCharacterSelect

signal cancelled
signal confirmed(character_id: String, stage_id: String)

var map_only := false
var _arena_id: String
var _arena_buttons: Dictionary = {}

@onready var arena_page: HBoxContainer = $ArenaPage
@onready var preview: TextureRect = $ArenaPage/Showcase/Frame/Preview

# Reuse the Story portraits and showcase without running campaign setup or device binding.
func _ready() -> void:
	GameManager.practice_controls.device_changed.connect(_update_hint)
	_arena_id = GameManager.selected_stage
	_setup_roster_buttons()
	for i in CHARACTERS.size():
		if CHARACTERS[i].id == GameManager.p1_character:
			selected_index = i
		button_nodes[i].mouse_entered.connect(button_nodes[i].grab_focus)
		button_nodes[i].focus_exited.connect(_animate_button.bind(button_nodes[i], false))
	btn_back.pressed.connect(_on_back_pressed)
	btn_start.pressed.connect(_on_start_pressed)
	for button in [btn_back, btn_start]:
		AudioManager.wire_button_sfx(button, "", true)
	btn_back.text = tr("UI_BACK")
	$HeaderTitle.text = tr("UI_TRAINING")
	$MainHBox/RightRoster/RosterHeader.text = "PETARUNG" if _is_indonesian() else "ROSTER OF WARRIORS"
	_select_character(selected_index)
	_show_page(map_only)

func _select_character(idx: int) -> void:
	super._select_character(idx)
	btn_start.text = tr("UI_CONFIRM")

func _on_button_clicked(idx: int) -> void:
	_select_character(idx)
	_on_start_pressed()

func _show_page(choose_map: bool) -> void:
	$MainHBox.visible = not choose_map
	arena_page.visible = choose_map
	if choose_map:
		if _arena_buttons.is_empty():
			_build_arena_list()
		$HeaderSubtitle.text = "PILIH ARENA" if _is_indonesian() else "SELECT ARENA"
		_arena_buttons[_arena_id].grab_focus()
	else:
		$HeaderSubtitle.text = tr("CS_HEADER")
		button_nodes[selected_index].grab_focus()
	_update_hint()

func _update_hint() -> void:
	var controls := GameManager.practice_controls
	var prefix := "%s   •   " % CHARACTERS[selected_index].name if arena_page.visible else ""
	if controls.joypad_id >= 0:
		status_hint.text = prefix + "[D-Pad / LS]   [%s]   [%s]" % [controls.button("ui_accept"), controls.button("ui_cancel")]
	else:
		status_hint.text = prefix + ("[W/S]" if arena_page.visible else "[WASD]") + "   [ENTER / F]   [ESC]"

func _build_arena_list() -> void:
	for id: String in GameManager.STAGES:
		if not ResourceLoader.exists(GameManager.STAGES[id]):
			continue
		var button := Button.new()
		button.text = LoadingScreen.STAGE_TITLES.get(id, id.capitalize().to_upper())
		button.custom_minimum_size.y = 42
		button.add_theme_font_size_override("font_size", 20)
		for state in ["normal", "focus", "hover"]:
			button.add_theme_stylebox_override(state, button_nodes[0].get_theme_stylebox(state))
		$ArenaPage/Arenas.add_child(button)
		_arena_buttons[id] = button
		button.focus_entered.connect(_preview_arena.bind(id))
		button.mouse_entered.connect(button.grab_focus)
		button.pressed.connect(_on_start_pressed)
		AudioManager.wire_button_sfx(button, "", true)
	if not _arena_buttons.has(_arena_id):
		_arena_id = _arena_buttons.keys().front()

func _preview_arena(id: String) -> void:
	_arena_id = id
	preview.texture = load(LoadingScreen.STAGE_PREVIEWS[id])
	$ArenaPage/Showcase/ArenaName.text = _arena_buttons[id].text
	for key in _arena_buttons:
		_arena_buttons[key].modulate = Color(1, 0.82, 0.48) if key == id else Color.WHITE

func _on_start_pressed() -> void:
	if transition_started or btn_start.disabled:
		return
	AudioManager.play_sfx("confirm")
	if not arena_page.visible:
		_show_page(true)
		return
	transition_started = true
	confirmed.emit(CHARACTERS[selected_index].id, _arena_id)

func _on_back_pressed() -> void:
	if transition_started:
		return
	AudioManager.play_sfx("back")
	if arena_page.visible and not map_only:
		_show_page(false)
	else:
		transition_started = true
		cancelled.emit()

func _input(event: InputEvent) -> void:
	GameManager.practice_controls.observe(event)
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()

func _unhandled_input(_event: InputEvent) -> void:
	# Native button focus handles the project's UI actions, including gamepads.
	pass
