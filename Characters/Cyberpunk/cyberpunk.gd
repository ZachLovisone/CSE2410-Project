class_name CyberpunkFighter
extends CharacterBody2D
## Reusable fighter. The arena owns spawning, ring-outs, stocks and match rules.

signal damaged(amount: float, total_damage: float, source: Node)
signal damage_dealt(amount: float, target: Node)
signal defeated(source: Node)
signal attack_started(animation: StringName)

enum State { IDLE, RUN, JUMP, FALL, CROUCH, ATTACK, DODGE, HITSTUN, DEFEATED }

@export_group("Player")
@export var local_input_enabled: bool = true
@export_range(-1, 15) var input_device: int = -1
## -1 means free-for-all. Matching nonnegative teams cannot damage each other.
@export var team_id: int = -1
@export var show_stats: bool = false
@export var show_hitbox: bool = false

@export_group("Movement")
@export var run_speed: float = 280.0
@export var ground_acceleration: float = 2400.0
@export var air_acceleration: float = 1400.0
@export var gravity: float = 1500.0
@export var terminal_speed: float = 1000.0
@export var jump_speed: float = 540.0
@export_range(1, 4) var max_jumps: int = 2
@export var coyote_time: float = 0.1
@export var input_buffer_time: float = 0.15

@export_group("Combat")
@export var light_attack: CyberpunkAttackData
@export var heavy_attack: CyberpunkAttackData
## Off by default: platform-fighter damage builds until the arena calls defeat().
@export var use_health: bool = false
@export var max_health: float = 100.0
@export var dodge_speed: float = 420.0
@export var dodge_duration: float = 0.28
@export var dodge_invulnerability: float = 0.16
@export var dodge_cooldown: float = 0.9
@export var respawn_invulnerability: float = 1.0
@export_range(0.1, 10.0) var dps_window: float = 5.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var body_shape: CollisionShape2D = $BodyShape
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var local_input: Node = $LocalInput
@onready var stats: Label = $Stats

var state: State = State.IDLE
var facing: int = 1
var damage_percent: float = 0.0
var health: float = 100.0
var total_damage_dealt: float = 0.0
var _clock: float = 0.0
var _damage_samples: Array[Vector2] = []
var _command: Dictionary = {}
var _jumps_used: int = 0
var _coyote_left: float = 0.0
var _jump_buffer: float = 0.0
var _attack_buffer: float = 0.0
var _buffered_attack: CyberpunkAttackData
var _attack: CyberpunkAttackData
var _attack_elapsed: float = 0.0
var _hit_targets: Dictionary = {}
var _hitstun_left: float = 0.0
var _invulnerability_left: float = 0.0
var _dodge_left: float = 0.0
var _dodge_cooldown_left: float = 0.0
var _air_dodge_used: bool = false
var _crouched: bool = false
var _standing_shape: RectangleShape2D = RectangleShape2D.new()
var _attack_shape: RectangleShape2D = RectangleShape2D.new()

func _ready() -> void:
	# Each instance needs its own shapes when crouching.
	body_shape.shape = body_shape.shape.duplicate()
	hurt_shape.shape = hurt_shape.shape.duplicate()
	_standing_shape.size = Vector2(30.0, 67.0)
	health = max_health
	sprite.play(&"idle")
	stats.visible = show_stats

## Supply one command per physics tick with local_input_enabled disabled.
## Missing commands are neutral, so disconnected input cannot stick indefinitely.
func submit_command(command: Dictionary) -> void:
	_command = command.duplicate()

func _physics_process(delta: float) -> void:
	var command: Dictionary = local_input.sample(input_device) if local_input_enabled else _command
	_command = {}
	_clock += delta
	_tick_timers(delta)
	if state == State.DEFEATED:
		_update_visuals()
		return
	if is_on_floor():
		_jumps_used = 0
		_coyote_left = coyote_time
		_air_dodge_used = false
	else:
		_coyote_left = maxf(0.0, _coyote_left - delta)
		if _coyote_left <= 0.0 and _jumps_used == 0:
			_jumps_used = 1 # Walking off an edge spends the ground jump.

	_buffer_inputs(command)
	var axis: float = clampf(float(command.get("move", 0.0)), -1.0, 1.0)
	if _hitstun_left > 0.0:
		state = State.HITSTUN
		velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)
	elif _dodge_left > 0.0:
		state = State.DODGE
	elif _attack != null:
		state = State.ATTACK
		velocity.x = move_toward(velocity.x, 0.0, ground_acceleration * 0.5 * delta)
	else:
		_update_crouch(bool(command.get("crouch", false)) and is_on_floor())
		if absf(axis) > 0.01:
			facing = 1 if axis > 0.0 else -1
		var speed: float = run_speed * (0.3 if _crouched else 1.0)
		var acceleration: float = ground_acceleration if is_on_floor() else air_acceleration
		velocity.x = move_toward(velocity.x, axis * speed, acceleration * delta)
		if _jump_buffer > 0.0 and _jumps_used < max_jumps and not _crouched:
			velocity.y = -jump_speed
			_jumps_used += 1
			_coyote_left = 0.0
			_jump_buffer = 0.0
			_play_from_start(&"jump")
		if bool(command.get("dodge", false)) and _can_dodge() and not _crouched:
			_start_dodge()
		elif _attack_buffer > 0.0 and _buffered_attack != null and not _crouched:
			_start_attack(_buffered_attack)
		else:
			state = State.CROUCH if _crouched else (State.RUN if absf(velocity.x) > 10.0 else State.IDLE)

	if bool(command.get("jump_released", false)) and velocity.y < -jump_speed * 0.45 and _hitstun_left <= 0.0:
		velocity.y = -jump_speed * 0.45
	if state != State.DODGE:
		velocity.y = minf(velocity.y + gravity * delta, terminal_speed)
	move_and_slide()
	if _attack != null:
		_advance_attack(delta)
	if not is_on_floor() and state in [State.IDLE, State.RUN, State.CROUCH]:
		state = State.JUMP if velocity.y < 0.0 else State.FALL
	_update_visuals()

