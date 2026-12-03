extends Node

var selected_players: Array = []
var last_result: Dictionary = {}

func _ready() -> void:
	# Extend Godot's built-in GUI controls without replacing arrows or gamepads.
	var keys := {"ui_up": KEY_W, "ui_down": KEY_S, "ui_left": KEY_A, "ui_right": KEY_D}
	for action: String in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keys[action]
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)
	# This project's built-in accept/cancel actions lacked gamepad buttons.
	var buttons := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B}
	for action: String in buttons:
		var event := InputEventJoypadButton.new()
		event.device = -1 # GUI navigation accepts any controller, gameplay stays per-device.
		event.button_index = buttons[action]
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)
