class_name CampaignDefeatOverlay
extends CanvasLayer

## CampaignDefeatOverlay - Post-defeat Story Mode panel with a 2-second anti-spam
## cooldown lock, interactive Retry / Main Menu actions, and a confirmation modal
## before leaving to the Main Menu.

signal retry_requested
signal main_menu_confirmed

enum OverlayState {
	HIDDEN,
	LOCKED_COOLDOWN,
	MENU_READY,
	CONFIRM_LEAVE
}

@export var cooldown_duration: float = 2.0

@onready var root_control: Control = $RootControl
@onready var action_bar_margin: MarginContainer = $RootControl/ActionBarMargin
@onready var status_label: Label = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/StatusLabel
@onready var retry_button: Button = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/ActionButtons/RetryButton
@onready var main_menu_button: Button = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/ActionButtons/MainMenuButton
@onready var confirm_backdrop: ColorRect = $RootControl/ConfirmBackdrop
@onready var confirm_title: Label = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ConfirmTitle
@onready var confirm_message: Label = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ConfirmMessage
@onready var confirm_yes_btn: Button = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ButtonBox/ConfirmYesBtn
@onready var confirm_no_btn: Button = $RootControl/ConfirmBackdrop/ConfirmCenterContainer/ConfirmPanel/MarginContainer/VBoxContainer/ButtonBox/ConfirmNoBtn

var _state: OverlayState = OverlayState.HIDDEN
var _cooldown_remaining: float = 0.0
var _last_cooldown_sec: int = -1
var _stage_index: int = 1
var _is_boss_stage: bool = false
var _action_emitted: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_wire_controls()
	_wire_focus_neighbors()
	_connect_localization()
	_apply_texts()
	close_overlay()

func _wire_controls() -> void:
	var am := get_node_or_null("/root/AudioManager")
	var buttons: Array[Button] = [retry_button, main_menu_button, confirm_yes_btn, confirm_no_btn]
	for btn in buttons:
		if not btn:
			continue
		if am:
			am.wire_button_sfx(btn, "", true)

	if retry_button and not retry_button.pressed.is_connected(_on_retry_pressed):
		retry_button.pressed.connect(_on_retry_pressed)
	if main_menu_button and not main_menu_button.pressed.is_connected(_on_main_menu_pressed):
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if confirm_yes_btn and not confirm_yes_btn.pressed.is_connected(_on_confirm_yes_pressed):
		confirm_yes_btn.pressed.connect(_on_confirm_yes_pressed)
	if confirm_no_btn and not confirm_no_btn.pressed.is_connected(_on_confirm_no_pressed):
		confirm_no_btn.pressed.connect(_on_confirm_no_pressed)

func _wire_focus_neighbors() -> void:
	if retry_button and main_menu_button:
		var retry_path := retry_button.get_path()
		var menu_path := main_menu_button.get_path()
		retry_button.focus_neighbor_left = menu_path
		retry_button.focus_neighbor_right = menu_path
		main_menu_button.focus_neighbor_left = retry_path
		main_menu_button.focus_neighbor_right = retry_path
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
	_stage_index = maxi(1, stage_index)
	_is_boss_stage = is_boss_stage
	_action_emitted = false
	_cooldown_remaining = maxf(0.0, cooldown_duration)
	_last_cooldown_sec = -1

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
	if retry_button:
		retry_button.disabled = is_disabled
		retry_button.focus_mode = Control.FOCUS_NONE if is_disabled else Control.FOCUS_ALL
	if main_menu_button:
		main_menu_button.disabled = is_disabled
		main_menu_button.focus_mode = Control.FOCUS_NONE if is_disabled else Control.FOCUS_ALL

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
	# Default focus on NO / STAY for safety against accidental exit
	if confirm_no_btn:
		confirm_no_btn.grab_focus()

func _apply_texts() -> void:
	if retry_button:
		retry_button.text = tr("DEFEAT_RETRY_BTN")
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
			confirm_title.add_theme_color_override("font_color", Color(1.0, 0.35, 0.28))
		if confirm_message:
			confirm_message.text = tr("DEFEAT_LEAVE_BOSS_MSG")
	else:
		if confirm_title:
			confirm_title.text = tr("DEFEAT_LEAVE_STAGE_TITLE")
			confirm_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		if confirm_message:
			confirm_message.text = tr("DEFEAT_LEAVE_STAGE_MSG") % _stage_index

	if confirm_yes_btn:
		confirm_yes_btn.text = tr("DEFEAT_LEAVE_YES_BTN")
	if confirm_no_btn:
		confirm_no_btn.text = tr("DEFEAT_LEAVE_NO_BTN")

func _input(event: InputEvent) -> void:
	if _state == OverlayState.HIDDEN or _action_emitted:
		return

	# Swallow every press during the 2-second cooldown lock so combat spam never exits
	if _state == OverlayState.LOCKED_COOLDOWN:
		if (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed) or (event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()
		return

	if _state == OverlayState.MENU_READY:
		if event.is_action_pressed("restart") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R):
			_on_retry_pressed()
			get_viewport().set_input_as_handled()
			return
		if _is_back_event(event):
			_on_main_menu_pressed()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_A, KEY_D]:
			_toggle_pair_focus(retry_button, main_menu_button)
			get_viewport().set_input_as_handled()
			return
		if _is_campaign_confirm_event(event):
			_activate_focused_button([retry_button, main_menu_button], retry_button)
			get_viewport().set_input_as_handled()
			return
	elif _state == OverlayState.CONFIRM_LEAVE:
		if _is_back_event(event):
			_on_confirm_no_pressed()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_A, KEY_D]:
			_toggle_pair_focus(confirm_yes_btn, confirm_no_btn)
			get_viewport().set_input_as_handled()
			return
		if _is_campaign_confirm_event(event):
			_activate_focused_button([confirm_yes_btn, confirm_no_btn], confirm_no_btn)
			get_viewport().set_input_as_handled()
			return

func _is_back_event(event: InputEvent) -> bool:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		return true
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		return true
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		return true
	return false

func _is_campaign_confirm_event(event: InputEvent) -> bool:
	var gm := get_node_or_null("/root/GameManager")
	var dev_type: String = gm.campaign_player_device_type if gm else "keyboard_wasd"
	var dev_id: int = gm.campaign_player_device_id if gm else -1
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			return true
		if dev_type == "keyboard_wasd" and event.physical_keycode == KEY_F:
			return true
		if dev_type == "keyboard_arrows" and event.physical_keycode == KEY_H:
			return true
	if dev_type == "joypad" and event is InputEventJoypadButton and event.pressed and event.device == dev_id and event.button_index == JOY_BUTTON_A:
		return true
	return false

func _toggle_pair_focus(btn_a: Button, btn_b: Button) -> void:
	if not btn_a or not btn_b:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused == btn_a:
		btn_b.grab_focus()
	else:
		btn_a.grab_focus()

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