func _tick_timers(delta: float) -> void:
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_attack_buffer = maxf(0.0, _attack_buffer - delta)
	_hitstun_left = maxf(0.0, _hitstun_left - delta)
	_invulnerability_left = maxf(0.0, _invulnerability_left - delta)
	_dodge_left = maxf(0.0, _dodge_left - delta)
	_dodge_cooldown_left = maxf(0.0, _dodge_cooldown_left - delta)
	while not _damage_samples.is_empty() and _damage_samples[0].x <= _clock - dps_window:
		_damage_samples.pop_front()

func _buffer_inputs(command: Dictionary) -> void:
	if command.get("jump", false):
		_jump_buffer = input_buffer_time
	if command.get("heavy", false):
		_buffered_attack = heavy_attack
		_attack_buffer = input_buffer_time
	elif command.get("light", false):
		_buffered_attack = light_attack
		_attack_buffer = input_buffer_time

func _update_crouch(wanted: bool) -> void:
	if _crouched and not wanted:
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = _standing_shape
		query.transform = Transform2D(0.0, global_position + Vector2(0.0, -34.5))
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		wanted = not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
	_crouched = wanted
	var height: float = 46.0 if _crouched else 68.0
	(body_shape.shape as RectangleShape2D).size.y = height
	(hurt_shape.shape as RectangleShape2D).size.y = height
	body_shape.position.y = -height * 0.5
	hurt_shape.position.y = -height * 0.5

func _can_dodge() -> bool:
	return _dodge_cooldown_left <= 0.0 and (is_on_floor() or not _air_dodge_used)

func _start_dodge() -> void:
	state = State.DODGE
	_dodge_left = dodge_duration
	_dodge_cooldown_left = dodge_cooldown
	_invulnerability_left = minf(dodge_invulnerability, dodge_duration)
	_air_dodge_used = not is_on_floor()
	velocity = Vector2(facing * dodge_speed, 0.0)

func _start_attack(attack: CyberpunkAttackData) -> void:
	_attack = attack
	_attack_elapsed = 0.0
	_attack_buffer = 0.0
	_hit_targets.clear()
	state = State.ATTACK
	_attack_shape.size = attack.hitbox_size
	_play_from_start(attack.animation)
	sprite.pause() # Gameplay and attack frames share the physics clock.
	attack_started.emit(attack.animation)

func _advance_attack(delta: float) -> void:
	var previous_time: float = _attack_elapsed
	_attack_elapsed += delta
	# Intersect the time interval, so a low physics rate cannot skip active frames.
	if _attack_elapsed > _attack.active_start and previous_time < _attack.active_end:
		_apply_attack_hits()
	var frame_count: int = sprite.sprite_frames.get_frame_count(_attack.animation)
	sprite.frame = mini(int(_attack_elapsed / maxf(_attack.duration, 0.01) * frame_count), frame_count - 1)
	if _attack_elapsed >= _attack.duration:
		_attack = null
		state = State.IDLE

func _apply_attack_hits() -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _attack_shape
	query.transform = Transform2D(0.0, global_position + Vector2(_attack.hitbox_offset.x * facing, _attack.hitbox_offset.y))
	query.collision_mask = 4 # Layer 3: fighter hurtboxes.
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.exclude = [hurtbox.get_rid()]
	for result: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var target: Node = (result["collider"] as Area2D).get_parent()
		if target == self or not target.has_method("receive_hit"):
			continue
		var target_id: int = target.get_instance_id()
		if _hit_targets.has(target_id):
			continue
		# An invulnerable overlap must not consume the hit: recovery can be punished.
		if target.has_method("can_receive_hit") and not target.can_receive_hit(self):
			continue
		_hit_targets[target_id] = true # At most one hit per target per swing.
		var applied: float = target.receive_hit(_attack, facing, self)
		if applied > 0.0:
			total_damage_dealt += applied
			_damage_samples.append(Vector2(_clock, applied))
			damage_dealt.emit(applied, target)

