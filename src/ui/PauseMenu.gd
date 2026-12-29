class_name PauseMenu
extends CanvasLayer

signal match_restarted()
signal before_resume
signal training_reset_positions
signal training_reset_hp
signal training_reset_statistics
signal training_behavior_changed(behavior: DummyTarget.Behavior)

var training_hp_button: Button
var training_stats_button: Button
var training_behavior_button: Button
var _behavior := DummyTarget.Behavior.IDLE

var training_map_button: Button
var training_regen_button: Button
var settings_overlay: Control
var training_select: Control

@onready var panel: Control = $Control
@onready var menu_panel: Control = $Control/CenterContainer/PanelContainer
@onready var title_label: Label = $Control/CenterContainer/PanelContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $Control/CenterContainer/PanelContainer/VBoxContainer/SubtitleLabel
@onready var resume_button: Button = $Control/CenterContainer/PanelContainer/VBoxContainer/ResumeButton
@onready var restart_button: Button = $Control/CenterContainer/PanelContainer/VBoxContainer/RestartButton
@onready var char_select_button: Button = $Control/CenterContainer/PanelContainer/VBoxContainer/CharSelectButton
@onready var options_button: Button = $Control/CenterContainer/PanelContainer/VBoxContainer/OptionsButton
@onready var quit_button: Button = $Control/CenterContainer/PanelContainer/VBoxContainer/QuitButton
@onready var help_label: Label = $Control/CenterContainer/PanelContainer/VBoxContainer/HelpLabel

# Confirmation Modal
@onready var confirm_modal: Control = $Control/ConfirmCenterContainer
@onready var confirm_title: Label = $Control/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ConfirmTitle
@onready var confirm_msg: Label = $Control/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ConfirmMessage
@onready var confirm_yes_btn: Button = $Control/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ButtonBox/ConfirmYesBtn
@onready var confirm_no_btn: Button = $Control/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ButtonBox/ConfirmNoBtn

# Audio Options Modal
@onready var options_modal: Control = $Control/OptionsCenterContainer
@onready var options_title: Label = $Control/OptionsCenterContainer/OptionsPanel/MarginContainer/VBoxContainer/OptionsTitle
@onready var audio_settings_group: VBoxContainer = $Control/OptionsCenterContainer/OptionsPanel/MarginContainer/VBoxContainer/AudioSettingsGroup
@onready var options_close_btn: Button = $Control/OptionsCenterContainer/OptionsPanel/MarginContainer/VBoxContainer/OptionsCloseBtn

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false
	if GameManager.game_mode in ["training", "tutorial"]:
		GameManager.practice_controls.device_changed.connect(_update_practice_hint)
	if GameManager.game_mode == "training":
		training_hp_button = _add_training_reset(restart_button, "TrainingResetHP", training_reset_hp)
		training_stats_button = _add_training_reset(training_hp_button, "TrainingResetStatistics", training_reset_statistics)
		training_map_button = char_select_button.duplicate(0) as Button
		training_map_button.name = "TrainingMapButton"
		char_select_button.add_sibling(training_map_button)
		training_map_button.pressed.connect(_open_training_select.bind(true))
		AudioManager.wire_button_sfx(training_map_button, "", true)
		training_regen_button = char_select_button.duplicate(0) as Button
		training_regen_button.name = "TrainingRegenButton"
		training_map_button.add_sibling(training_regen_button)
		training_regen_button.pressed.connect(_toggle_training_regen)
		GameManager.ensure_settings_manager().settings_changed.connect(_on_training_settings_changed)
		AudioManager.wire_button_sfx(training_regen_button, "", true)
		training_behavior_button = char_select_button.duplicate(0) as Button
		training_behavior_button.name = "TrainingBehaviorButton"
		training_regen_button.add_sibling(training_behavior_button)
		training_behavior_button.pressed.connect(_cycle_behavior.bind(1))
		AudioManager.wire_button_sfx(training_behavior_button, "", true)
	if confirm_modal:
		confirm_modal.visible = false
	if options_modal:
		options_modal.visible = false

	var am := get_node_or_null("/root/AudioManager")
	if am:
		for btn in [resume_button, restart_button, char_select_button, options_button, quit_button, confirm_yes_btn, confirm_no_btn, options_close_btn]:
			am.wire_button_sfx(btn, "", true)

	if audio_settings_group and options_close_btn:
		var last_slider: Control = audio_settings_group.get_last_focusable()
		if last_slider:
			last_slider.focus_neighbor_bottom = options_close_btn.get_path()
			options_close_btn.focus_neighbor_top = last_slider.get_path()

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed"):
		lm.locale_changed.connect(func(_l: String): _update_localized_texts())
	_update_localized_texts()

