extends Node
## Samples one local device. The fighter itself only consumes commands.
## -1 = keyboard; 0 and up = a specific connected controller.

var _previous: Dictionary = {}
var _wait_for_release: bool = false

func sample(device: int) -> Dictionary:
	var held: Dictionary
	var axis: float
	if device < 0:
		axis = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
		axis -= float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		held = {
			"jump": Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP),
			"crouch": Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN),
			"light": Input.is_physical_key_pressed(KEY_R) or Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_Z),
			"heavy": Input.is_physical_key_pressed(KEY_F) or Input.is_physical_key_pressed(KEY_K) or Input.is_physical_key_pressed(KEY_X),
			"dodge": Input.is_physical_key_pressed(KEY_SHIFT),
		}
	else:
		axis = Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		axis = 0.0 if absf(axis) < 0.2 else axis
		if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT):
			axis = -1.0
		elif Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT):
			axis = 1.0
		held = {
			"jump": Input.is_joy_button_pressed(device, JOY_BUTTON_A) or Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP),
			"crouch": Input.get_joy_axis(device, JOY_AXIS_LEFT_Y) > 0.5 or Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN),
			"light": Input.is_joy_button_pressed(device, JOY_BUTTON_X),
			"heavy": Input.is_joy_button_pressed(device, JOY_BUTTON_Y),
			"dodge": Input.is_joy_button_pressed(device, JOY_BUTTON_B),
		}
	var command: Dictionary = {"move": axis, "crouch": held["crouch"]}
	if _wait_for_release:
		_wait_for_release = held["jump"] or held["light"] or held["heavy"] or held["dodge"]
		_previous = held
		return command
	for action: String in ["jump", "light", "heavy", "dodge"]:
		command[action] = held[action] and not _previous.get(action, false)
	command["jump_released"] = not held["jump"] and _previous.get("jump", false)
	_previous = held
	return command

func reset(wait_for_release: bool = false) -> void:
	_previous.clear()
	_wait_for_release = wait_for_release
