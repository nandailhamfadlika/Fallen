class_name MatchResultOverlay
extends CanvasLayer

## Unified Dark-Fantasy Neo-Geo Victory & Defeat Screen Overlay for FALLEN
## Handles VS Player (Victory / Draw), VS COM (Victory / Defeat / Draw),
## and Story/Campaign Victory (with 2s anti-mash lock & Continue Campaign action).

signal rematch_requested
signal change_character_requested
signal main_menu_requested
signal continue_campaign_requested
signal replay_campaign_requested
signal level_select_requested

enum ResultFlowMode {
	VERSUS,
	CAMPAIGN_VICTORY
}

enum OverlayState {
	HIDDEN,
	LOCKED_COOLDOWN,
	MENU_READY
}

const MatchResultViewScript = preload("res://src/ui/MatchResultView.gd")

const VS_COOLDOWN_SEC: float = 0.50
const CAMPAIGN_COOLDOWN_SEC: float = 2.00

@onready var root_control: Control = $RootControl
@onready var action_bar_margin: MarginContainer = $RootControl/ActionBarMargin
@onready var action_panel: PanelContainer = $RootControl/ActionBarMargin/ActionCenter/ActionPanel
@onready var status_label: Label = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/StatusLabel
@onready var primary_button: Button = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/ActionButtons/PrimaryButton
@onready var change_button: Button = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/ActionButtons/ChangeCharacterButton
@onready var secondary_button: Button = $RootControl/ActionBarMargin/ActionCenter/ActionPanel/MarginContainer/VBoxContainer/ActionButtons/SecondaryButton
@onready var _commands: Array[Button] = [primary_button, change_button, secondary_button]

var _view: RefCounted
var _flow_mode: ResultFlowMode = ResultFlowMode.VERSUS
var _state: OverlayState = OverlayState.HIDDEN
var _theme_mode: String = "victory"
var _cooldown_remaining: float = 0.0
var _campaign_auto_remaining: float = 0.0
var _campaign_is_final_stage: bool = false
var _campaign_next_stage: int = 2
var _action_emitted: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = MatchResultViewScript.new()
	_view.build_into(root_control, action_panel)
	_wire_buttons()
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and not lm.locale_changed.is_connected(_on_locale_changed):
		lm.locale_changed.connect(_on_locale_changed)
	close_overlay()

func _wire_buttons() -> void:
	var am := get_node_or_null("/root/AudioManager")
	for btn in _commands:
		if btn and am:
			am.wire_button_sfx(btn, "", true)
	change_button.pressed.connect(_on_change_character_pressed)
	if primary_button and not primary_button.pressed.is_connected(_on_primary_pressed):
		primary_button.pressed.connect(_on_primary_pressed)
	if secondary_button and not secondary_button.pressed.is_connected(_on_secondary_pressed):
		secondary_button.pressed.connect(_on_secondary_pressed)

func _wire_focus_neighbors() -> void:
	if not primary_button or not secondary_button:
		return
	if secondary_button.visible:
		for i in _commands.size():
			_commands[i].focus_neighbor_left = _commands[i - 1].get_path()
			_commands[i].focus_neighbor_right = _commands[(i + 1) % _commands.size()].get_path()
	else:
		primary_button.focus_neighbor_left = NodePath("")
		primary_button.focus_neighbor_right = NodePath("")

func get_state() -> OverlayState:
	return _state

func open_versus_result(ctx: Dictionary) -> void:
	_flow_mode = ResultFlowMode.VERSUS
	_theme_mode = str(ctx.get("theme_mode", "victory"))
	_action_emitted = false
	_cooldown_remaining = VS_COOLDOWN_SEC
	_view.reset_navigation_state()
	_view.apply_result_context(ctx)

	if secondary_button:
		secondary_button.visible = true
	MatchResultViewScript.style_command_button(primary_button, _theme_mode, true)
	change_button.visible = true
	MatchResultViewScript.style_command_button(change_button, _theme_mode, false)
	MatchResultViewScript.style_command_button(secondary_button, _theme_mode, false)
	_wire_focus_neighbors()
	_apply_button_texts()

	if root_control:
		root_control.visible = true
	if action_bar_margin:
		action_bar_margin.visible = true

	_set_buttons_disabled(true)
	var vp := get_viewport()
	if vp:
		vp.gui_release_focus()

	_state = OverlayState.LOCKED_COOLDOWN
	_update_status_hint()
	_view.play_entrance_transition(self, action_panel)