func _add_training_reset(previous: Button, node_name: String, action: Signal) -> Button:
	var button := restart_button.duplicate(0) as Button
	button.name = node_name
	previous.add_sibling(button)
	button.pressed.connect(_apply_training_reset.bind(action))
	AudioManager.wire_button_sfx(button, "", true)
	return button

func _apply_training_reset(action: Signal) -> void:
	action.emit()
	resume_game()

func _cycle_behavior(direction: int) -> void:
	_behavior = wrapi(_behavior + direction, 0, DummyTarget.Behavior.size()) as DummyTarget.Behavior
	_update_behavior_label()
	training_behavior_changed.emit(_behavior)

func _update_behavior_label() -> void:
	var labels := ["DIAM", "BLOK", "LOMPAT", "SERANG"] if LocalizationManager.get_locale() == "id" else ["IDLE", "BLOCK", "JUMP", "ATTACK"]
	training_behavior_button.text = "DUMMY  [ < %s > ]" % labels[_behavior]

func _toggle_training_regen() -> void:
	GameManager.ensure_settings_manager().set_training_auto_regen(not GameManager.training_auto_regen)

func _on_training_settings_changed(category: String) -> void:
	if category in ["gameplay", "all"]:
		_update_regen_label()

func _update_regen_label() -> void:
	var label := "REGENERASI DUMMY" if LocalizationManager.get_locale() == "id" else "DUMMY AUTO REGEN"
	training_regen_button.text = "%s  [%s]" % [label, "ON" if GameManager.training_auto_regen else "OFF"]

func _update_localized_texts() -> void:
	if training_map_button:
		var is_id := LocalizationManager.get_locale() == "id"
		training_hp_button.text = "PULIHKAN HP" if is_id else "RESET HP"
		training_stats_button.text = "ATUR ULANG STATISTIK" if is_id else "RESET STATISTICS"
		_update_regen_label()
		_update_behavior_label()
		training_map_button.text = "GANTI ARENA" if LocalizationManager.get_locale() == "id" else "CHANGE MAP"
	if resume_button: resume_button.text = tr("UI_RESUME")
	if restart_button:
		if GameManager.game_mode == "training":
			restart_button.text = tr("PAUSE_RESET_POS")
		elif GameManager.game_mode == "campaign":
			restart_button.text = tr("PAUSE_RESTART_ROUND")
		elif GameManager.game_mode == "tutorial":
			var lm := get_node_or_null("/root/LocalizationManager")
			var is_id: bool = lm != null and lm.has_method("get_locale") and String(lm.call("get_locale")) == "id"
			restart_button.text = "ULANGI TUTORIAL" if is_id else "RESTART TUTORIAL"
		else:
			restart_button.text = tr("UI_REMATCH")
	if char_select_button:
		if GameManager.game_mode == "campaign":
			char_select_button.text = tr("PAUSE_LEVEL_SELECT")
		elif GameManager.game_mode == "training":
			char_select_button.text = tr("PAUSE_CHANGE_CHAR_BTN")
		else:
			char_select_button.text = tr("UI_CHARACTER_SELECT")
	if options_button: options_button.text = tr("UI_OPTIONS")
	if quit_button: quit_button.text = tr("UI_MAIN_MENU")
	if confirm_yes_btn: confirm_yes_btn.text = tr("UI_YES")
	if confirm_no_btn: confirm_no_btn.text = tr("UI_NO")
	if options_title: options_title.text = tr("OPT_HEADER")
	if options_close_btn: options_close_btn.text = tr("UI_BACK")
	if confirm_modal and confirm_modal.visible:
		_open_confirm_modal()
	elif panel and panel.visible:
		_setup_pause_ui()

func _input(event: InputEvent) -> void:
	if training_select or (settings_overlay and settings_overlay.visible):
		return
	var practice := GameManager.game_mode in ["training", "tutorial"]
	if practice:
		GameManager.practice_controls.observe(event)
	if training_behavior_button and training_behavior_button.has_focus() and panel.visible and not confirm_modal.visible:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			get_viewport().set_input_as_handled()
			_cycle_behavior(1 if event.is_action_pressed("ui_right") else -1)
			return
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if panel.visible:
			if options_modal and options_modal.visible:
				_close_options_modal()
			elif confirm_modal and confirm_modal.visible:
				_close_confirm_modal()
			else:
				resume_game("back")
		else:
			toggle_pause()
	elif event.is_action_pressed("ui_cancel"):
		if panel.visible:
			if practice:
				get_viewport().set_input_as_handled()
			if options_modal and options_modal.visible:
				_close_options_modal()
			elif confirm_modal and confirm_modal.visible:
				_close_confirm_modal()
			elif practice:
				resume_game("back")
	elif event.is_action_pressed("restart") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R):
		get_viewport().set_input_as_handled()
		restart_match()