func can_receive_hit(source: Node) -> bool:
	if state == State.DEFEATED or _invulnerability_left > 0.0 or source == self:
		return false
	if source is CyberpunkFighter and team_id >= 0 and source.team_id == team_id:
		return false
	return true

## Returns actual damage for DPS; zero means no damage was dealt.
func receive_hit(attack: CyberpunkAttackData, direction: int, source: Node) -> float:
	if not can_receive_hit(source):
		return 0.0
	var amount: float = minf(attack.damage, health) if use_health else attack.damage
	damage_percent += amount
	health = maxf(0.0, health - amount)
	_attack = null
	_attack_buffer = 0.0
	_jump_buffer = 0.0
	_dodge_left = 0.0
	_hitstun_left = attack.hitstun
	var scale_factor: float = 1.0 + damage_percent * attack.damage_scaling
	velocity = Vector2(attack.knockback.x * direction, attack.knockback.y) * scale_factor
	state = State.HITSTUN
	damaged.emit(amount, damage_percent, source)
	if use_health and health <= 0.0:
		defeat(source)
	return amount

## Call from the arena's blast zones; stocks and respawn timing belong to the arena.
func defeat(source: Node = null) -> void:
	if state == State.DEFEATED:
		return
	state = State.DEFEATED
	_attack = null
	velocity = Vector2.ZERO
	defeated.emit(source)

func respawn(at_position: Vector2) -> void:
	global_position = at_position
	velocity = Vector2.ZERO
	state = State.IDLE
	facing = 1
	damage_percent = 0.0
	health = max_health
	_attack = null
	_buffered_attack = null
	_hit_targets.clear()
	_command.clear()
	_jump_buffer = 0.0
	_attack_buffer = 0.0
	_hitstun_left = 0.0
	_dodge_left = 0.0
	_dodge_cooldown_left = 0.0
	_air_dodge_used = false
	_jumps_used = 0
	_coyote_left = 0.0
	_invulnerability_left = respawn_invulnerability
	_crouched = false
	_update_crouch(false)
	local_input.reset()
	reset_damage_stats()
	_play_from_start(&"idle")

func get_dps() -> float:
	var damage_in_window: float = 0.0
	for sample: Vector2 in _damage_samples:
		damage_in_window += sample.y
	return damage_in_window / maxf(dps_window, 0.1)

func reset_damage_stats() -> void:
	_damage_samples.clear()
	total_damage_dealt = 0.0

func _play_from_start(animation: StringName) -> void:
	sprite.stop()
	sprite.play(animation)

func _update_visuals() -> void:
	var animation: StringName = &"idle"
	match state:
		State.RUN, State.DODGE:
			animation = &"move_left" if facing < 0 else &"move_right"
		State.JUMP, State.FALL:
			animation = &"jump"
		State.CROUCH:
			animation = &"crouch"
		State.ATTACK:
			animation = _attack.animation if _attack != null else &"idle"
	sprite.flip_h = facing < 0 and animation not in [&"move_left", &"move_right"]
	if sprite.animation != animation:
		sprite.play(animation)
	if state == State.CROUCH and sprite.frame >= 2:
		sprite.frame = 2
		sprite.pause() # Hold the low pose rather than stand up while down is held.
	elif state == State.HITSTUN:
		sprite.pause()
	elif state == State.DEFEATED:
		sprite.pause()
	elif state != State.ATTACK and state != State.CROUCH and not sprite.is_playing():
		if animation not in [&"jump"]:
			sprite.play(animation)
	sprite.modulate = Color.WHITE
	if state == State.HITSTUN:
		sprite.modulate = Color(1.0, 0.4, 0.4)
	elif state == State.DEFEATED:
		sprite.modulate = Color(0.5, 0.5, 0.5, 0.35)
	elif _invulnerability_left > 0.0:
		sprite.modulate = Color(0.5, 0.9, 1.0, 0.55)
	stats.visible = show_stats
	if show_stats:
		stats.text = "%.0f%%  |  DPS %.1f" % [damage_percent, get_dps()]
		if use_health:
			stats.text += "\nHP %.0f / %.0f" % [health, max_health]
	queue_redraw()

func _draw() -> void:
	if show_hitbox and _attack != null and _attack_elapsed >= _attack.active_start and _attack_elapsed < _attack.active_end:
		var center := Vector2(_attack.hitbox_offset.x * facing, _attack.hitbox_offset.y)
		draw_rect(Rect2(center - _attack.hitbox_size * 0.5, _attack.hitbox_size), Color(1.0, 0.2, 0.3, 0.3))
