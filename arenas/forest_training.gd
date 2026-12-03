extends Node2D
## Local training: the arena owns spawn points, blast bounds, reset and pause.

const FIGHTER_SCENE = preload("res://Characters/Cyberpunk/cyberpunk.tscn")
const PLAYER_COLORS = [Color("60a5fa"), Color("f87171"), Color("4ade80"), Color("facc15")]

@export var blast_bounds := Rect2(-160, -300, 1600, 1250)
@export var respawn_delay: float = 0.75
@export var stocks_per_player: int = 3

@onready var fighters_root: Node2D = $Fighters
@onready var dummy: TrainingDummy = $TrainingDummy
@onready var pause_overlay: Control = $HUD/PauseOverlay
@onready var player_stats: VBoxContainer = $HUD/PlayerStats
@onready var dummy_stats: Label = $HUD/DummyStats
@onready var resume_button: Button = $HUD/PauseOverlay/Panel/Buttons/Resume
@onready var knockback_toggle: CheckButton = $HUD/PauseOverlay/Panel/Buttons/Knockback

var fighters: Array[CyberpunkFighter] = []
var _spawn_positions: Dictionary = {}
var _respawn_timers: Dictionary = {}
var _stat_labels: Array[Label] = []
var versus_mode: bool = false
var _stocks: Dictionary = {}
var _match_over: bool = false

func _ready() -> void:
	# Only this coordinator and its UI run during pause, not gameplay actors.
	process_mode = Node.PROCESS_MODE_ALWAYS
	fighters_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	dummy.process_mode = Node.PROCESS_MODE_PAUSABLE
	var selections: Array = GameData.selected_players
	if selections.is_empty():
		selections = [{"device": -1, "player": 1, "character": "Cyberpunk"}]
	for selection: Dictionary in selections:
		if selection.get("character", "Cyberpunk") == "Cyberpunk":
			_spawn_player(selection)
	if fighters.is_empty():
		_spawn_player({"device": -1, "player": 1})
	versus_mode = fighters.size() >=2
	for fighter: CyberpunkFighter in fighters:
		_stocks[fighter] = stocks_per_player
	$HUD/PauseButton.pressed.connect(func(): set_paused(true))
	resume_button.pressed.connect(func(): set_paused(false))
	$HUD/PauseOverlay/Panel/Buttons/Reset.pressed.connect(reset_training)
	$HUD/PauseOverlay/Panel/Buttons/CharacterSelect.pressed.connect(func(): leave_arena("res://player_select.tscn"))
	$HUD/PauseOverlay/Panel/Buttons/MainMenu.pressed.connect(func(): leave_arena("res://main_menu.tscn"))
	knockback_toggle.button_pressed = dummy.knockback_enabled
	knockback_toggle.toggled.connect(_on_knockback_toggled)
	Input.joy_connection_changed.connect(_on_controller_connection_changed)
	_update_hud()