func _exit_tree() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.set_bgm_ducked(false, 0.15)

func toggle_pause() -> void:
	var new_paused = !get_tree().paused
	get_tree().paused = new_paused
	panel.visible = new_paused
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
		am.set_bgm_ducked(new_paused, 0.2)
		if new_paused:
			am.suppress_select_for(80)
	if new_paused:
		_setup_pause_ui()

func _unpause_and_hide() -> void:
	# Sample held buttons before resuming so Cancel cannot also start an attack.
	before_resume.emit()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.set_bgm_ducked(false, 0.2)
	get_tree().paused = false
	panel.visible = false
	if confirm_modal:
		confirm_modal.visible = false
	if options_modal:
		options_modal.visible = false

func _setup_pause_ui() -> void:
	if confirm_modal:
		confirm_modal.visible = false
	if options_modal:
		options_modal.visible = false
	menu_panel.visible = true

	var gm = GameManager
	var mode = gm.game_mode if gm else "pvp"

	if mode == "campaign":
		char_select_button.visible = true
		title_label.text = tr("PAUSE_CAMPAIGN_TITLE")
		title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25)) # Campaign Gold
		var cur_stage = gm.campaign_stage_index if gm else 1
		var opp = gm.p2_character.to_upper() if gm else "OPPONENT"
		subtitle_label.visible = true
		subtitle_label.text = tr("PAUSE_STAGE_SUBTITLE") % [cur_stage, opp]
		subtitle_label.add_theme_color_override("font_color", Color(0.9, 0.78, 0.4))
		
		# Allow quick round restart and Level Select in campaign mode
		restart_button.visible = true
		restart_button.disabled = false
		restart_button.text = tr("PAUSE_RESTART_ROUND")
		char_select_button.text = tr("PAUSE_LEVEL_SELECT")
		help_label.text = "Campaign: %s | Souls: %d" % [gm.campaign_difficulty.to_upper(), gm.round_stocks]
	elif mode == "tutorial":
		var lm := get_node_or_null("/root/LocalizationManager")
		var is_id: bool = lm != null and lm.has_method("get_locale") and String(lm.call("get_locale")) == "id"
		title_label.text = "TUTORIAL"
		title_label.add_theme_color_override("font_color", Color(0.2, 0.85, 1.0))
		subtitle_label.visible = true
		subtitle_label.text = "Latihan Dasar bersama Aron & Butler" if is_id else "Guided Basics with Aron & Butler"
		subtitle_label.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))

		restart_button.visible = true
		restart_button.text = "ULANGI TUTORIAL" if is_id else "RESTART TUTORIAL"
		char_select_button.visible = false
		_update_practice_hint()
	elif mode == "training":
		char_select_button.visible = true
		title_label.text = tr("PAUSE_TRAINING_TITLE")
		title_label.add_theme_color_override("font_color", Color(0.4, 0.9, 0.4)) # Green
		subtitle_label.visible = true
		subtitle_label.text = tr("PAUSE_TRAINING_SUBTITLE")
		subtitle_label.add_theme_color_override("font_color", Color(0.7, 0.9, 0.7))
		
		restart_button.visible = true
		char_select_button.text = tr("PAUSE_CHANGE_CHAR_BTN")
		_update_practice_hint()
	else:
		# PVP / VS Mode
		char_select_button.visible = true
		title_label.text = tr("PAUSE_VS_TITLE")
		title_label.add_theme_color_override("font_color", Color(0.3, 0.85, 1.0)) # Cyan
		var num_players = gm.active_players.size() if gm else 2
		subtitle_label.visible = true
		subtitle_label.text = tr("PAUSE_VS_SUBTITLE") % num_players
		subtitle_label.add_theme_color_override("font_color", Color(0.6, 0.8, 0.9))
		
		restart_button.visible = true
		restart_button.text = tr("UI_REMATCH")
		char_select_button.text = tr("UI_CHARACTER_SELECT")
		var time_text = "Infinite Time" if gm and gm.round_time_limit <= 0 else ("%ds" % gm.round_time_limit if gm else "99s")
		if gm and gm.is_vs_com_mode():
			subtitle_label.text = "PLAYER VS COM (%s)" % gm.get_difficulty_display_name()
			help_label.text = "VS COM (%s): %d Stocks | %s" % [gm.get_difficulty_display_name(), gm.round_stocks, time_text]
		else:
			subtitle_label.text = tr("PAUSE_VS_SUBTITLE") % num_players
			help_label.text = "Local VS: %d Stocks | %s" % [gm.round_stocks, time_text]

	resume_button.grab_focus()

