class_name MainMenu
extends Control

@onready var menu_container: Control = $MenuContainer
@onready var vs_mode_container: Control = $VSModeContainer

@onready var btn_campaign: Button = $MenuContainer/BtnCampaign
@onready var btn_vs: Button = $MenuContainer/BtnVS
@onready var btn_tutorial: Button = $MenuContainer/BtnTutorial
@onready var btn_settings: Button = $MenuContainer/BtnSettings

@onready var btn_vs_pvp: Button = get_node_or_null("VSModeContainer/BtnVSPVP")
@onready var btn_vs_com: Button = get_node_or_null("VSModeContainer/BtnVSVsCom")
@onready var btn_vs_training: Button = $VSModeContainer/BtnVSTraining
@onready var btn_vs_back: Button = $VSModeContainer/BtnVSBack

@onready var btn_exit: Button = $BtnExit
@onready var exit_icon: Control = $BtnExit/ExitIcon

@onready var tutorial_modal: Panel = $TutorialModal
@onready var btn_close_tutorial: Button = $TutorialModal/BtnCloseTutorial

@onready var exit_confirm_modal: Panel = $ExitConfirmModal
@onready var btn_exit_confirm: Button = $ExitConfirmModal/ButtonBox/BtnExitConfirm
@onready var btn_exit_cancel: Button = $ExitConfirmModal/ButtonBox/BtnExitCancel

@onready var settings_modal: Panel = $SettingsModal
@onready var btn_close_settings: Button = $SettingsModal/BtnCloseSettings
@onready var fullscreen_check: CheckBox = $SettingsModal/VBox/FullscreenCheck
@onready var audio_settings_group: VBoxContainer = $SettingsModal/VBox/AudioSettingsGroup

@onready var difficulty_modal: Panel = $DifficultyModal
@onready var btn_easy: Button = $DifficultyModal/VBox/BtnEasy
@onready var btn_medium: Button = $DifficultyModal/VBox/BtnMedium
@onready var btn_hard: Button = $DifficultyModal/VBox/BtnHard
@onready var btn_close_difficulty: Button = $DifficultyModal/BtnCloseDifficulty

# Campaign Choice Modal
@onready var campaign_choice_modal: Panel = $CampaignChoiceModal
@onready var btn_choice_continue: Button = $CampaignChoiceModal/VBox/BtnChoiceContinue
@onready var btn_choice_new_game: Button = $CampaignChoiceModal/VBox/BtnChoiceNewGame
@onready var btn_close_choice: Button = $CampaignChoiceModal/BtnCloseChoice

# New Game Confirmation Modal
@onready var new_game_confirm_modal: Panel = $NewGameConfirmModal
@onready var btn_new_game_confirm: Button = $NewGameConfirmModal/ButtonBox/BtnNewGameConfirm
@onready var btn_new_game_cancel: Button = $NewGameConfirmModal/ButtonBox/BtnNewGameCancel

# Campaign Continue Details Modal
@onready var campaign_continue_modal: Panel = $CampaignContinueModal
@onready var hero_portrait_rect: TextureRect = $CampaignContinueModal/MainHBox/PortraitFrame/Margin/HeroPortrait
@onready var hero_name_label: Label = $CampaignContinueModal/MainHBox/InfoVBox/HeroName
@onready var hero_archetype_label: Label = $CampaignContinueModal/MainHBox/InfoVBox/HeroArchetype
@onready var stage_progress_label: Label = $CampaignContinueModal/MainHBox/InfoVBox/StageProgress
@onready var opponent_label: Label = $CampaignContinueModal/MainHBox/InfoVBox/OpponentLabel
@onready var arena_label: Label = $CampaignContinueModal/MainHBox/InfoVBox/ArenaLabel
@onready var difficulty_label: Label = $CampaignContinueModal/MainHBox/InfoVBox/DifficultyLabel
@onready var saved_time_label: Label = $CampaignContinueModal/MainHBox/InfoVBox/SavedTimeLabel
@onready var btn_continue_confirm: Button = $CampaignContinueModal/ActionHBox/BtnContinueConfirm
@onready var btn_continue_back: Button = $CampaignContinueModal/ActionHBox/BtnContinueBack


const NORMAL_SCALE := Vector2.ONE
const HOVER_SCALE := Vector2(1.05, 1.05)
const MENU_HOVER_SCALE := Vector2(1.045, 1.045)
const EXIT_IDLE_MODULATE := Color(1.0, 1.0, 1.0, 0.65)
const EXIT_ACTIVE_MODULATE := Color(1.0, 1.0, 1.0, 1.0)
const ANIMATION_DURATION := 0.3

var _in_vs_submenu: bool = false

# First-time onboarding prompt modal nodes
var _first_time_backdrop: ColorRect = null
var _first_time_title_lbl: Label = null
var _first_time_msg_lbl: Label = null
var _btn_first_time_yes: Button = null
var _btn_first_time_no: Button = null


