class_name PlayerInput
extends RefCounted

## Universal Input Reader for Fallen
## Supports Keyboard P1 (WASD profile), Keyboard P2 (IJKL profile), and Gamepads (Device ID 0..3)
## Dynamically reads custom bindings from SettingsManager while isolating P1 and P2 profiles.

enum DeviceType {
	KEYBOARD_WASD,
	KEYBOARD_ARROWS,
	JOYPAD
}

var device_type: DeviceType = DeviceType.KEYBOARD_WASD
var joypad_id: int = -1 # ID Gamepad (0, 1, 2, 3...) atau -1 untuk keyboard
var player_slot: int = 1 # 1 = P1, 2 = P2, 3 = P3, 4 = P4 (isolates P1 vs P2 controller profiles)

# State tombol saat ini dan sebelumnya untuk deteksi "just pressed"
var _prev_jump: bool = false
var _prev_attack: bool = false
var _prev_dodge: bool = false
var _prev_down: bool = false
var _prev_up: bool = false
var _prev_left: bool = false
var _prev_right: bool = false
var _prev_start: bool = false

var move_axis: float = 0.0
var jump_just_pressed: bool = false
var attack_just_pressed: bool = false
var dodge_just_pressed: bool = false
var down_just_pressed: bool = false
var up_just_pressed: bool = false
var left_just_pressed: bool = false
var right_just_pressed: bool = false
var start_just_pressed: bool = false
var confirm_just_pressed: bool = false
var cancel_just_pressed: bool = false

var _prev_confirm: bool = false
var _prev_cancel: bool = false

var jump_held: bool = false
var attack_held: bool = false
var down_held: bool = false
var dodge_held: bool = false
var confirm_held: bool = false
var cancel_held: bool = false
var start_held: bool = false

static func _get_settings_manager() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null("SettingsManager")
	return null