func _update_practice_hint() -> void:
	var controls := GameManager.practice_controls
	var reset := controls.button("restart") if controls.joypad_id >= 0 else "R"
	var is_id := LocalizationManager.get_locale() == "id"
	if GameManager.game_mode == "tutorial":
		help_label.text = ("[%s] Ulangi tutorial" if is_id else "[%s] Restart tutorial") % reset
	else:
		restart_button.text = tr("PAUSE_RESET_POS").replace("[R]", "[%s]" % reset)
		help_label.text = ("[%s] Atur ulang posisi" if is_id else "[%s] Reset positions") % reset

func resume_game(sfx_key: String = "confirm") -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and not sfx_key.is_empty():
		am.play_sfx(sfx_key)
	_unpause_and_hide()

func restart_match() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	_unpause_and_hide()
	if GameManager.game_mode == "campaign":
		GameManager.retry_campaign_stage()
		return
	if GameManager.game_mode == "training":
		training_reset_positions.emit()
		return
	match_restarted.emit()
	get_tree().reload_current_scene()

func _on_resume_button_pressed() -> void:
	resume_game("confirm")

func _on_restart_button_pressed() -> void:
	restart_match()

func _on_char_select_button_pressed() -> void:
	if GameManager.game_mode == "training":
		_open_training_select(false)
		return
	if GameManager.game_mode == "campaign":
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("confirm")
		_unpause_and_hide()
		GameManager.go_to_campaign_level_select(GameManager.p1_character)
		return
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	_open_confirm_modal()

func _open_training_select(map_only: bool) -> void:
	if training_select or GameManager.game_mode != "training":
		return
	var picker = preload("res://src/ui/TrainingSelect.tscn").instantiate()
	training_select = picker
	picker.map_only = map_only
	picker.cancelled.connect(_close_training_select.bind(map_only))
	picker.confirmed.connect(_apply_training_selection)
	AudioManager.play_sfx("confirm")
	panel.hide()
	add_child(picker)

func _close_training_select(map_only: bool) -> void:
	training_select.hide()
	training_select.queue_free()
	training_select = null
	panel.show()
	var previous := training_map_button if map_only else char_select_button
	previous.grab_focus()

func _apply_training_selection(character_id: String, stage_id: String) -> void:
	# Keep the current device, dummy and practice rules intact.
	GameManager.p1_character = character_id
	GameManager.selected_stage = stage_id
	_unpause_and_hide()
	GameManager.launch_match()

func _open_confirm_modal() -> void:
	menu_panel.visible = false
	confirm_modal.visible = true

	var is_campaign = (GameManager.game_mode == "campaign")
	confirm_title.text = tr("PAUSE_CHANGE_CHAR_TITLE")
	if is_campaign:
		confirm_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
		confirm_msg.text = tr("PAUSE_CHANGE_CHAR_CAMPAIGN_MSG")
	else:
		confirm_title.add_theme_color_override("font_color", Color(0.3, 0.85, 1.0))
		confirm_msg.text = tr("PAUSE_CHANGE_CHAR_VS_MSG")

	if confirm_yes_btn: confirm_yes_btn.text = tr("UI_YES")
	if confirm_no_btn: confirm_no_btn.text = tr("UI_NO")

	# Default focus on Cancel button for safety
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	confirm_no_btn.grab_focus()

func _close_confirm_modal() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
		am.suppress_select_for(80)
	confirm_modal.visible = false
	menu_panel.visible = true
	char_select_button.grab_focus()

func _on_confirm_no_button_pressed() -> void:
	_close_confirm_modal()

func _on_confirm_yes_button_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	_unpause_and_hide()

	if GameManager.game_mode == "campaign":
		GameManager.go_to_campaign_character_select()
	else:
		GameManager.go_to_character_select()

func _on_quit_button_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	if GameManager.game_mode == "campaign":
		var sm := get_node_or_null("/root/SaveManager")
		if sm and GameManager.campaign_stage_index >= 1:
			sm.save_campaign_progress(
				GameManager.p1_character,
				GameManager.campaign_difficulty,
				GameManager.campaign_stage_index,
				GameManager.campaign_claimants,
				GameManager.campaign_stages,
				GameManager.campaign_player_device_type,
				GameManager.campaign_player_device_id
			)
	_unpause_and_hide()
	GameManager.go_to_main_menu()

func _on_options_button_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
		am.suppress_select_for(80)
	_open_options_modal()

func _open_options_modal() -> void:
	menu_panel.visible = false
	if not settings_overlay:
		settings_overlay = preload("res://src/ui/SettingsOverlay.tscn").instantiate()
		panel.add_child(settings_overlay)
		settings_overlay.closed.connect(_close_options_modal)
	settings_overlay.open_overlay()

func _close_options_modal() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	options_modal.visible = false
	menu_panel.visible = true
	options_button.grab_focus()

func _on_options_close_button_pressed() -> void:
	_close_options_modal()