func _ready() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_bgm("main_menu", 0.5)

	# Smooth fade-in on menu entry
	var fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.z_index = 50
	add_child(fade)
	var tw = create_tween()
	tw.tween_property(fade, "modulate:a", 0.0, 0.4)
	tw.tween_callback(fade.queue_free)

	if vs_mode_container:
		vs_mode_container.visible = false

	if btn_campaign:
		btn_campaign.pressed.connect(_on_campaign_pressed)
		setup_menu_button_effect(btn_campaign)
	if btn_vs:
		btn_vs.pressed.connect(_on_vs_pressed)
		setup_menu_button_effect(btn_vs)
	if btn_tutorial:
		btn_tutorial.pressed.connect(_on_tutorial_pressed)
		setup_menu_button_effect(btn_tutorial)
	if btn_settings:
		btn_settings.pressed.connect(_on_settings_pressed)
		setup_menu_button_effect(btn_settings)

	if btn_vs_pvp:
		btn_vs_pvp.pressed.connect(_on_vs_pvp_pressed)
		setup_menu_button_effect(btn_vs_pvp)
	if btn_vs_com:
		btn_vs_com.pressed.connect(_on_vs_com_pressed)
		setup_menu_button_effect(btn_vs_com)
	if btn_vs_training:
		btn_vs_training.pressed.connect(_on_training_pressed)
		setup_menu_button_effect(btn_vs_training)
	if btn_vs_back:
		btn_vs_back.pressed.connect(_on_vs_back_pressed)
		setup_menu_button_effect(btn_vs_back)

	if btn_exit:
		btn_exit.pressed.connect(_on_exit_pressed)
		if btn_campaign:
			btn_exit.focus_neighbor_left = btn_campaign.get_path()
			btn_exit.focus_neighbor_top = btn_settings.get_path()
			btn_exit.focus_neighbor_bottom = btn_campaign.get_path()
		setup_exit_icon_effect()
	if exit_icon:
		exit_icon.draw.connect(_draw_exit_icon)
		exit_icon.queue_redraw()

	if tutorial_modal:
		tutorial_modal.visible = false
		if btn_close_tutorial:
			btn_close_tutorial.pressed.connect(_on_close_tutorial)

	if exit_confirm_modal:
		exit_confirm_modal.visible = false
		if btn_exit_confirm:
			btn_exit_confirm.pressed.connect(_on_exit_confirmed)
		if btn_exit_cancel:
			btn_exit_cancel.pressed.connect(_on_exit_cancelled)
		if btn_exit_confirm and btn_exit_cancel:
			btn_exit_confirm.focus_neighbor_right = btn_exit_cancel.get_path()
			btn_exit_cancel.focus_neighbor_left = btn_exit_confirm.get_path()

	if btn_close_settings:
		btn_close_settings.pressed.connect(_on_close_settings)

	if fullscreen_check:
		fullscreen_check.toggled.connect(_on_fullscreen_toggled)
		fullscreen_check.button_pressed = (
			DisplayServer.window_get_mode()
			== DisplayServer.WINDOW_MODE_FULLSCREEN
		)

	settings_modal.visible = false
	if difficulty_modal:
		difficulty_modal.visible = false
		btn_easy.pressed.connect(func(): _on_select_difficulty("easy"))
		btn_medium.pressed.connect(func(): _on_select_difficulty("medium"))
		btn_hard.pressed.connect(func(): _on_select_difficulty("hard"))
		btn_close_difficulty.pressed.connect(_on_close_difficulty)

		btn_easy.focus_neighbor_bottom = btn_medium.get_path()
		btn_medium.focus_neighbor_top = btn_easy.get_path()
		btn_medium.focus_neighbor_bottom = btn_hard.get_path()
		btn_hard.focus_neighbor_top = btn_medium.get_path()
		btn_hard.focus_neighbor_bottom = btn_close_difficulty.get_path()
		btn_close_difficulty.focus_neighbor_top = btn_hard.get_path()

	if campaign_choice_modal:
		campaign_choice_modal.visible = false
		if btn_choice_continue:
			btn_choice_continue.pressed.connect(_on_choice_continue_pressed)
			setup_button_effect(btn_choice_continue)
		if btn_choice_new_game:
			btn_choice_new_game.pressed.connect(_on_choice_new_game_pressed)
			setup_button_effect(btn_choice_new_game)
		if btn_close_choice:
			btn_close_choice.pressed.connect(_on_close_campaign_choice)
			setup_button_effect(btn_close_choice)

		if btn_choice_continue and btn_choice_new_game and btn_close_choice:
			btn_choice_continue.focus_neighbor_bottom = btn_choice_new_game.get_path()
			btn_choice_new_game.focus_neighbor_top = btn_choice_continue.get_path()
			btn_choice_new_game.focus_neighbor_bottom = btn_close_choice.get_path()
			btn_close_choice.focus_neighbor_top = btn_choice_new_game.get_path()

	if new_game_confirm_modal:
		new_game_confirm_modal.visible = false
		if btn_new_game_confirm:
			btn_new_game_confirm.pressed.connect(_on_new_game_confirmed)
			setup_button_effect(btn_new_game_confirm)
		if btn_new_game_cancel:
			btn_new_game_cancel.pressed.connect(_on_new_game_cancelled)
			setup_button_effect(btn_new_game_cancel)

		if btn_new_game_confirm and btn_new_game_cancel:
			btn_new_game_cancel.focus_neighbor_left = btn_new_game_confirm.get_path()
			btn_new_game_confirm.focus_neighbor_right = btn_new_game_cancel.get_path()

	if campaign_continue_modal:
		campaign_continue_modal.visible = false
		if btn_continue_confirm:
			btn_continue_confirm.pressed.connect(_on_continue_confirm_pressed)
			setup_button_effect(btn_continue_confirm)
		if btn_continue_back:
			btn_continue_back.pressed.connect(_on_continue_back_pressed)
			setup_button_effect(btn_continue_back)

		if btn_continue_confirm and btn_continue_back:
			btn_continue_confirm.focus_neighbor_right = btn_continue_back.get_path()
			btn_continue_back.focus_neighbor_left = btn_continue_confirm.get_path()

	if btn_campaign:
		btn_campaign.grab_focus()
	else:
		btn_vs.grab_focus()

	if am:
		am.suppress_select_for(120)
		for btn in [btn_campaign, btn_vs, btn_tutorial, btn_settings, btn_vs_pvp, btn_vs_com, btn_vs_training, btn_exit]:
			am.wire_button_sfx(btn, "confirm")
		for btn in [btn_easy, btn_medium, btn_hard, fullscreen_check]:
			am.wire_button_sfx(btn, "confirm")
		for btn in [btn_vs_back, btn_close_tutorial, btn_close_difficulty, btn_close_settings]:
			am.wire_button_sfx(btn, "back")
		if btn_exit_confirm: am.wire_button_sfx(btn_exit_confirm, "confirm")
		if btn_exit_cancel: am.wire_button_sfx(btn_exit_cancel, "back")
		if btn_choice_continue: am.wire_button_sfx(btn_choice_continue, "confirm")
		if btn_choice_new_game: am.wire_button_sfx(btn_choice_new_game, "confirm")
		if btn_close_choice: am.wire_button_sfx(btn_close_choice, "back")
		if btn_new_game_confirm: am.wire_button_sfx(btn_new_game_confirm, "confirm")
		if btn_new_game_cancel: am.wire_button_sfx(btn_new_game_cancel, "back")
		if btn_continue_confirm: am.wire_button_sfx(btn_continue_confirm, "confirm")
		if btn_continue_back: am.wire_button_sfx(btn_continue_back, "back")

	if audio_settings_group and fullscreen_check and btn_close_settings:
		var first_slider: Control = audio_settings_group.get_first_focusable()
		var last_slider: Control = audio_settings_group.get_last_focusable()
		if first_slider and last_slider:
			fullscreen_check.focus_neighbor_bottom = first_slider.get_path()
			first_slider.focus_neighbor_top = fullscreen_check.get_path()
			last_slider.focus_neighbor_bottom = btn_close_settings.get_path()
			btn_close_settings.focus_neighbor_top = last_slider.get_path()

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed"):
		lm.locale_changed.connect(func(_l: String): _update_localized_texts())
	_build_first_time_modal()
	_update_localized_texts()
	if lm and lm.has_method("has_completed_onboarding_prompt") and not bool(lm.call("has_completed_onboarding_prompt")):
		_open_first_time_modal()

