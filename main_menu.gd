extends Control

var _menu_device: int = -1

func _ready() -> void:
	$VBoxContainer/SoloTrainingButton.grab_focus()

func _input(event: InputEvent) -> void:
	# The device that activates Solo Training controls its one player.
	if event is InputEventJoypadButton and event.pressed:
		_menu_device = event.device
	elif event is InputEventKey and event.pressed:
		_menu_device = -1
	elif event is InputEventMouseButton and event.pressed:
		_menu_device = -1

func _on_solo_training_pressed() -> void:
	# Replace stale multiplayer selections; no second player or ready lobby needed.
	GameData.selected_players = [{
		"device": _menu_device,
		"player": 1,
		"character": "Cyberpunk",
		"character_index": 4,
	}]
	get_tree().change_scene_to_file("res://arenas/forest_training.tscn")

func _on_play_button_pressed():
	get_tree().change_scene_to_file("res://player_select.tscn")

func _on_options_button_pressed():
	get_tree().change_scene_to_file("res://options_menu.tscn")



func _on_quit_button_pressed() -> void:
	get_tree().quit()
