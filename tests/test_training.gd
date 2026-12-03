extends SceneTree
## End-to-end local input, menus, arena and dummy regression checks.
## godot --headless --path . --fixed-fps 60 --script res://tests/test_training.gd
## Omit --headless and add -- --capture to save rendered previews in TEMP.

var failures: int = 0
var checks: int = 0
var capture: bool = false

func _initialize() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func ticks(count: int = 2) -> void:
	for i in range(count):
		await physics_frame
		await process_frame

func key_event(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)

func press_key(key: Key) -> void:
	key_event(key, true)
	await ticks()
	key_event(key, false)
	await ticks()

func pad_event(button: JoyButton, pressed: bool, device: int = 0) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)

func press_pad(button: JoyButton, device: int = 0) -> void:
	pad_event(button, true, device)
	await ticks()
	pad_event(button, false, device)
	await ticks()

func pad_axis(axis: JoyAxis, value: float, device: int = 0) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)

func screenshot(filename: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	var path: String = OS.get_environment("TEMP").path_join(filename)
	root.get_texture().get_image().save_png(path)
	print("Preview: ", path)

func run_tests() -> void:
	change_scene_to_file("res://main_menu.tscn")
	await ticks(4)
	await verify_solo_training()
	check(root.gui_get_focus_owner() == current_scene.get_node("VBoxContainer/SoloTrainingButton"), "main menu starts with Solo Training focused")
	await press_key(KEY_S)
	check(root.gui_get_focus_owner().name == "PlayButton", "character select remains available below solo training")
	await press_key(KEY_S)
	check(root.gui_get_focus_owner().name == "OptionsButton", "S navigates main menu")
	await press_key(KEY_ENTER)
	check(current_scene.scene_file_path == "res://options_menu.tscn", "Enter opens options")
	var slider: HSlider = current_scene.get_node("ColorRect/VBoxContainer/VolumeBar")
	var volume_before: float = slider.value
	await press_key(KEY_A)
	check(slider.value < volume_before, "A adjusts options slider")
	await press_key(KEY_D)
	await press_key(KEY_ESCAPE)
	check(current_scene.scene_file_path == "res://main_menu.tscn", "Escape returns from options")
	await press_key(KEY_S)
	await press_key(KEY_ENTER)
	check(current_scene.scene_file_path == "res://player_select.tscn", "keyboard opens character select")
	await press_key(KEY_SPACE)
	check(current_scene.players.has(-1) and current_scene.players[-1]["character"] == 4, "keyboard joins with Cyberpunk selected")
	await press_key(KEY_A)
	await press_key(KEY_SPACE)
	check(not current_scene.players[-1]["ready"], "unfinished roster heroes cannot start as the wrong character")
	await press_key(KEY_D)
	await press_key(KEY_SPACE)
	check(current_scene.players[-1]["ready"], "Space readies keyboard player")
	await press_pad(JOY_BUTTON_A)
	check(current_scene.players.has(0) and current_scene.players.size() == 2, "controller joins alongside keyboard")
	pad_axis(JOY_AXIS_LEFT_X, -0.9)
	await ticks()
	check(current_scene.players[0]["character"] == 3, "controller stick changes roster selection")
	pad_axis(JOY_AXIS_LEFT_X, 0.0)
	await ticks()
	await press_pad(JOY_BUTTON_DPAD_RIGHT)
	await press_pad(JOY_BUTTON_A)
	check(current_scene.all_players_ready(), "controller D-pad and A ready the second player")
	await screenshot("cyberpunk_character_select.png")
	await press_key(KEY_ENTER)
	check(current_scene.scene_file_path == "res://arenas/forest_training.tscn", "Enter starts the actual arena")
	var arena = current_scene
	check(arena.fighters.size() == 2, "both selected players spawn")
	var keyboard: CyberpunkFighter = arena.fighters[0]
	var controller: CyberpunkFighter = arena.fighters[1]
	check(keyboard.input_device == -1 and controller.input_device == 0, "spawn preserves distinct input devices")
	await ticks(20)
	check(keyboard.is_on_floor() and controller.is_on_floor(), "fighters land on main platform")
	await screenshot("cyberpunk_training_arena.png")
	var start_x: float = keyboard.position.x
	var controller_x: float = controller.position.x
	key_event(KEY_D, true)
	await ticks(14)
	key_event(KEY_D, false)
	check(keyboard.position.x > start_x + 30, "D moves keyboard fighter")
	check(is_equal_approx(controller.position.x, controller_x), "keyboard movement does not control the gamepad fighter")
	pad_axis(JOY_AXIS_LEFT_X, -1.0)
	await ticks(14)
	pad_axis(JOY_AXIS_LEFT_X, 0.0)
	check(controller.position.x < controller_x - 30, "controller stick moves its own fighter")
	await press_key(KEY_TAB)
	await ticks(15)
	key_event(KEY_SPACE, true)
	await ticks(2)
	check(keyboard.velocity.y < -400, "Space jumps during gameplay")
	key_event(KEY_SPACE, false)
	await ticks(3)
	key_event(KEY_W, true)
	await ticks(2)
	check(keyboard.velocity.y < -400, "W can trigger the air jump")
	key_event(KEY_W, false)
	await press_key(KEY_TAB)
	await ticks(15)
	pad_event(JOY_BUTTON_A, true)
	await ticks(2)
	check(controller.velocity.y < -400, "controller A jumps")
	pad_event(JOY_BUTTON_A, false)
	await press_key(KEY_TAB)
	await ticks(15)
	key_event(KEY_S, true)
	await ticks(3)
	check(keyboard.state == CyberpunkFighter.State.CROUCH, "S crouches")
	key_event(KEY_S, false)
	await ticks(3)
	pad_event(JOY_BUTTON_DPAD_DOWN, true)
	await ticks(3)
	check(controller.state == CyberpunkFighter.State.CROUCH, "controller down crouches")
	pad_event(JOY_BUTTON_DPAD_DOWN, false)
	await ticks(3)
	key_event(KEY_SHIFT, true)
	await ticks(2)
	check(keyboard.state == CyberpunkFighter.State.DODGE, "Shift dodges")
	key_event(KEY_SHIFT, false)
	pad_event(JOY_BUTTON_B, true)
	await ticks(2)
	check(controller.state == CyberpunkFighter.State.DODGE, "controller B dodges without leaving gameplay")
	pad_event(JOY_BUTTON_B, false)
	await press_key(KEY_ESCAPE)
	check(paused and arena.pause_overlay.visible, "Escape opens pause")
	var paused_position: Vector2 = keyboard.position
	await ticks(20)
	check(keyboard.position == paused_position, "physics stops while pause UI remains responsive")
	await press_key(KEY_S)
	await press_key(KEY_S)
	check(root.gui_get_focus_owner().name == "Knockback", "WASD navigates pause controls")
	await press_key(KEY_ENTER)
	check(not arena.dummy.knockback_enabled, "keyboard toggles dummy knockback")
	await screenshot("cyberpunk_training_pause.png")
	await press_key(KEY_ESCAPE)
	check(not paused, "Escape resumes")
	await press_key(KEY_TAB)
	await ticks(15)
	keyboard.respawn(Vector2(715, 500))
	controller.respawn(Vector2(1000, 500))
	await ticks(3)
	key_event(KEY_R, true)
	await ticks(50)
	check(arena.dummy.hit_count == 1 and arena.dummy.total_damage == 8, "R attacks dummy once even when held")
	check(is_equal_approx(keyboard.get_dps(), 1.6) and is_equal_approx(arena.dummy.get_dps(), 1.6), "fighter and dummy report real five-second DPS")
	key_event(KEY_R, false)
	await ticks(3)
	await press_key(KEY_F)
	await ticks(50)
	check(arena.dummy.total_damage == 22, "F uses the heavy attack")
	keyboard.respawn(Vector2(400, 500))
	controller.respawn(Vector2(715, 500))
	await ticks(3)
	await press_pad(JOY_BUTTON_X)
	await ticks(40)
	check(arena.dummy.total_damage == 30, "controller X attacks the same dummy")
	await press_pad(JOY_BUTTON_Y)
	await ticks(52)
	check(arena.dummy.total_damage == 44, "controller Y uses heavy attack")
	await press_pad(JOY_BUTTON_START)
	check(paused, "controller Start pauses")
	await press_pad(JOY_BUTTON_B)
	check(not paused, "controller B resumes from pause")
	await press_pad(JOY_BUTTON_BACK)
	check(arena.dummy.total_damage == 0 and keyboard.damage_percent == 0, "controller Back resets training")
	await ticks(20)
	keyboard.local_input_enabled = false
	keyboard.respawn(Vector2(355, 500))
	await ticks(4)
	keyboard.submit_command({"jump": true})
	await ticks(8)
	keyboard.submit_command({"jump": true})
	await ticks(90)
	check(keyboard.is_on_floor() and absf(keyboard.position.y - 355) < 1.0, "double jump passes through and lands on upper platform")
	keyboard.position = Vector2(1500, 500)
	await ticks(60)
	check(keyboard.state != CyberpunkFighter.State.DEFEATED and keyboard.position.distance_to(Vector2(500, 500)) < 3.0, "blast bounds automatically respawn fallen fighter")
	keyboard.local_input_enabled = true
	arena.dummy.knockback_enabled = true
	arena.dummy.receive_hit(keyboard.heavy_attack, 1, keyboard)
	await ticks(15)
	check(arena.dummy.position.distance_to(arena.dummy.home_position) > 20, "dummy receives visible knockback")
	await ticks(160)
	check(arena.dummy.position.distance_to(arena.dummy.home_position) < 2 and arena.dummy.total_damage == 14, "dummy returns automatically and retains session stats")
	await press_key(KEY_TAB)
	check(arena.dummy.total_damage == 0 and controller.total_damage_dealt == 0, "Tab resets dummy and player stats")
	arena.set_paused(true)
	arena.leave_arena("res://main_menu.tscn")
	await ticks(3)
	check(not paused and current_scene.scene_file_path == "res://main_menu.tscn", "leaving paused arena unpauses the menus")
	print("Training tests: ", checks, " checks, ", failures, " failures")
	current_scene.queue_free()
	await process_frame
	quit(1 if failures else 0)

func verify_solo_training() -> void:
	await screenshot("rivals_main_menu.png")
	# A previous local session must not cause extra fighters in Solo Training.
	root.get_node("GameData").selected_players = [
		{"device": 0, "player": 1, "character": "Cyberpunk"},
		{"device": 1, "player": 2, "character": "Cyberpunk"},
	]
	await press_key(KEY_ENTER)
	check(current_scene.scene_file_path == "res://arenas/forest_training.tscn", "solo menu button launches training without a lobby")
	check(current_scene.fighters.size() == 1 and current_scene.fighters[0].input_device == -1, "solo keyboard launch replaces stale multiplayer selections")
	check(current_scene.dummy is TrainingDummy, "single player training includes the dummy")
	current_scene.leave_arena("res://main_menu.tscn")
	await ticks(3)
	await press_pad(JOY_BUTTON_A, 2)
	if current_scene.scene_file_path != "res://arenas/forest_training.tscn":
		check(false, "controller A activates Solo Training")
		return
	check(current_scene.fighters.size() == 1 and current_scene.fighters[0].input_device == 2, "solo controller launch uses only the activating controller")
	current_scene.leave_arena("res://main_menu.tscn")
	await ticks(3)
	await press_key(KEY_S)
	await press_key(KEY_ENTER)
	await press_key(KEY_SPACE)
	await press_key(KEY_SPACE)
	check(current_scene.players.size() == 1 and current_scene.all_players_ready(), "character select also permits exactly one ready player")
	await screenshot("rivals_solo_selection.png")
	await press_key(KEY_SPACE)
	check(current_scene.scene_file_path == "res://arenas/forest_training.tscn" and current_scene.fighters.size() == 1, "single player can start from character select")
	current_scene.leave_arena("res://main_menu.tscn")
	await ticks(3)
