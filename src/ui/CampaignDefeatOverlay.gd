class_name CampaignDefeatOverlay
extends CanvasLayer

## CampaignDefeatOverlay - Redesigned Dark-Fantasy Story Mode Defeat Screen
## Preserves 2-second anti-spam cooldown lock, Retry Stage / Main Menu actions,
## and Leave Confirmation modal (which saves active Campaign progress via BaseStage),
## while sharing the unified Neo-Geo MatchResultViewScript visual & controller system.

signal retry_requested
signal level_select_requested
signal main_menu_confirmed

enum OverlayState {
	HIDDEN,
	LOCKED_COOLDOWN,
	MENU_READY,
	CONFIRM_LEAVE
}

const MatchResultViewScript = preload("res://src/ui/MatchResultView.gd")

@export var cooldown_duration: float = 2.0

@onready var root_control: Control = $RootControl
@onready var action_bar_margin: MarginContainer = $RootControl/ActionBarMargin
@onready var action_panel: PanelContainer = $RootControl/ActionBarMargin/ActionCenter/ActionPanel
@onready var status_label: Label = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/StatusLabel
@onready var retry_button: Button = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/ActionButtons/RetryButton
@onready var main_menu_button: Button = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/ActionButtons/MainMenuButton
var level_select_button: Button = null
@onready var confirm_backdrop: ColorRect = $RootControl/ConfirmBackdrop
@onready var confirm_panel: PanelContainer = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel
@onready var confirm_title: Label = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ConfirmTitle
@onready var confirm_message: Label = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ConfirmMessage
@onready var confirm_yes_btn: Button = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ButtonBox/ConfirmYesBtn
@onready var confirm_no_btn: Button = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ButtonBox/ConfirmNoBtn

var _view: RefCounted
var _state: OverlayState = OverlayState.HIDDEN
var _cooldown_remaining: float = 0.0
var _last_cooldown_sec: int = -1
var _stage_index: int = 1
var _is_boss_stage: bool = false
var _action_emitted: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_level_select_button()
	_view = MatchResultViewScript.new()
	_view.build_into(root_control, action_panel)
	_style_controls()
	_wire_controls()
	_wire_focus_neighbors()
	_connect_localization()
	_apply_texts()
	close_overlay()

func _ensure_level_select_button() -> void:
	if level_select_button and is_instance_valid(level_select_button):
		return
	if not retry_button or not retry_button.get_parent():
		return
	var parent_box := retry_button.get_parent()
	level_select_button = Button.new()
	level_select_button.name = "LevelSelectButton"
	level_select_button.custom_minimum_size = retry_button.custom_minimum_size
	level_select_button.size_flags_horizontal = retry_button.size_flags_horizontal
	parent_box.add_child(level_select_button)
	parent_box.move_child(level_select_button, retry_button.get_index() + 1)

func _style_controls() -> void:
	MatchResultViewScript.style_command_button(retry_button, "defeat", true)
	if level_select_button:
		MatchResultViewScript.style_command_button(level_select_button, "defeat", false)
	MatchResultViewScript.style_command_button(main_menu_button, "defeat", false)
	MatchResultViewScript.style_command_button(confirm_yes_btn, "defeat", true)
	MatchResultViewScript.style_command_button(confirm_no_btn, "defeat", false)
	if confirm_panel:
		confirm_panel.add_theme_stylebox_override(
			"panel",
			MatchResultViewScript.make_panel_style(Color(0.055, 0.032, 0.044, 0.97), Color(0.82, 0.18, 0.24, 0.96), 2, 7, 22)
		)

