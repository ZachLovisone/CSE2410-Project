class_name CyberpunkAttackData
extends Resource
## One attack's animation, timing, damage and hitbox. Times are in seconds.

@export var animation: StringName = &"attack_1"
@export_range(0.01, 3.0) var duration: float = 0.6
@export_range(0.0, 3.0) var active_start: float = 0.2
@export_range(0.0, 3.0) var active_end: float = 0.4
@export_range(0.0, 100.0) var damage: float = 8.0
@export var knockback: Vector2 = Vector2(250.0, -210.0)
@export_range(0.0, 0.1) var damage_scaling: float = 0.012
@export_range(0.0, 2.0) var hitstun: float = 0.22
@export var hitbox_size: Vector2 = Vector2(64.0, 54.0)
@export var hitbox_offset: Vector2 = Vector2(28.0, -40.0)
