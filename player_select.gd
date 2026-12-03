extends Control
signal selection_finished(selections: Array)

const MAX_PLAYERS = 4
const CHARACTERS = [
	"Cardboard",
	"Plastic",
	"Rubber",
	"Wood",
]
const PLAYER_COLORS = [
	Color("#60a5fa"),
	Color("#f87171"),
	Color("#4ade80"),
	Color("#facc15"),
]

#TODO: Replace this with a functioning call to move to gameplay once the gameplay scene is set up.
@export var game_scene: PackedScene
var players: Dictionary = {}
var panels: Array = []
var character_labels: Array = []
var status_labels: Array = []
var status_label = Label.new()
var start_label = Label.new()
var starting = false

# Called when the node enters the scene tree for the first time.
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_interface()
	Input.joy_connection_changed.connect(controller_connection_changed)
	update_interface()

func build_interface():
	var background = ColorRect.new()
	background.color = ("111827")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	add_child(background)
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
	heading.text = "CHARACTER SELECT"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",36)
	main.add_child(heading)
	var instructions = Label.new()
	instructions.text = "A: join/confirm | B: back | d-pad: select"
	instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions.add_theme_font_size_override("font_size",36)
	main.add_child(instructions)
	
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",16)
	main.add_child(grid)
	
	for i in range(MAX_PLAYERS):
		create_player_panel(grid,	i)
		var initial_label = Label.new()
		initial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial_label.add_theme_font_size_override("font_size",24)
		main.add_child(initial_label)

func create_player_panel(parent, index):
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(240,160)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#202c40")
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
	
	var character = Label.new()
	character.text = "Press A to Join"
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
	if not event is InputEventJoypadButton:
		return
	if not event.pressed:
		return
	var device = event.device
	# A controller that has not joined yet
	if not players.has(device):
		if event.button_index == JOY_BUTTON_A:
			join_player(device)
		return
	var player = players[device]
	match event.button_index:
		JOY_BUTTON_DPAD_LEFT:
			if not player["ready"]:
				player["character"] = posmod(
					player["character"] - 1,
					CHARACTERS.size()
				)
		JOY_BUTTON_DPAD_RIGHT:
			if not player["ready"]:
				player["character"] = posmod(
					player["character"] + 1,
					CHARACTERS.size()
				)
		JOY_BUTTON_A:
			player["ready"] = true
		JOY_BUTTON_B:
			if player["ready"]:
				player["ready"] = false
			else:
				remove_player(device)
		JOY_BUTTON_START:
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
		"character": 0,
		"ready": false
	}
	print("controller joined: ", device)
	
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

func update_interface():
	for i in range(MAX_PLAYERS):
		character_labels[i].text = "Press A to join"
		status_labels[i].text = "Not Joined"
		status_labels[i].add_theme_color_override(
			"font_color",
			Color.GRAY,
		)
	for device in players:
		var player = players[device]
		var slot = player["slot"]
		var character = CHARACTERS[player["character"]]
		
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
			status_labels[slot].text = "selecting..."
			status_labels[slot].add_theme_color_override(
				"font_color",
				Color.WHITE,
			)
	if all_players_ready():
		start_label.text = "ALL READY PRESS START"
		start_label.add_theme_color_override(
			"font_color",
			Color.LIME_GREEN
		)
	else:
		start_label.text = "Waiting for players..."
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
		start_label.text = "Finish making the game."
