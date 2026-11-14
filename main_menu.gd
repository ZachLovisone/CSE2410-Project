extends Control

func _on_play_button_pressed():
	get_tree().change_scene_to_file("res://character_select.tscn")

func _on_options_button_pressed():
	get_tree().change_scene_to_file("res://options_menu.tscn")



func _on_quit_button_pressed() -> void:
	get_tree().quit()