func _update_localized_texts() -> void:
	if settings_modal:
		var title := settings_modal.get_node_or_null("Title") as Label
		if title: title.text = tr("OPT_HEADER")
		var audio_hdr := settings_modal.get_node_or_null("VBox/AudioHeader") as Label
		if audio_hdr: audio_hdr.text = tr("OPT_SECTION_AUDIO") + " & " + tr("OPT_SECTION_LANGUAGE")
		if btn_close_settings: btn_close_settings.text = tr("UI_CLOSE")
	if fullscreen_check:
		fullscreen_check.text = " " + tr("OPT_FULLSCREEN")
	if difficulty_modal:
		var diff_title := difficulty_modal.get_node_or_null("Title") as Label
		if diff_title: diff_title.text = tr("DIFFICULTY_TITLE")
		var diff_sub := difficulty_modal.get_node_or_null("SubTitle") as Label
		if diff_sub: diff_sub.text = tr("DIFFICULTY_SUBTITLE")

		# Clear button text so Godot doesn't render overlapping default button text
		if btn_easy:
			btn_easy.text = ""
			var hdr := btn_easy.get_node_or_null("Margin/TextVBox/Header") as Label
			if hdr: hdr.text = tr("DIFFICULTY_EASY_HEADER")
			var dsc := btn_easy.get_node_or_null("Margin/TextVBox/Desc") as Label
			if dsc: dsc.text = tr("DIFFICULTY_EASY_DESC")
		if btn_medium:
			btn_medium.text = ""
			var hdr := btn_medium.get_node_or_null("Margin/TextVBox/Header") as Label
			if hdr: hdr.text = tr("DIFFICULTY_MEDIUM_HEADER")
			var dsc := btn_medium.get_node_or_null("Margin/TextVBox/Desc") as Label
			if dsc: dsc.text = tr("DIFFICULTY_MEDIUM_DESC")
		if btn_hard:
			btn_hard.text = ""
			var hdr := btn_hard.get_node_or_null("Margin/TextVBox/Header") as Label
			if hdr: hdr.text = tr("DIFFICULTY_HARD_HEADER")
			var dsc := btn_hard.get_node_or_null("Margin/TextVBox/Desc") as Label
			if dsc: dsc.text = tr("DIFFICULTY_HARD_DESC")

		if btn_close_difficulty:
			btn_close_difficulty.text = tr("UI_BACK")
	if btn_exit:
		btn_exit.tooltip_text = tr("UI_QUIT")
	if tutorial_modal and btn_close_tutorial:
		btn_close_tutorial.text = tr("UI_CLOSE")
	if exit_confirm_modal:
		var exit_title := exit_confirm_modal.get_node_or_null("Title") as Label
		if exit_title: exit_title.text = tr("MODAL_CONFIRM_TITLE")
		var exit_msg := exit_confirm_modal.get_node_or_null("Message") as Label
		if exit_msg: exit_msg.text = tr("UI_QUIT_GAME_CONFIRM")
		if btn_exit_confirm: btn_exit_confirm.text = tr("UI_YES")
		if btn_exit_cancel: btn_exit_cancel.text = tr("UI_NO")
	_refresh_first_time_modal_texts()


