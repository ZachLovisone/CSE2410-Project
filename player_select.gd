extends Control
signal selection_finished(selections: Array)

const MAX_PLAYERS = 4
const CHARACTERS = [
	"Michael Jackson",
	"Freddy Mercury",
	"Jimi Hendrix",
	"Snoop Dogg",
	"Cyberpunk",
]
const CHARACTER_IMAGES = [
	preload("res://Characters/Michael_Jackson.jpeg"),
	preload("res://Characters/Freddy_Mercury.jpeg"),
	preload("res://Characters/Jimi_Hendrix.jpeg"),
	preload("res://Characters/Snoop_Dogg.jpg"),
	preload("res://Characters/Cyberpunk/portrait.tres"),
]
const PLAYER_COLORS = [
	Color("#60a5fa"),
	Color("#f87171"),
	Color("#4ade80"),
	Color("#facc15"),
]

const CYBERPUNK_INDEX = 4
const KEYBOARD_DEVICE = -1
const MENU_BACKGROUND = preload("res://ui/forest_menu_background.tscn")

@export var game_scene: PackedScene
var players: Dictionary = {}
var panels: Array = []
var character_labels: Array = []
var character_portraits: Array = []
var status_labels: Array = []
var status_label = Label.new()
var start_label = Label.new()
var starting = false
var stick_directions: Dictionary = {}

# Called when the node enters the scene tree for the first time.
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_interface()
	Input.joy_connection_changed.connect(controller_connection_changed)
	update_interface()

func build_interface():
	add_child(MENU_BACKGROUND.instantiate())
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",24)
	margin.add_theme_constant_override("margin_right",24)
	margin.add_theme_constant_override("margin_top",24)
	margin.add_theme_constant_override("margin_bottom",24)
	add_child(margin)
	var main = VBoxContainer.new()
	main.add_theme_font_size_override("font_size",36)
	margin.add_child(main)
	var heading = Label.new()
	heading.text = "RIVALS / CHARACTER SELECT"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",36)
	main.add_child(heading)
	var instructions = Label.new()
	instructions.text = "Enter / Space: join, ready, start | WASD: select | Esc: back\nController: A to join/ready/start | stick / D-pad: select | B: back"
	instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions.add_theme_font_size_override("font_size",20)
	main.add_child(instructions)
	
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",16)
	main.add_child(grid)
	
	for i in range(MAX_PLAYERS):
		create_player_panel(grid,	i)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.text = "One player is enough. Extra players are optional. Only Cyberpunk is playable so far."
	main.add_child(status_label)
	start_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_label.add_theme_font_size_override("font_size",22)
	main.add_child(start_label)

func create_player_panel(parent, index):
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(300,200)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.13, 0.21, 0.84)
	style.border_color = PLAYER_COLORS[index]
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	panels.append(panel)
	
	var content = VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation",12)
	panel.add_child(content)
	
	var player_name = Label.new()
	player_name.text = "PLAYER" + str(index+1)
	player_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	player_name.add_theme_color_override(
		"font_color",
		PLAYER_COLORS[index]
	)
	player_name.add_theme_font_size_override("font_size",24)
	content.add_child(player_name)
	var portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(110,110)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(portrait)
	character_portraits.append(portrait)
	
	var character = Label.new()
	character.text = "Enter / Space / A to join"
	character.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	character.add_theme_font_size_override("font_size",22)
	
	content.add_child(character)
	character_labels.append(character)
	
	var status = Label.new()
	status.text = "Not Joined"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(status)
	status_labels.append(status)

func _input(event):
	if starting:
		return
	var device: int = KEYBOARD_DEVICE
	var action: String = ""
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		match key:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z:
				action = "confirm"
			KEY_A, KEY_LEFT, KEY_W, KEY_UP:
				action = "previous"
			KEY_D, KEY_RIGHT, KEY_S, KEY_DOWN:
				action = "next"
			KEY_ESCAPE, KEY_BACKSPACE:
				action = "back"
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return
		device = event.device
		match event.button_index:
			JOY_BUTTON_A:
				action = "confirm"
			JOY_BUTTON_B:
				action = "back"
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP:
				action = "previous"
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN:
				action = "next"
			JOY_BUTTON_START:
				action = "start"
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		device = event.device
		var direction: int = int(signf(event.axis_value)) if absf(event.axis_value) > 0.6 else 0
		var axis_key := Vector2i(device, event.axis)
		var previous: int = stick_directions.get(axis_key, 0)
		stick_directions[axis_key] = direction
		if direction != 0 and direction != previous:
			action = "previous" if direction < 0 else "next"
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	handle_selection_action(device, action)