func open_campaign_victory(ctx: Dictionary, auto_duration: float = 0.0, lock_duration: float = 1.2) -> void:
	_flow_mode = ResultFlowMode.CAMPAIGN_VICTORY
	_theme_mode = "victory"
	_action_emitted = false
	_cooldown_remaining = maxf(0.0, lock_duration)
	_campaign_auto_remaining = maxf(0.0, auto_duration)
	var cur_stage: int = int(ctx.get("campaign_stage_index", 1))
	var total_stages: int = int(ctx.get("campaign_total_stages", 8))
	_campaign_is_final_stage = (cur_stage >= total_stages)
	_campaign_next_stage = cur_stage + 1

	_view.reset_navigation_state()
	_view.apply_result_context(ctx)

	if secondary_button:
		secondary_button.visible = true
	MatchResultViewScript.style_command_button(primary_button, "victory", true)
	change_button.visible = true
	MatchResultViewScript.style_command_button(change_button, "victory", false)
	MatchResultViewScript.style_command_button(secondary_button, "victory", false)
	_wire_focus_neighbors()
	_apply_button_texts()

	if root_control:
		root_control.visible = true
	if action_bar_margin:
		action_bar_margin.visible = true

	_set_buttons_disabled(true)
	var vp := get_viewport()
	if vp:
		vp.gui_release_focus()

	if _cooldown_remaining > 0.0:
		_state = OverlayState.LOCKED_COOLDOWN
		_update_status_hint()
	else:
		_enter_menu_ready()
	_view.play_entrance_transition(self, action_panel)

func update_campaign_countdown(time_left: float) -> void:
	if _flow_mode != ResultFlowMode.CAMPAIGN_VICTORY or _state == OverlayState.HIDDEN:
		return
	_campaign_auto_remaining = maxf(0.0, time_left)
	_update_status_hint()

func close_overlay() -> void:
	_state = OverlayState.HIDDEN
	_cooldown_remaining = 0.0
	if root_control:
		root_control.visible = false

func _on_locale_changed(_loc: String) -> void:
	_apply_button_texts()
	_update_status_hint()

func _apply_button_texts() -> void:
	var id_loc := MatchResultViewScript.is_id_locale()
	if _flow_mode == ResultFlowMode.CAMPAIGN_VICTORY:
		if primary_button:
			if _campaign_is_final_stage:
				primary_button.text = "EPILOG KEMENANGAN" if id_loc else "VICTORY EPILOGUE"
			else:
				primary_button.text = tr("RES_NEXT_ROUND")
		if change_button:
			change_button.text = tr("RES_REPLAY_ROUND")
		if secondary_button:
			secondary_button.text = tr("RES_LEVEL_SELECT")
	else:
		if primary_button:
			primary_button.text = tr("UI_REMATCH")
		change_button.text = tr("PAUSE_CHANGE_CHAR_BTN").to_upper()
		if secondary_button:
			secondary_button.text = tr("UI_MAIN_MENU")

func _set_buttons_disabled(dis: bool) -> void:
	for btn in _commands:
		if btn and btn.visible:
			btn.disabled = dis
			btn.focus_mode = Control.FOCUS_NONE if dis else Control.FOCUS_ALL

func _enter_menu_ready() -> void:
	_state = OverlayState.MENU_READY
	_set_buttons_disabled(false)
	_update_status_hint()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.suppress_select_for(80)
	if primary_button and primary_button.visible:
		primary_button.grab_focus()