func _wire_controls() -> void:
	var am := get_node_or_null("/root/AudioManager")
	var buttons: Array[Button] = [retry_button, level_select_button, main_menu_button, confirm_yes_btn, confirm_no_btn]
	for btn in buttons:
		if not btn:
			continue
		if am:
			am.wire_button_sfx(btn, "", true)

	if retry_button and not retry_button.pressed.is_connected(_on_retry_pressed):
		retry_button.pressed.connect(_on_retry_pressed)
	if level_select_button and not level_select_button.pressed.is_connected(_on_level_select_pressed):
		level_select_button.pressed.connect(_on_level_select_pressed)
	if main_menu_button and not main_menu_button.pressed.is_connected(_on_main_menu_pressed):
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if confirm_yes_btn and not confirm_yes_btn.pressed.is_connected(_on_confirm_yes_pressed):
		confirm_yes_btn.pressed.connect(_on_confirm_yes_pressed)
	if confirm_no_btn and not confirm_no_btn.pressed.is_connected(_on_confirm_no_pressed):
		confirm_no_btn.pressed.connect(_on_confirm_no_pressed)

func _wire_focus_neighbors() -> void:
	var menu_btns: Array[Button] = []
	for b in [retry_button, level_select_button, main_menu_button]:
		if b:
			menu_btns.append(b)
	for i in range(menu_btns.size()):
		menu_btns[i].focus_neighbor_left = menu_btns[i - 1].get_path()
		menu_btns[i].focus_neighbor_right = menu_btns[(i + 1) % menu_btns.size()].get_path()
	if confirm_yes_btn and confirm_no_btn:
		var yes_path := confirm_yes_btn.get_path()
		var no_path := confirm_no_btn.get_path()
		confirm_yes_btn.focus_neighbor_left = no_path
		confirm_yes_btn.focus_neighbor_right = no_path
		confirm_no_btn.focus_neighbor_left = yes_path
		confirm_no_btn.focus_neighbor_right = yes_path

func _connect_localization() -> void:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and not lm.locale_changed.is_connected(_on_locale_changed):
		lm.locale_changed.connect(_on_locale_changed)

func _on_locale_changed(_new_locale: String) -> void:
	_apply_texts()

func get_state() -> OverlayState:
	return _state

func open_defeat(stage_index: int, is_boss_stage: bool) -> void:
	open_defeat_with_context(stage_index, is_boss_stage, _build_fallback_context(stage_index, is_boss_stage))

func open_defeat_with_context(stage_index: int, is_boss_stage: bool, ctx: Dictionary) -> void:
	_stage_index = maxi(1, stage_index)
	_is_boss_stage = is_boss_stage
	_action_emitted = false
	_cooldown_remaining = maxf(0.0, cooldown_duration)
	_last_cooldown_sec = -1

	_view.reset_navigation_state()
	_view.apply_result_context(ctx)
	_style_controls()
	_apply_texts()

	if root_control:
		root_control.visible = true
	if action_bar_margin:
		action_bar_margin.visible = true
	if confirm_backdrop:
		confirm_backdrop.visible = false

	_set_action_buttons_disabled(true)
	var vp := get_viewport()
	if vp:
		vp.gui_release_focus()

	if _cooldown_remaining > 0.0:
		_state = OverlayState.LOCKED_COOLDOWN
		_update_cooldown_label()
	else:
		_enter_menu_ready()

	_view.play_entrance_transition(self, action_panel)