# ====================================
# SETUP EFEK TOMBOL
# ====================================

func setup_menu_button_effect(button: Button) -> void:
	button.resized.connect(func(): button.pivot_offset = Vector2(0.0, button.size.y * 0.5))
	button.pivot_offset = Vector2(0.0, button.size.y * 0.5)

	button.focus_entered.connect(
		func():
			_on_button_focus_entered(button, MENU_HOVER_SCALE)
	)

	button.focus_exited.connect(
		func():
			_on_button_focus_exited(button, MENU_HOVER_SCALE)
	)

	button.mouse_entered.connect(
		func():
			if not button.has_focus():
				animate_button(button, true, MENU_HOVER_SCALE)
	)

	button.mouse_exited.connect(
		func():
			if not button.has_focus():
				animate_button(button, false, MENU_HOVER_SCALE)
	)

	button.button_down.connect(
		func():
			stop_button_tween(button)
			button.scale = Vector2(0.98, 0.98)
	)

	button.button_up.connect(
		func():
			if button.has_focus():
				_on_button_focus_entered(button, MENU_HOVER_SCALE)
			elif button.get_global_rect().has_point(get_global_mouse_position()):
				animate_button(button, true, MENU_HOVER_SCALE)
			else:
				animate_button(button, false, MENU_HOVER_SCALE)
	)