func _update_status_hint() -> void:
	if not status_label:
		return
	var id_loc := MatchResultViewScript.is_id_locale()
	if _flow_mode == ResultFlowMode.CAMPAIGN_VICTORY:
		if _state == OverlayState.LOCKED_COOLDOWN:
			status_label.text = "MENYIMPAN HADIAH & BINTANG..." if id_loc else "SAVING STARS & REWARDS..."
		else:
			status_label.text = "[A / ENTER] KONFIRMASI   •   [B / ESC] PILIH LEVEL" if id_loc else "[A / ENTER] CONFIRM   •   [B / ESC] LEVEL SELECT"
	else:
		if _state == OverlayState.LOCKED_COOLDOWN:
			status_label.text = "MENYIAPKAN HASIL PERTANDINGAN..." if id_loc else "PREPARING MATCH RESULT..."
		else:
			status_label.text = "[A / ENTER] KONFIRMASI   •   [R] TANDING ULANG   •   [B / ESC] MENU UTAMA" if id_loc else "[A / ENTER] CONFIRM   •   [R] REMATCH   •   [B / ESC] MAIN MENU"

func _process(delta: float) -> void:
	if _state != OverlayState.LOCKED_COOLDOWN:
		return
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
	if _cooldown_remaining <= 0.0:
		_enter_menu_ready()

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
	if nav_dir != 0:
		get_viewport().set_input_as_handled()
		MatchResultViewScript.step_button_focus(_commands, nav_dir, get_viewport())
		return
	if consumed[0]:
		get_viewport().set_input_as_handled()
		return

	if _flow_mode == ResultFlowMode.VERSUS:
		if event.is_action_pressed("restart") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R):
			get_viewport().set_input_as_handled()
			_on_primary_pressed()
			return
		if MatchResultViewScript.is_back_input(event, gm):
			get_viewport().set_input_as_handled()
			_trigger_main_menu("back")
			return
		if MatchResultViewScript.is_confirm_input(event, gm):
			get_viewport().set_input_as_handled()
			_activate_focused(_commands, primary_button)
			return
	elif _flow_mode == ResultFlowMode.CAMPAIGN_VICTORY:
		if MatchResultViewScript.is_back_input(event, gm):
			get_viewport().set_input_as_handled()
			_trigger_secondary_action("back")
			return
		if MatchResultViewScript.is_confirm_input(event, gm):
			get_viewport().set_input_as_handled()
			_activate_focused(_commands, primary_button)
			return

func _activate_focused(candidates: Array[Button], fallback: Button) -> void:
	var vp := get_viewport()
	var focused := vp.gui_get_focus_owner() if vp else null
	for b in candidates:
		if b and b.visible and not b.disabled and focused == b:
			b.emit_signal("pressed")
			return
	if fallback and fallback.visible and not fallback.disabled:
		fallback.emit_signal("pressed")

func _on_primary_pressed() -> void:
	if _state != OverlayState.MENU_READY or _action_emitted:
		return
	_action_emitted = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	close_overlay()
	if _flow_mode == ResultFlowMode.CAMPAIGN_VICTORY:
		continue_campaign_requested.emit()
	else:
		rematch_requested.emit()

func _on_change_character_pressed() -> void:
	if _state != OverlayState.MENU_READY or _action_emitted:
		return
	_action_emitted = true
	AudioManager.play_sfx("confirm")
	close_overlay()
	if _flow_mode == ResultFlowMode.CAMPAIGN_VICTORY:
		replay_campaign_requested.emit()
	else:
		change_character_requested.emit()

func _on_secondary_pressed() -> void:
	_trigger_secondary_action("confirm")

func _trigger_secondary_action(sfx_key: String) -> void:
	if _state != OverlayState.MENU_READY or _action_emitted:
		return
	_action_emitted = true
	var am := get_node_or_null("/root/AudioManager")
	if am and not sfx_key.is_empty():
		am.play_sfx(sfx_key)
	close_overlay()
	if _flow_mode == ResultFlowMode.CAMPAIGN_VICTORY:
		level_select_requested.emit()
	else:
		main_menu_requested.emit()

func _trigger_main_menu(sfx_key: String) -> void:
	_trigger_secondary_action(sfx_key)