func _build_fallback_context(stage_index: int, is_boss: bool) -> Dictionary:
	var gm := get_node_or_null("/root/GameManager")
	var hero_id: String = str(gm.get("p1_character")) if gm else "aron"
	var opp_id: String = str(gm.get("p2_character")) if gm else ("the_first_fallen" if is_boss else "om_hami")
	var st_id: String = str(gm.get("selected_stage")) if gm else ("throne_room" if is_boss else "temple_ruin")
	var lm := get_node_or_null("/root/LocalizationManager")
	var stage_name: String = str(lm.call("get_stage_name", st_id)) if (lm and lm.has_method("get_stage_name")) else st_id
	var id_loc := MatchResultViewScript.is_id_locale()
	var eyebrow := ("BABAK AKHIR  •  GUGUR DI HADAPAN TAKHTA" if id_loc else "FINAL TRIAL  •  FALLEN BEFORE THE THRONE") if is_boss else (("TANTANGAN SOUL  •  RONDE %d / 8 GAGAL" if id_loc else "SOUL TRIAL  •  ROUND %d / 8 FAILED") % stage_index)
	return {
		"theme_mode": "defeat",
		"headline": "DEFEAT",
		"eyebrow": eyebrow,
		"featured_char_id": hero_id,
		"featured_name": hero_id,
		"featured_ribbon": ("—  PAHLAWAN GUGUR  •  P1  —" if id_loc else "—  FALLEN CHALLENGER  •  P1  —"),
		"featured_accent": Color(0.86, 0.18, 0.24),
		"verdict_title": "TANTANGAN GAGAL!" if id_loc else "TRIAL FAILED!",
		"verdict_subtitle": ("DIKALAHKAN OLEH %s" if id_loc else "DEFEATED BY %s") % MatchResultViewScript.get_char_display_name(opp_id),
		"end_cause": "KO",
		"is_sudden_death": false,
		"timer_text": "--",
		"stage_name": stage_name,
		"max_stocks": int(gm.get("round_stocks")) if gm else 3,
		"combatants": [
			{"char_id": hero_id, "name": hero_id, "role_tag": "P1", "color": Color(0.2, 0.85, 1.0), "stocks": 0, "hp_percent": 0.0, "is_winner": false},
			{"char_id": opp_id, "name": opp_id, "role_tag": "BOSS" if is_boss else "CPU", "color": Color(1.0, 0.35, 0.2), "stocks": 1, "hp_percent": 100.0, "is_winner": true}
		]
	}

func close_overlay() -> void:
	_state = OverlayState.HIDDEN
	_cooldown_remaining = 0.0
	if root_control:
		root_control.visible = false
	if confirm_backdrop:
		confirm_backdrop.visible = false

func _process(delta: float) -> void:
	if _state != OverlayState.LOCKED_COOLDOWN:
		return
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
	_update_cooldown_label()
	if _cooldown_remaining <= 0.0:
		_enter_menu_ready()

func _update_cooldown_label() -> void:
	var secs_left: int = maxi(1, int(ceil(_cooldown_remaining)))
	if secs_left == _last_cooldown_sec:
		return
	_last_cooldown_sec = secs_left
	if status_label:
		status_label.text = tr("DEFEAT_LOCK_WAIT") % secs_left

func _set_action_buttons_disabled(is_disabled: bool) -> void:
	for btn in [retry_button, level_select_button, main_menu_button]:
		if btn:
			btn.disabled = is_disabled
			btn.focus_mode = Control.FOCUS_NONE if is_disabled else Control.FOCUS_ALL

func _enter_menu_ready(focus_target: Button = null) -> void:
	_state = OverlayState.MENU_READY
	_set_action_buttons_disabled(false)
	if action_bar_margin:
		action_bar_margin.visible = true
	if confirm_backdrop:
		confirm_backdrop.visible = false
	if status_label:
		status_label.text = tr("DEFEAT_READY_HINT")

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	var target: Button = focus_target if focus_target else retry_button
	if target:
		target.grab_focus()

func _enter_confirm_leave() -> void:
	_state = OverlayState.CONFIRM_LEAVE
	_apply_confirm_texts()
	if action_bar_margin:
		action_bar_margin.visible = false
	if confirm_backdrop:
		confirm_backdrop.visible = true

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if confirm_no_btn:
		confirm_no_btn.grab_focus()

func _apply_texts() -> void:
	if retry_button:
		retry_button.text = tr("DEFEAT_RETRY_BTN")
	if level_select_button:
		level_select_button.text = tr("RES_LEVEL_SELECT")
	if main_menu_button:
		main_menu_button.text = tr("DEFEAT_MAIN_MENU_BTN")
	if _state == OverlayState.LOCKED_COOLDOWN:
		_last_cooldown_sec = -1
		_update_cooldown_label()
	elif _state == OverlayState.MENU_READY and status_label:
		status_label.text = tr("DEFEAT_READY_HINT")
	_apply_confirm_texts()

