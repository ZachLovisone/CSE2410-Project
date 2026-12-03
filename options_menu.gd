extends Control

func _ready() -> void:
	var volume: HSlider = $ColorRect/VBoxContainer/VolumeBar
	volume.min_value = 0.0
	volume.max_value = 100.0
	volume.step = 5.0
	volume.value = 0.0 if AudioServer.is_bus_mute(0) else db_to_linear(AudioServer.get_bus_volume_db(0)) * 100.0
	volume.value_changed.connect(_on_volume_changed)
	volume.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()

func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_mute(0, value <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value / 100.0, 0.001)))

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://main_menu.tscn")