func update() -> void:
	var cur_jump := false
	var cur_attack := false
	var cur_dodge := false
	var cur_down := false
	var cur_up := false
	var cur_left := false
	var cur_right := false
	var cur_start := false
	var cur_confirm := false
	var cur_cancel := false
	var cur_axis := 0.0

	var sm := _get_settings_manager()

	match device_type:
		DeviceType.KEYBOARD_WASD:
			var k_left: int = int(sm.call("get_keyboard_binding", "keyboard_wasd", "move_left")) if sm else KEY_A
			var k_right: int = int(sm.call("get_keyboard_binding", "keyboard_wasd", "move_right")) if sm else KEY_D
			var k_jump: int = int(sm.call("get_keyboard_binding", "keyboard_wasd", "jump")) if sm else KEY_W
			var k_down: int = int(sm.call("get_keyboard_binding", "keyboard_wasd", "down")) if sm else KEY_S
			var k_attack: int = int(sm.call("get_keyboard_binding", "keyboard_wasd", "attack")) if sm else KEY_F
			var k_dodge: int = int(sm.call("get_keyboard_binding", "keyboard_wasd", "dodge")) if sm else KEY_SHIFT

			var left_press := Input.is_physical_key_pressed(k_left as Key)
			var right_press := Input.is_physical_key_pressed(k_right as Key)
			cur_left = left_press
			cur_right = right_press
			cur_axis = (1.0 if right_press else 0.0) - (1.0 if left_press else 0.0)

			cur_jump = Input.is_physical_key_pressed(k_jump as Key) or Input.is_physical_key_pressed(KEY_SPACE)
			cur_up = Input.is_physical_key_pressed(k_jump as Key)
			cur_down = Input.is_physical_key_pressed(k_down as Key)

			cur_attack = Input.is_physical_key_pressed(k_attack as Key)
			cur_dodge = Input.is_physical_key_pressed(k_dodge as Key)
			cur_confirm = cur_attack
			cur_cancel = cur_dodge
			cur_start = Input.is_physical_key_pressed(KEY_SPACE)

		DeviceType.KEYBOARD_ARROWS:
			var k2_left: int = int(sm.call("get_keyboard_binding", "keyboard_arrows", "move_left")) if sm else KEY_J
			var k2_right: int = int(sm.call("get_keyboard_binding", "keyboard_arrows", "move_right")) if sm else KEY_L
			var k2_jump: int = int(sm.call("get_keyboard_binding", "keyboard_arrows", "jump")) if sm else KEY_I
			var k2_down: int = int(sm.call("get_keyboard_binding", "keyboard_arrows", "down")) if sm else KEY_K
			var k2_attack: int = int(sm.call("get_keyboard_binding", "keyboard_arrows", "attack")) if sm else KEY_H
			var k2_dodge: int = int(sm.call("get_keyboard_binding", "keyboard_arrows", "dodge")) if sm else KEY_U

			var left_press := Input.is_physical_key_pressed(k2_left as Key)
			var right_press := Input.is_physical_key_pressed(k2_right as Key)
			cur_left = left_press
			cur_right = right_press
			cur_axis = (1.0 if right_press else 0.0) - (1.0 if left_press else 0.0)

			cur_jump = Input.is_physical_key_pressed(k2_jump as Key)
			cur_up = Input.is_physical_key_pressed(k2_jump as Key)
			cur_down = Input.is_physical_key_pressed(k2_down as Key)

			cur_attack = Input.is_physical_key_pressed(k2_attack as Key)
			cur_dodge = Input.is_physical_key_pressed(k2_dodge as Key)
			cur_confirm = cur_attack
			cur_cancel = cur_dodge
			cur_start = Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_KP_ENTER)

		DeviceType.JOYPAD:
			if joypad_id >= 0:
				var stick_x := Input.get_joy_axis(joypad_id, JOY_AXIS_LEFT_X)
				var stick_y := Input.get_joy_axis(joypad_id, JOY_AXIS_LEFT_Y)

				var dpad_left := Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_DPAD_LEFT)
				var dpad_right := Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_DPAD_RIGHT)
				var dpad_up := Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_DPAD_UP)
				var dpad_down := Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_DPAD_DOWN)

				if absf(stick_x) > 0.25:
					cur_axis = stick_x
				elif dpad_right:
					cur_axis = 1.0
				elif dpad_left:
					cur_axis = -1.0

				cur_left = (stick_x < -0.5) or dpad_left
				cur_right = (stick_x > 0.5) or dpad_right
				cur_up = (stick_y < -0.5) or dpad_up
				cur_down = (stick_y > 0.5) or dpad_down

				var b_jump: int = JOY_BUTTON_A
				var b_attack: int = JOY_BUTTON_X
				var b_dodge: int = JOY_BUTTON_RIGHT_SHOULDER
				if sm and player_slot in [1, 2]:
					var joy_prof := "joypad_p2" if player_slot == 2 else "joypad_p1"
					b_jump = int(sm.call("get_joypad_binding", joy_prof, "jump"))
					b_attack = int(sm.call("get_joypad_binding", joy_prof, "attack"))
					b_dodge = int(sm.call("get_joypad_binding", joy_prof, "dodge"))

				var assigned := [b_jump, b_attack, b_dodge]

				# Primary bound jump + classic Y/Triangle secondary alias if Y is not claimed by another action
				cur_jump = Input.is_joy_button_pressed(joypad_id, b_jump as JoyButton)
				if not cur_jump and not assigned.has(JOY_BUTTON_Y):
					cur_jump = Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_Y)

				# Primary bound attack + classic B/Circle secondary alias if B is not claimed by another action
				cur_attack = Input.is_joy_button_pressed(joypad_id, b_attack as JoyButton)
				if not cur_attack and not assigned.has(JOY_BUTTON_B):
					cur_attack = Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_B)

				# Primary bound dodge + classic LB/L1 (if unclaimed) + R2 Trigger
				cur_dodge = (
					Input.is_joy_button_pressed(joypad_id, b_dodge as JoyButton) or
					(not assigned.has(JOY_BUTTON_LEFT_SHOULDER) and Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_LEFT_SHOULDER)) or
					Input.get_joy_axis(joypad_id, JOY_AXIS_TRIGGER_RIGHT) > 0.4
				)

				# Menu UI Confirm (A / Cross), Cancel (B / Circle), and Start remain standardized
				cur_start = Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_START)
				cur_confirm = Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_A)
				cur_cancel = Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_B)

	# Update "just pressed"
	jump_just_pressed = cur_jump and not _prev_jump
	attack_just_pressed = cur_attack and not _prev_attack
	dodge_just_pressed = cur_dodge and not _prev_dodge
	down_just_pressed = cur_down and not _prev_down
	up_just_pressed = cur_up and not _prev_up
	left_just_pressed = cur_left and not _prev_left
	right_just_pressed = cur_right and not _prev_right
	start_just_pressed = cur_start and not _prev_start
	confirm_just_pressed = cur_confirm and not _prev_confirm
	cancel_just_pressed = cur_cancel and not _prev_cancel

	move_axis = cur_axis
	jump_held = cur_jump
	attack_held = cur_attack
	down_held = cur_down
	dodge_held = cur_dodge
	confirm_held = cur_confirm
	cancel_held = cur_cancel
	start_held = cur_start

	# Simpan state sebelumnya
	_prev_jump = cur_jump
	_prev_attack = cur_attack
	_prev_dodge = cur_dodge
	_prev_down = cur_down
	_prev_up = cur_up
	_prev_left = cur_left
	_prev_right = cur_right
	_prev_start = cur_start
	_prev_confirm = cur_confirm
	_prev_cancel = cur_cancel