func _apply_confirm_texts() -> void:
	if _is_boss_stage:
		if confirm_title:
			confirm_title.text = tr("DEFEAT_LEAVE_BOSS_TITLE")
			confirm_title.add_theme_color_override("font_color", Color(1.0, 0.35, 0.32))
		if confirm_message:
			confirm_message.text = tr("DEFEAT_LEAVE_BOSS_MSG")
	else:
		if confirm_title:
			confirm_title.text = tr("DEFEAT_LEAVE_STAGE_TITLE")
			confirm_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
		if confirm_message:
			confirm_message.text = tr("DEFEAT_LEAVE_STAGE_MSG") % _stage_index

	if confirm_yes_btn:
		confirm_yes_btn.text = tr("DEFEAT_LEAVE_YES_BTN")
	if confirm_no_btn:
		confirm_no_btn.text = tr("DEFEAT_LEAVE_NO_BTN")

func _input(event: InputEvent) -> void:
	if _state == OverlayState.HIDDEN or _action_emitted:
		return

	if _state == OverlayState.LOCKED_COOLDOWN:
		if (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
			get_viewport().set_input_as_handled()
		return

	var gm := get_node_or_null("/root/GameManager")
	var consumed := [false]
	var nav_dir: int = int(_view.poll_navigation_direction(event, gm, consumed))

	if _state == OverlayState.MENU_READY:
		if nav_dir != 0:
			get_viewport().set_input_as_handled()
			var menu_btns: Array[Button] = [retry_button, level_select_button, main_menu_button]
			MatchResultViewScript.step_button_focus(menu_btns, nav_dir, get_viewport())
			return
		if consumed[0]:
			get_viewport().set_input_as_handled()
			return
		if (event.is_action_pressed("restart") and MatchResultViewScript.is_event_from_allowed_device(event, gm)) or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R):
			get_viewport().set_input_as_handled()
			_on_retry_pressed()
			return
		if MatchResultViewScript.is_back_input(event, gm) or (event.is_action_pressed("pause") and MatchResultViewScript.is_event_from_allowed_device(event, gm)):
			get_viewport().set_input_as_handled()
			_on_main_menu_pressed()
			return
		if MatchResultViewScript.is_confirm_input(event, gm):
			get_viewport().set_input_as_handled()
			_activate_focused_button([retry_button, level_select_button, main_menu_button], retry_button)
			return
	elif _state == OverlayState.CONFIRM_LEAVE:
		if nav_dir != 0:
			get_viewport().set_input_as_handled()
			var confirm_btns: Array[Button] = [confirm_yes_btn, confirm_no_btn]
			MatchResultViewScript.step_button_focus(confirm_btns, nav_dir, get_viewport())
			return
		if consumed[0]:
			get_viewport().set_input_as_handled()
			return
		if MatchResultViewScript.is_back_input(event, gm) or (event.is_action_pressed("pause") and MatchResultViewScript.is_event_from_allowed_device(event, gm)):
			get_viewport().set_input_as_handled()
			_on_confirm_no_pressed()
			return
		if MatchResultViewScript.is_confirm_input(event, gm):
			get_viewport().set_input_as_handled()
			_activate_focused_button([confirm_yes_btn, confirm_no_btn], confirm_no_btn)
			return

func _activate_focused_button(candidates: Array[Button], fallback: Button) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	for btn in candidates:
		if btn and focused == btn and not btn.disabled:
			btn.emit_signal("pressed")
			return
	if fallback and not fallback.disabled:
		fallback.emit_signal("pressed")

func _on_retry_pressed() -> void:
	if _state != OverlayState.MENU_READY or _action_emitted:
		return
	_action_emitted = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	close_overlay()
	retry_requested.emit()

func _on_level_select_pressed() -> void:
	if _state != OverlayState.MENU_READY or _action_emitted:
		return
	_action_emitted = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	close_overlay()
	level_select_requested.emit()

func _on_main_menu_pressed() -> void:
	if _state != OverlayState.MENU_READY or _action_emitted:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	_enter_confirm_leave()

func _on_confirm_no_pressed() -> void:
	if _state != OverlayState.CONFIRM_LEAVE or _action_emitted:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	_enter_menu_ready(main_menu_button)

func _on_confirm_yes_pressed() -> void:
	if _state != OverlayState.CONFIRM_LEAVE or _action_emitted:
		return
	_action_emitted = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	close_overlay()
	main_menu_confirmed.emit()
