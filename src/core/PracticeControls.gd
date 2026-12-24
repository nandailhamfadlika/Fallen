extends RefCounted

## Only the menus and single-player practice modes opt into device switching.
signal device_changed

var joypad_id: int = -1

func observe(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_select(-1)
	elif event is InputEventJoypadButton and event.pressed:
		_select(event.device)
	elif event is InputEventJoypadMotion:
		# Match the axes and deadzones polled by PlayerInput.
		if (event.axis == JOY_AXIS_LEFT_X and absf(event.axis_value) > 0.25
				or event.axis == JOY_AXIS_LEFT_Y and absf(event.axis_value) > 0.5
				or event.axis == JOY_AXIS_TRIGGER_RIGHT and event.axis_value > 0.4):
			_select(event.device)

func on_connection_changed(id: int, connected: bool) -> void:
	if not connected and joypad_id == id:
		_select(-1)

func _select(id: int) -> void:
	if id != joypad_id:
		joypad_id = id
		device_changed.emit()

func assign_player(player: Dictionary) -> void:
	player.device_type = "joypad" if joypad_id >= 0 else "keyboard_wasd"
	player.device_id = joypad_id

func button(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			match event.button_index:
				JOY_BUTTON_A: return "A / Cross"
				JOY_BUTTON_B: return "B / Circle"
				JOY_BUTTON_X: return "X / Square"
				JOY_BUTTON_Y: return "Y / Triangle"
				JOY_BUTTON_LEFT_SHOULDER: return "LB / L1"
				JOY_BUTTON_RIGHT_SHOULDER: return "RB / R1"
				JOY_BUTTON_LEFT_STICK: return "L3"
				JOY_BUTTON_RIGHT_STICK: return "R3"
				JOY_BUTTON_BACK: return "Back / Share"
				JOY_BUTTON_START: return "Start / Options"
			return event.as_text()
	return action