func setup_exit_icon_effect() -> void:
	if not btn_exit:
		return
	btn_exit.resized.connect(func(): btn_exit.pivot_offset = btn_exit.size * 0.5)
	btn_exit.pivot_offset = btn_exit.size * 0.5
	btn_exit.modulate = EXIT_IDLE_MODULATE

	var set_exit_active := func(active: bool) -> void:
		stop_button_tween(btn_exit)
		var tw := create_tween().set_parallel(true)
		btn_exit.set_meta("current_tween", tw)
		tw.tween_property(btn_exit, "modulate", EXIT_ACTIVE_MODULATE if active else EXIT_IDLE_MODULATE, 0.15)
		tw.tween_property(btn_exit, "scale", Vector2(1.08, 1.08) if active else NORMAL_SCALE, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	btn_exit.focus_entered.connect(func(): set_exit_active.call(true))
	btn_exit.focus_exited.connect(func():
		if not btn_exit.get_global_rect().has_point(get_global_mouse_position()):
			set_exit_active.call(false)
	)
	btn_exit.mouse_entered.connect(func(): set_exit_active.call(true))
	btn_exit.mouse_exited.connect(func():
		if not btn_exit.has_focus():
			set_exit_active.call(false)
	)


func _draw_exit_icon() -> void:
	if not exit_icon:
		return
	var s := exit_icon.size
	var cx := s.x * 0.5
	var cy := s.y * 0.5
	var col := Color(0.9, 0.72, 0.72, 0.92)
	var accent := Color(0.95, 0.3, 0.28, 0.95)
	var w := 2.0
	# Gothic doorway frame (left C-shape)
	var left := cx - 7.0
	var right_door := cx + 1.0
	var top := cy - 7.5
	var bottom := cy + 7.5
	exit_icon.draw_polyline(PackedVector2Array([
		Vector2(right_door, top),
		Vector2(left, top),
		Vector2(left, bottom),
		Vector2(right_door, bottom)
	]), col, w, true)
	# Exit arrow pointing right
	exit_icon.draw_line(Vector2(cx - 2.0, cy), Vector2(cx + 8.0, cy), accent, w, true)
	exit_icon.draw_polyline(PackedVector2Array([
		Vector2(cx + 4.0, cy - 4.0),
		Vector2(cx + 8.0, cy),
		Vector2(cx + 4.0, cy + 4.0)
	]), accent, w, true)


func setup_button_effect(button: Button) -> void:
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.resized.connect(func(): button.pivot_offset = button.size / 2.0)
	button.pivot_offset = button.size / 2.0

	var empty_style := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty_style)
	button.add_theme_stylebox_override("hover", empty_style)
	button.add_theme_stylebox_override("pressed", empty_style)
	button.add_theme_stylebox_override("focus", empty_style)

	button.focus_entered.connect(
		func():
			_on_button_focus_entered(button)
	)

	button.focus_exited.connect(
		func():
			_on_button_focus_exited(button)
	)

	button.mouse_entered.connect(
		func():
			if not button.has_focus():
				animate_button(button, true)
	)

	button.mouse_exited.connect(
		func():
			if not button.has_focus():
				animate_button(button, false)
	)


# ====================================
# ANIMASI FOKUS KEYBOARD
# ====================================