func _spawn_player(selection: Dictionary) -> void:
	var number: int = clampi(int(selection.get("player", fighters.size() + 1)), 1, 4)
	var spawn: Vector2 = get_node("SpawnPoints/Player%d" % number).global_position
	var fighter: CyberpunkFighter = FIGHTER_SCENE.instantiate()
	fighter.name = "Player%d" % number
	fighter.input_device = int(selection.get("device", -1))
	fighter.set_meta("player_number", number)
	fighters_root.add_child(fighter)
	fighter.respawn(spawn)
	fighter.local_input.reset(true)
	fighters.append(fighter)
	_spawn_positions[fighter] = spawn
	fighter.defeated.connect(_on_fighter_defeated.bind(fighter))
	var tag := Label.new()
	tag.text = "P%d" % number
	tag.position = Vector2(-30, -93)
	tag.size = Vector2(60, 20)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_color_override("font_color", PLAYER_COLORS[number - 1])
	tag.add_theme_color_override("font_shadow_color", Color.BLACK)
	tag.add_theme_constant_override("shadow_offset_x", 2)
	tag.add_theme_constant_override("shadow_offset_y", 2)
	fighter.add_child(tag)
	var label := Label.new()
	label.add_theme_color_override("font_color", PLAYER_COLORS[number - 1])
	label.add_theme_font_size_override("font_size", 18)
	player_stats.add_child(label)
	_stat_labels.append(label)

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	for fighter: CyberpunkFighter in fighters:
		if fighter.state != CyberpunkFighter.State.DEFEATED and not blast_bounds.has_point(fighter.global_position):
			fighter.defeat()
		if _respawn_timers.has(fighter):
			_respawn_timers[fighter] -= delta
			if _respawn_timers[fighter] <= 0.0:
				_respawn_timers.erase(fighter)
				fighter.respawn(_spawn_positions[fighter])
	if not blast_bounds.has_point(dummy.global_position):
		dummy.return_to_start(false)
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	var pause_pressed: bool = false
	var reset_pressed: bool = false
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		pause_pressed = key == KEY_ESCAPE
		reset_pressed = key == KEY_TAB
	elif event is InputEventJoypadButton and event.pressed:
		pause_pressed = event.button_index == JOY_BUTTON_START
		reset_pressed = event.button_index == JOY_BUTTON_BACK
		if get_tree().paused and event.button_index == JOY_BUTTON_B:
			pause_pressed = true
	if pause_pressed:
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
	elif reset_pressed and not get_tree().paused:
		reset_training()
		get_viewport().set_input_as_handled()

func set_paused(value: bool) -> void:
	get_tree().paused = value
	pause_overlay.visible = value
	if value:
		resume_button.grab_focus()
	else:
		get_viewport().gui_release_focus()
		for fighter: CyberpunkFighter in fighters:
			fighter.local_input.reset(true)

func reset_training() -> void:
	_respawn_timers.clear()
	for fighter: CyberpunkFighter in fighters:
		fighter.respawn(_spawn_positions[fighter])
		fighter.local_input.reset(true)
	dummy.return_to_start()
	set_paused(false)
	_update_hud()

func leave_arena(scene_path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)

func _on_fighter_defeated(_source: Node, fighter: CyberpunkFighter) -> void:
	if not versus_mode:
		_respawn_timers[fighter] = respawn_delay
		return
	_stocks[fighter] -=1
	if _stocks[fighter] > 0:
		_respawn_timers[fighter] = respawn_delay
	else:
		fighter.visible = false
		_check_for_winner()

func _check_for_winner() -> void:
	if _match_over:
		return
	var alive: Array[CyberpunkFighter] = []
	for fighter: CyberpunkFighter in fighters:
		if _stocks[fighter] > 0:
			alive.append(fighter)
	if alive.size() > 1:
		return
	_match_over = true
	var winner_number: int = 0
	var stocks_left: int = 0
	if alive.size() == 1:
		winner_number = alive[0].get_meta("player_number")
		stocks_left = _stocks[alive[0]]
	GameData.last_result = {"winner": winner_number, "stocks_left": stocks_left}
	get_tree().paused = true
	await get_tree().create_timer(2.0).timeout
	leave_arena("res://win_screen.tscn")

func _on_knockback_toggled(enabled: bool) -> void:
	dummy.knockback_enabled = enabled
	dummy.return_to_start(false)
	_update_hud()

func _on_controller_connection_changed(device: int, connected: bool) -> void:
	if not connected:
		for fighter: CyberpunkFighter in fighters:
			if fighter.input_device == device:
				set_paused(true)
				break

func _update_hud() -> void:
	for i in range(fighters.size()):
		var fighter: CyberpunkFighter = fighters[i]
		var device_name: String = "Keyboard" if fighter.input_device < 0 else "Pad %d" % (fighter.input_device + 1)
		_stat_labels[i].text = "P%d  %s   |   %.0f%%   |   DPS %.1f   |   Total %.0f" % [fighter.get_meta("player_number"), device_name, fighter.damage_percent, fighter.get_dps(), fighter.total_damage_dealt]
	dummy_stats.text = "TRAINING DUMMY\nLast hit %.0f   |   Total %.0f   |   DPS %.1f\nKnockback: %s  (change in pause menu)" % [dummy.last_damage, dummy.total_damage, dummy.get_dps(), "ON" if dummy.knockback_enabled else "OFF"]
