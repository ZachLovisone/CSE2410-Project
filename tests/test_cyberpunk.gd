extends SceneTree
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/test_cyberpunk.gd
## Temporary physics fixtures only; this does not add an arena to the game.

const FIGHTER = preload("res://Characters/Cyberpunk/cyberpunk.tscn")
var actor: CyberpunkFighter
var target: CyberpunkFighter
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func ticks(count: int, command: Dictionary = {}) -> void:
	for i in range(count):
		actor.submit_command(command)
		await physics_frame
		await process_frame

func reset_pair() -> void:
	actor.respawn_invulnerability = 0.0
	target.respawn_invulnerability = 0.0
	actor.respawn(Vector2(0, 0))
	target.respawn(Vector2(500, 0))
	actor.team_id = -1
	target.team_id = -1
	target.use_health = false
	await ticks(4)

func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var floor_body := StaticBody2D.new()
	var floor_collision := CollisionShape2D.new()
	var floor_shape := RectangleShape2D.new()
	floor_shape.size = Vector2(10000, 40)
	floor_collision.shape = floor_shape
	floor_body.position = Vector2(0, 20)
	floor_body.add_child(floor_collision)
	world.add_child(floor_body)
	actor = FIGHTER.instantiate()
	target = FIGHTER.instantiate()
	actor.local_input_enabled = false
	target.local_input_enabled = false
	world.add_child(actor)
	world.add_child(target)
	target.set_physics_process(false)
	await reset_pair()
	check(actor.is_on_floor(), "lands on a layer-1 floor")
	check(actor.sprite.sprite_frames.get_animation_names().size() == 7, "all seven supplied animations loaded")
	await ticks(12, {"move": 1.0})
	check(actor.position.x > 20 and actor.sprite.animation == &"move_right", "right movement and animation")
	await ticks(22, {"move": -1.0})
	check(actor.velocity.x < -200 and actor.sprite.animation == &"move_left" and not actor.sprite.flip_h, "left animation is not double-flipped")
	await reset_pair()
	await ticks(1, {"jump": true})
	check(actor.velocity.y < -400, "ground jump")
	await ticks(8)
	await ticks(1, {"jump": true})
	check(actor.velocity.y < -400, "double jump")
	await ticks(8)
	var before_third: float = actor.velocity.y
	await ticks(1, {"jump": true})
	check(actor.velocity.y > before_third, "third jump rejected")
	await ticks(1, {"jump_released": true})
	check(actor.velocity.y >= -actor.jump_speed * 0.45, "short-hop release limits rise")
	await reset_pair()
	await ticks(20, {"crouch": true})
	check(actor.body_shape.shape.size.y == 46 and actor.sprite.frame == 2, "crouch shrinks collision and holds low pose")
	var ceiling := StaticBody2D.new()
	var ceiling_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(80, 10)
	ceiling_shape.shape = rectangle
	ceiling.add_child(ceiling_shape)
	ceiling.position = Vector2(0, -60)
	world.add_child(ceiling)
	await ticks(3)
	check(actor.body_shape.shape.size.y == 46, "cannot stand inside low ceiling")
	ceiling.queue_free()
	await ticks(3)
	check(actor.body_shape.shape.size.y == 68, "stands after ceiling clears")
	check(target.body_shape.shape.size.y == 68, "crouch does not mutate another instance's shape")
	await reset_pair()
	target.position = Vector2(45, 0)
	await ticks(2)
	await ticks(1, {"light": true})
	await ticks(9)
	check(target.damage_percent == 0, "light startup does not deal damage")
	await ticks(18)
	check(target.damage_percent == 8, "light attack hits exactly once across active frames")
	check(target.velocity.x > 0 and target.velocity.y < 0 and target.state == CyberpunkFighter.State.HITSTUN, "hit applies directional knockback and hitstun")
	check(is_equal_approx(actor.get_dps(), 1.6), "DPS uses actual outgoing damage over five seconds")
	await ticks(12)
	await ticks(1, {"heavy": true})
	await ticks(52)
	check(target.damage_percent == 22, "heavy attack deals fourteen damage once")
	await ticks(310)
	check(is_zero_approx(actor.get_dps()), "DPS decays to zero without further damage")
	await reset_pair()
	target.position = Vector2(-45, 0)
	await ticks(1, {"move": -1.0, "light": true})
	await ticks(30)
	check(target.damage_percent == 8 and target.velocity.x < 0, "attack hitbox and knockback mirror left")
	await reset_pair()
	actor.team_id = 2
	target.team_id = 2
	target.position = Vector2(45, 0)
	await ticks(2)
	await ticks(1, {"light": true})
	await ticks(35)
	check(target.damage_percent == 0 and actor.total_damage_dealt == 0, "teammates reject damage and DPS credit")
	await reset_pair()
	await ticks(1, {"dodge": true})
	var rejected: float = actor.receive_hit(target.light_attack, -1, target)
	check(rejected == 0 and actor.state == CyberpunkFighter.State.DODGE, "dodge starts with invulnerability")
	await ticks(12)
	var accepted: float = actor.receive_hit(target.light_attack, -1, target)
	check(accepted == 8, "dodge recovery is vulnerable")
	await reset_pair()
	target.respawn_invulnerability = 0.3
	target.respawn(Vector2(45, 0))
	target.set_physics_process(true)
	await ticks(1, {"light": true})
	await ticks(25)
	check(target.damage_percent == 8, "active swing can connect after overlapping invulnerability expires")
	target.set_physics_process(false)
	await reset_pair()
	await ticks(1, {"light": true})
	await ticks(4)
	actor.receive_hit(target.heavy_attack, -1, target)
	check(actor.state == CyberpunkFighter.State.HITSTUN, "incoming hit interrupts attack startup")
	await reset_pair()
	target.use_health = true
	target.health = 5
	target.position = Vector2(45, 0)
	await ticks(2)
	await ticks(1, {"light": true})
	await ticks(30)
	check(target.state == CyberpunkFighter.State.DEFEATED and target.health == 0, "optional health mode defeats at zero HP")
	check(actor.total_damage_dealt == 5, "overkill does not inflate DPS")
	target.respawn_invulnerability = 1.0
	target.respawn(Vector2(500, 0))
	check(target.state == CyberpunkFighter.State.IDLE and target.damage_percent == 0 and target.health == 100, "respawn resets combat state")
	check(target.receive_hit(actor.light_attack, 1, actor) == 0, "respawn grants temporary invulnerability")
	print("Cyberpunk tests complete: ", failures, " failures")
	world.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