func _on_button_focus_entered(button: Button, target_scale: Vector2 = HOVER_SCALE) -> void:
	stop_button_tween(button)

	button.z_index = 1

	var tween := create_tween()
	button.set_meta("current_tween", tween)

	tween.set_loops()

	tween.tween_property(
		button,
		"scale",
		target_scale,
		ANIMATION_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		button,
		"scale",
		NORMAL_SCALE,
		ANIMATION_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_button_focus_exited(button: Button, target_scale: Vector2 = HOVER_SCALE) -> void:
	stop_button_tween(button)

	button.scale = NORMAL_SCALE
	button.z_index = 0

	if button.get_global_rect().has_point(
		get_global_mouse_position()
	):
		animate_button(button, true, target_scale)


# ====================================
# ANIMASI HOVER MOUSE
# ====================================

func animate_button(button: Button, is_active: bool, active_scale: Vector2 = HOVER_SCALE) -> void:
	stop_button_tween(button)

	var target_scale := active_scale if is_active else NORMAL_SCALE

	var tween := create_tween()
	button.set_meta("current_tween", tween)

	tween.tween_property(
		button,
		"scale",
		target_scale,
		0.15
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	button.z_index = 1 if is_active else 0


# ====================================
# HENTIKAN ANIMASI
# ====================================

func stop_button_tween(button: Button) -> void:
	if button.has_meta("current_tween"):
		var old_tween = button.get_meta("current_tween")

		if old_tween and old_tween.is_running():
			old_tween.kill()


# ====================================
# TOMBOL MENU
# ====================================

func _on_campaign_pressed() -> void:
	var sm = get_node_or_null("/root/SaveManager")
	var has_save: bool = (sm != null and sm.has_active_campaign())
	
	if has_save and campaign_choice_modal:
		_open_campaign_choice_modal()
	elif difficulty_modal:
		_open_difficulty_modal()
	else:
		GameManager.setup_campaign("medium")

func _set_menu_root_visible(is_visible: bool) -> void:
	if is_visible:
		menu_container.visible = not _in_vs_submenu
		if vs_mode_container:
			vs_mode_container.visible = _in_vs_submenu
		if btn_exit:
			btn_exit.show()
	else:
		menu_container.hide()
		if vs_mode_container:
			vs_mode_container.hide()
		if btn_exit:
			btn_exit.hide()

func _open_campaign_choice_modal() -> void:
	_set_menu_root_visible(false)
	if difficulty_modal: difficulty_modal.hide()
	if new_game_confirm_modal: new_game_confirm_modal.hide()
	if campaign_continue_modal: campaign_continue_modal.hide()
	if settings_modal: settings_modal.hide()
	if tutorial_modal: tutorial_modal.hide()
	if exit_confirm_modal: exit_confirm_modal.hide()
	
	campaign_choice_modal.show()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_choice_continue:
		btn_choice_continue.grab_focus()

func _on_close_campaign_choice() -> void:
	if campaign_choice_modal:
		campaign_choice_modal.hide()
	_set_menu_root_visible(true)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_campaign:
		btn_campaign.grab_focus()

func _on_choice_continue_pressed() -> void:
	_open_campaign_continue_modal()

func _on_choice_new_game_pressed() -> void:
	if new_game_confirm_modal:
		if campaign_choice_modal: campaign_choice_modal.hide()
		new_game_confirm_modal.show()
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.suppress_select_for(80)
		if btn_new_game_cancel:
			btn_new_game_cancel.grab_focus()
	else:
		_open_difficulty_modal()

func _on_new_game_confirmed() -> void:
	if new_game_confirm_modal:
		new_game_confirm_modal.hide()
	_open_difficulty_modal()

func _on_new_game_cancelled() -> void:
	if new_game_confirm_modal:
		new_game_confirm_modal.hide()
	_open_campaign_choice_modal()

func _open_campaign_continue_modal() -> void:
	var sm = get_node_or_null("/root/SaveManager")
	if not sm or not sm.has_active_campaign():
		_open_difficulty_modal()
		return
		
	var save: Dictionary = sm.get_active_campaign()
	var hero_id: String = save.get("hero_id", "aron")
	var stage_idx: int = int(save.get("stage_index", 1))
	var diff: String = str(save.get("difficulty", "medium")).to_upper()
	var saved_time: String = str(save.get("saved_at", ""))
	
	var meta: Dictionary = sm.get_hero_meta(hero_id)
	if hero_portrait_rect:
		var port_path = meta.get("portrait", "res://assets/ui/portraits/portrait_aron.png")
		if ResourceLoader.exists(port_path):
			hero_portrait_rect.texture = load(port_path)
			
	if hero_name_label:
		hero_name_label.text = meta.get("name", hero_id.to_upper())
		hero_name_label.add_theme_color_override("font_color", meta.get("color", Color(1, 0.85, 0.25)))
		
	if hero_archetype_label:
		hero_archetype_label.text = "✦ %s ✦" % meta.get("title", "Challenger").to_upper()
		
	if stage_progress_label:
		if stage_idx <= 5:
			stage_progress_label.text = "TRIAL PROGRESS: STAGE %d / 6" % stage_idx
		else:
			stage_progress_label.text = "FINAL TRIAL: THE FIRST FALLEN (STAGE 6/6)"
			
	# Opponent & stage
	var claimants = save.get("campaign_claimants", [])
	var stages = save.get("campaign_stages", [])
	var opp_name = "THE FIRST FALLEN"
	var stage_key = "ruined_school"
	
	if stage_idx <= 5 and (stage_idx - 1) < claimants.size():
		var opp_id = claimants[stage_idx - 1]
		var opp_meta = sm.get_hero_meta(opp_id)
		opp_name = opp_meta.get("name", str(opp_id).to_upper())
	if stage_idx <= 5 and (stage_idx - 1) < stages.size():
		stage_key = stages[stage_idx - 1]
		
	if opponent_label:
		opponent_label.text = "Target Lawan: VS %s" % opp_name
	if arena_label:
		arena_label.text = "Arena Panggung: %s" % sm.get_stage_display_name(stage_key)
	if difficulty_label:
		var diff_str = "WARRIOR (MEDIUM)"
		if diff == "EASY": diff_str = "APPRENTICE (EASY)"
		elif diff == "HARD": diff_str = "SOVEREIGN (HARD)"
		difficulty_label.text = "Tingkat Kesulitan: %s" % diff_str
	if saved_time_label:
		saved_time_label.text = "Terakhir Disimpan: %s" % (saved_time if saved_time != "" else "Baru saja")
		
	if campaign_choice_modal:
		campaign_choice_modal.hide()
	campaign_continue_modal.show()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_continue_confirm:
		btn_continue_confirm.grab_focus()

func _on_continue_confirm_pressed() -> void:
	if campaign_continue_modal:
		campaign_continue_modal.hide()
	GameManager.resume_saved_campaign()

func _on_continue_back_pressed() -> void:
	if campaign_continue_modal:
		campaign_continue_modal.hide()
	_open_campaign_choice_modal()

func _open_difficulty_modal() -> void:
	_set_menu_root_visible(false)
	if campaign_choice_modal: campaign_choice_modal.hide()
	if new_game_confirm_modal: new_game_confirm_modal.hide()
	if campaign_continue_modal: campaign_continue_modal.hide()
	if difficulty_modal:
		difficulty_modal.show()
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.suppress_select_for(80)
		if btn_medium:
			btn_medium.grab_focus()

func _on_select_difficulty(diff: String) -> void:
	var sm = get_node_or_null("/root/SaveManager")
	if sm and sm.has_active_campaign():
		sm.clear_campaign_save()
	GameManager.setup_campaign(diff)

func _on_close_difficulty() -> void:
	if difficulty_modal:
		difficulty_modal.hide()
	_set_menu_root_visible(true)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_campaign:
		btn_campaign.grab_focus()

func _input(event: InputEvent) -> void:
	GameManager.practice_controls.observe(event)

func _unhandled_input(event: InputEvent) -> void:
	if settings_overlay and settings_overlay.visible:
		return
	# Let native focus navigation handle every move unless focus was lost.
	if get_viewport().gui_get_focus_owner() == null and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		var up := event.is_action_pressed("ui_up")
		if up or event.is_action_pressed("ui_down"):
			if menu_container.is_visible_in_tree():
				(btn_settings if up else btn_campaign).grab_focus()
			elif vs_mode_container.is_visible_in_tree():
				(btn_vs_back if up else btn_vs_pvp).grab_focus()
			else:
				return
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		var am := get_node_or_null("/root/AudioManager")
		if _first_time_backdrop and _first_time_backdrop.visible:
			if am: am.play_sfx("back")
			_on_first_time_no_pressed()
			get_viewport().set_input_as_handled()
		elif exit_confirm_modal and exit_confirm_modal.visible:
			if am: am.play_sfx("back")
			_on_exit_cancelled()
			get_viewport().set_input_as_handled()
		elif tutorial_modal and tutorial_modal.visible:
			if am: am.play_sfx("back")
			_on_close_tutorial()
			get_viewport().set_input_as_handled()
		elif campaign_continue_modal and campaign_continue_modal.visible:
			if am: am.play_sfx("back")
			_on_continue_back_pressed()
			get_viewport().set_input_as_handled()
		elif new_game_confirm_modal and new_game_confirm_modal.visible:
			if am: am.play_sfx("back")
			_on_new_game_cancelled()
			get_viewport().set_input_as_handled()
		elif campaign_choice_modal and campaign_choice_modal.visible:
			if am: am.play_sfx("back")
			_on_close_campaign_choice()
			get_viewport().set_input_as_handled()
		elif difficulty_modal and difficulty_modal.visible:
			if am: am.play_sfx("back")
			_on_close_difficulty()
			get_viewport().set_input_as_handled()
		elif settings_modal and settings_modal.visible:
			if am: am.play_sfx("back")
			_on_close_settings()
			get_viewport().set_input_as_handled()
		elif _in_vs_submenu and vs_mode_container and vs_mode_container.visible:
			if am: am.play_sfx("back")
			_on_vs_back_pressed()
			get_viewport().set_input_as_handled()


func _on_vs_pressed() -> void:
	_in_vs_submenu = true
	menu_container.hide()
	if vs_mode_container:
		vs_mode_container.show()
	var first_vs_btn: Button = btn_vs_pvp if btn_vs_pvp else btn_vs_training
	if btn_exit and first_vs_btn:
		btn_exit.focus_neighbor_left = first_vs_btn.get_path()
		btn_exit.focus_neighbor_top = btn_vs_back.get_path()
		btn_exit.focus_neighbor_bottom = first_vs_btn.get_path()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if first_vs_btn:
		first_vs_btn.grab_focus()


func _on_vs_pvp_pressed() -> void:
	GameManager.setup_versus_pvp()


func _on_vs_com_pressed() -> void:
	GameManager.setup_versus_com()


func _on_versus_pressed() -> void:
	_on_vs_pvp_pressed()


func _on_vs_back_pressed() -> void:
	_in_vs_submenu = false
	if vs_mode_container:
		vs_mode_container.hide()
	menu_container.show()
	if btn_exit and btn_campaign:
		btn_exit.focus_neighbor_left = btn_campaign.get_path()
		btn_exit.focus_neighbor_top = btn_settings.get_path()
		btn_exit.focus_neighbor_bottom = btn_campaign.get_path()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_vs:
		btn_vs.grab_focus()


func _on_training_pressed() -> void:
	GameManager.setup_training()


func _on_tutorial_pressed() -> void:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("set_onboarding_prompt_completed"):
		lm.call("set_onboarding_prompt_completed", true)
	GameManager.start_tutorial()


func _on_close_tutorial() -> void:
	if tutorial_modal:
		tutorial_modal.hide()
	_set_menu_root_visible(true)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_tutorial:
		btn_tutorial.grab_focus()


var settings_overlay: Control

func _on_settings_pressed() -> void:
	_set_menu_root_visible(false)
	if not settings_overlay:
		settings_overlay = preload("res://src/ui/SettingsOverlay.tscn").instantiate()
		add_child(settings_overlay)
		settings_overlay.closed.connect(_on_close_settings)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	settings_overlay.open_overlay()


func _on_close_settings() -> void:
	settings_modal.hide()
	_set_menu_root_visible(true)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_settings:
		btn_settings.grab_focus()


func _on_fullscreen_toggled(button_pressed: bool) -> void:
	if button_pressed:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)
	else:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED
		)


