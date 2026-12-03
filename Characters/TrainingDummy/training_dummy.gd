class_name TrainingDummy
extends CharacterBody2D
## An endless practice target using the fighter's existing hit interface.

signal hit_received(amount: float, source: Node)

@export var knockback_enabled: bool = true
@export var return_delay: float = 2.5
@export var gravity: float = 1500.0
@export var dps_window: float = 5.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var readout: Label = $Readout

var damage_percent: float = 0.0
var total_damage: float = 0.0
var last_damage: float = 0.0
var hit_count: int = 0
var home_position: Vector2
var _clock: float = 0.0
var _since_hit: float = 0.0
var _return_pending: bool = false
var _flash_left: float = 0.0
var _hit_direction: int = 1
var _samples: Array[Vector2] = []

func _ready() -> void:
	home_position = global_position

func _physics_process(delta: float) -> void:
	_clock += delta
	_since_hit += delta
	_flash_left = maxf(0.0, _flash_left - delta)
	while not _samples.is_empty() and _samples[0].x <= _clock - dps_window:
		_samples.pop_front()
	if knockback_enabled:
		velocity.y = minf(velocity.y + gravity * delta, 1000.0)
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		move_and_slide()
	if _return_pending and _since_hit >= return_delay:
		return_to_start(false)
	sprite.modulate = Color(1.0, 0.55, 0.45) if _flash_left > 0.0 else Color.WHITE
	sprite.rotation = _hit_direction * _flash_left * 0.4
	readout.text = "DUMMY  %.0f%%\n%d hits" % [damage_percent, hit_count]

func can_receive_hit(_source: Node) -> bool:
	return true

func receive_hit(attack: CyberpunkAttackData, direction: int, source: Node) -> float:
	damage_percent += attack.damage
	total_damage += attack.damage
	last_damage = attack.damage
	hit_count += 1
	_since_hit = 0.0
	_return_pending = true
	_flash_left = 0.18
	_hit_direction = direction
	_samples.append(Vector2(_clock, attack.damage))
	if knockback_enabled:
		var strength: float = 1.0 + damage_percent * attack.damage_scaling
		velocity = Vector2(attack.knockback.x * direction, attack.knockback.y) * strength
	hit_received.emit(attack.damage, source)
	return attack.damage

func get_dps() -> float:
	var amount: float = 0.0
	for sample: Vector2 in _samples:
		amount += sample.y
	return amount / maxf(dps_window, 0.1)

func return_to_start(clear_stats: bool = true) -> void:
	global_position = home_position
	velocity = Vector2.ZERO
	_return_pending = false
	_flash_left = 0.0
	sprite.rotation = 0.0
	if clear_stats:
		damage_percent = 0.0
		total_damage = 0.0
		last_damage = 0.0
		hit_count = 0
		_samples.clear()