func handle_selection_action(device: int, action: String) -> void:
	if not players.has(device):
		if action == "confirm":
			join_player(device)
		elif action == "back" and players.is_empty():
			get_tree().change_scene_to_file("res://main_menu.tscn")
		update_interface()
		return
	var player = players[device]
	match action:
		"previous", "next":
			if not player["ready"]:
				player["character"] = posmod(
					player["character"] + (-1 if action == "previous" else 1),
					CHARACTERS.size()
				)
		"confirm":
			if player["ready"] and all_players_ready():
				start_game()
			elif player["character"] == CYBERPUNK_INDEX:
				player["ready"] = true
		"back":
			if player["ready"]:
				player["ready"] = false
			else:
				remove_player(device)
		"start":
			if all_players_ready():
				start_game()
	update_interface()

func join_player(device):
	if players.size() >= MAX_PLAYERS:
		return
	var slot = get_available_slot()
	
	if slot == -1:
		return
	
	players[device] = {
		"slot": slot,
		"character": CYBERPUNK_INDEX,
		"ready": false
	}
	print("Player device joined: ", device)
	
func get_available_slot():
	for slot in range(MAX_PLAYERS):
		var occupied = false
		for player in players.values():
			if player["slot"] == slot:
				occupied = true
				break
		if not occupied:
			return slot
	return -1
func remove_player(device):
	players.erase(device)
	update_interface()
func controller_connection_changed(device, connected):
	if not connected:
		remove_player(device)
		stick_directions.erase(Vector2i(device, JOY_AXIS_LEFT_X))
		stick_directions.erase(Vector2i(device, JOY_AXIS_LEFT_Y))

func update_interface():
	for i in range(MAX_PLAYERS):
		character_portraits[i].texture = null
		character_labels[i].text = "Enter / Space / A to join"
		status_labels[i].text = "Optional player - not joined"
		status_labels[i].add_theme_color_override(
			"font_color",
			Color.GRAY,
		)
	for device in players:
		var player = players[device]
		var slot = player["slot"]
		var character = CHARACTERS[player["character"]]
		character_portraits[slot].texture = CHARACTER_IMAGES[player["character"]]
		
		if player["ready"]:
			character_labels[slot].text = character
			status_labels[slot].text = "ready"
			
			status_labels[slot].add_theme_color_override(
				"font_color",
				Color.LIME_GREEN,
			)
		else:
			character_labels[slot].text = (
				"< " + character + " >"
			)
			var device_name: String = "Keyboard" if device == KEYBOARD_DEVICE else "Controller %d" % (device + 1)
			status_labels[slot].text = device_name + (" - selecting" if player["character"] == CYBERPUNK_INDEX else " - coming soon")
			status_labels[slot].add_theme_color_override(
				"font_color",
				Color.WHITE,
			)
	if all_players_ready():
		start_label.text = ("SOLO READY" if players.size() == 1 else "ALL READY") + " - ENTER / SPACE / A / START TO PLAY"
		start_label.add_theme_color_override(
			"font_color",
			Color.LIME_GREEN
		)
	else:
		start_label.text = "Join with Enter / Space / A. You can play alone." if players.is_empty() else "Confirm your character to ready up. Empty slots are optional."
		start_label.add_theme_color_override(
			"font_color",
			Color.WHITE
		)
func all_players_ready():
	if players.is_empty():
		return false
	for player in players.values():
		if not player["ready"]:
			return false
	return true
	
func start_game():
	if starting or not all_players_ready():
		return
	starting = true
	var selections: Array = []
	for device in players:
		var player = players[device]
		selections.append({
			"device": device,
			"player": player["slot"] + 1,
			"character": CHARACTERS[player["character"]],
			"character_index": player["character"]
		})
	selections.sort_custom(
		func(a, b): return a["player"] <b["player"]
	)
	print("Starting game")
	print(selections)
	selection_finished.emit(selections)
	if game_scene != null:
		GameData.selected_players = selections
		get_tree().change_scene_to_packed(game_scene)
	else:
		starting = false
		start_label.text = "Assign an arena to Game Scene in the Inspector."