func _on_exit_pressed() -> void:
	_set_menu_root_visible(false)
	if exit_confirm_modal:
		exit_confirm_modal.show()
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.suppress_select_for(80)
		if btn_exit_cancel:
			btn_exit_cancel.grab_focus()
	else:
		get_tree().quit()


func _on_exit_confirmed() -> void:
	get_tree().quit()


func _on_exit_cancelled() -> void:
	if exit_confirm_modal:
		exit_confirm_modal.hide()
	_set_menu_root_visible(true)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_exit:
		btn_exit.grab_focus()


# ====================================
# FIRST-TIME PLAYER ONBOARDING MODAL
# ====================================

func _build_first_time_modal() -> void:
	_first_time_backdrop = ColorRect.new()
	_first_time_backdrop.name = "FirstTimeModalBackdrop"
	_first_time_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_first_time_backdrop.color = Color(0.02, 0.03, 0.06, 0.80)
	_first_time_backdrop.visible = false
	_first_time_backdrop.z_index = 40
	add_child(_first_time_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_first_time_backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 270.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.11, 0.97)
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.95, 0.78, 0.28, 0.95)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	style.shadow_size = 12
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	_first_time_title_lbl = Label.new()
	_first_time_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ResourceLoader.exists("res://assets/fonts/MetalMania-Regular.ttf"):
		_first_time_title_lbl.add_theme_font_override("font", load("res://assets/fonts/MetalMania-Regular.ttf") as FontFile)
	_first_time_title_lbl.add_theme_font_size_override("font_size", 32)
	_first_time_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.28))
	vbox.add_child(_first_time_title_lbl)

	_first_time_msg_lbl = Label.new()
	_first_time_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_first_time_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_first_time_msg_lbl.add_theme_font_size_override("font_size", 17)
	_first_time_msg_lbl.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98))
	vbox.add_child(_first_time_msg_lbl)

	var btn_box := HBoxContainer.new()
	btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_box.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_box)

	_btn_first_time_yes = _create_onboarding_button(Color(0.14, 0.44, 0.66), Color(0.22, 0.85, 1.0))
	_btn_first_time_yes.pressed.connect(_on_first_time_yes_pressed)
	btn_box.add_child(_btn_first_time_yes)

	_btn_first_time_no = _create_onboarding_button(Color(0.14, 0.16, 0.24), Color(0.68, 0.60, 0.32))
	_btn_first_time_no.pressed.connect(_on_first_time_no_pressed)
	btn_box.add_child(_btn_first_time_no)

	_btn_first_time_yes.focus_neighbor_right = _btn_first_time_no.get_path()
	_btn_first_time_no.focus_neighbor_left = _btn_first_time_yes.get_path()

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.wire_button_sfx(_btn_first_time_yes, "confirm")
		am.wire_button_sfx(_btn_first_time_no, "back")


func _create_onboarding_button(bg_col: Color, border_col: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(215.0, 46.0)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 15)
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


func _refresh_first_time_modal_texts() -> void:
	if not _first_time_backdrop:
		return
	var lm := get_node_or_null("/root/LocalizationManager")
	var is_id: bool = lm and lm.has_method("get_locale") and String(lm.call("get_locale")) == "id"
	if _first_time_title_lbl:
		_first_time_title_lbl.text = "SELAMAT DATANG DI FALLEN" if is_id else "WELCOME TO FALLEN"
	if _first_time_msg_lbl:
		_first_time_msg_lbl.text = (
			"Apakah ini pertama kalinya kamu bermain FALLEN?\nAron siap memandumu mempelajari gerakan dasar di arena latihan."
			if is_id
			else "Is this your first time playing FALLEN?\nAron can guide you through the core combat moves in the training arena."
		)
	if _btn_first_time_yes:
		_btn_first_time_yes.text = "YA, MULAI TUTORIAL" if is_id else "YES, START TUTORIAL"
	if _btn_first_time_no:
		_btn_first_time_no.text = "SUDAH PERNAH, KE MENU" if is_id else "ALREADY PLAYED, TO MENU"


func _open_first_time_modal() -> void:
	if not _first_time_backdrop:
		return
	_set_menu_root_visible(false)
	_refresh_first_time_modal_texts()
	_first_time_backdrop.visible = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(100)
	if _btn_first_time_yes:
		_btn_first_time_yes.grab_focus()


func _on_first_time_yes_pressed() -> void:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("set_onboarding_prompt_completed"):
		lm.call("set_onboarding_prompt_completed", true)
	GameManager.start_tutorial()


func _on_first_time_no_pressed() -> void:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("set_onboarding_prompt_completed"):
		lm.call("set_onboarding_prompt_completed", true)
	if _first_time_backdrop:
		_first_time_backdrop.visible = false
	_set_menu_root_visible(true)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if btn_campaign:
		btn_campaign.grab_focus()
	elif btn_vs:
		btn_vs.grab_focus()
