CYBERPUNK CHARACTER — GODOT 4

Start with res://Characters/Cyberpunk/cyberpunk.tscn.
This is the reusable character. A playable local training arena now lives at
res://arenas/forest_training.tscn and is connected to the character-select menu.
Press F5 and activate Solo Training with Enter/Space or controller A to play
alone immediately. Character Select / Local Play still supports joining,
readying and starting with either one player or multiple local players.
See res://arenas/README.txt for arena and training-dummy setup details.

SCENE AND SCRIPTS

Cyberpunk (CharacterBody2D)             cyberpunk.gd
  AnimatedSprite2D                    animations.tres
  BodyShape (CollisionShape2D)         movement collision
  Hurtbox (Area2D)
    CollisionShape2D                  damage receiver
  LocalInput (Node)                   local_input.gd
  Stats (Label)                       optional overhead damage/DPS/HP readout

Everything above is already configured in the scene. Attack hitboxes are shape
queries performed only during active frames, not permanent Area2D children.
Enable Show Hitbox on the root to see the active hit rectangle while playing.
Attack_data.gd is a Resource script used by light_attack.tres/heavy_attack.tres;
it does not attach to a node. Animations use the pack's matching transparent PNG
sheets with the GIF frame durations. No GIF conversion or replacement art is used.

PLACE IN YOUR ARENA

1. Drag cyberpunk.tscn from FileSystem into your Node2D arena. Its origin is at
   its feet. Keep the root and its parents at scale (1, 1), rotation 0: hitboxes,
   standing clearance and movement use world pixel units. The visual sprite
   is already scaled to 0.65, with an approximately 72-pixel-tall idle character.
2. Add your own StaticBody2D/CollisionShape2D floor on physics layer 1.
   Layer 2 is fighter bodies; layer 3 is hurtboxes. Fighters collide with the
   world, not with one another. Keep hurtboxes monitorable (the default).
3. On the character root, Input Device -1 uses keyboard. For controllers use
   the actual Godot device ID (normally 0, 1, 2...). Give each local player a
   different device. Disable Local Input Enabled for a passive test target,
   AI or a character controlled by submitted commands.
4. Enable Show Stats to see damage percent and outgoing DPS. Duplicate the
   scene instance, disable its Local Input Enabled, and place it within reach
   to test combat. It still falls, receives hits and gets knocked back.
5. Team ID -1 is free-for-all. Matching nonnegative Team IDs block friendly fire.
6. By default, percentage increases knockback and does not kill at 100%.
   Enable Use Health for an HP mode; Max Health defaults to 100.

KEYBOARD

A/D or left/right arrows: move
W / Space / up arrow: jump; press again for double jump; release early for short hop
S or down arrow: crouch on the ground (reduced movement speed and collision)
R: light attack (J / Z remain supported)
F: heavy attack (K / X remain supported)
Shift: horizontal dodge in the facing direction
In the training arena: Tab resets; Escape opens/closes pause.

CONTROLLER (standard Godot/Xbox button names)

Left stick or d-pad: move/crouch
A or d-pad up: jump
X: light attack
Y: heavy attack
B: dodge
In the training arena: Back resets; Start pauses; B also resumes while paused.

Gameplay mappings are isolated in local_input.gd. GameData.gd adds WASD to
Godot's built-in GUI navigation, preserving arrows and controller bindings.
Each controller is sampled by its own device ID. Only one keyboard player
uses the supplied keyboard layout. Menu and pause buttons receive initial focus.

COMBAT AND TUNING

Open Light Attack / Heavy Attack on the root in the Inspector to edit damage,
startup, active window, total duration, knockback, scaling, hitstun and hitbox.
Light: 8 damage; active 0.20–0.40 s; total 0.60 s.
Heavy: 14 damage; active 0.30–0.50 s; total 0.80 s.
Require 0 <= Active Start < Active End <= Duration. Hitbox size must be positive.
These are starting balance values, not measured competitive balance.
Resources are shared by instances. Make Unique before giving one instance
different attacks; duplicate the scene/resources for a new character variant.

Attacks work on the ground and in the air. Facing is locked during an attack;
there is no early attack cancel. The last attack pressed within 0.15 seconds
of recovery ending is buffered. A hit interrupts an attack and clears buffers.
The two supplied attacks can be chained by pressing near recovery, but this
does not guarantee a true combo: opponents can move once hitstun ends.
Release crouch before jumping, dodging or attacking. Low ceilings prevent
standing. Jump input has 0.15 s buffering and ground jumps allow 0.10 s coyote
time. Walking off a ledge consumes the ground jump, leaving one air jump.

Dodge lasts 0.28 s with only the first 0.16 s invulnerable, plus a 0.9 s cooldown
from its start. One air dodge is allowed per airtime. It reuses the directional
movement art and cyan transparency. Hurt uses a red tint; defeat uses a faded
idle pose because this pack has no dedicated dodge, hurt or death animations.

DPS is actual damage dealt in the last five seconds divided by five, including
idle time; it is not damage divided by the time since the last attack. It is
outgoing damage across all targets. Invulnerable/friendly hits give no credit;
HP overkill counts only remaining HP. A single 8-damage hit displays 1.6 DPS
for five seconds. Set DPS Window to choose a different rolling window.

ARENA INTEGRATION API (GDSCRIPT)

const CYBERPUNK = preload("res://Characters/Cyberpunk/cyberpunk.tscn")

func spawn_cyberpunk(spawn_position: Vector2, device: int) -> CyberpunkFighter:
    var fighter: CyberpunkFighter = CYBERPUNK.instantiate()
    fighter.input_device = device
    add_child(fighter)
    fighter.respawn(spawn_position) # global/world position; grants spawn protection
    return fighter

For the current character selection, spawn this scene when a selection's
"character" equals "Cyberpunk" and pass selection["device"]. Other existing
roster entries retain their portraits and still need their own playable scenes.
The selection menu now joins both keyboard and controllers, defaults to
Cyberpunk, and marks the other unfinished characters as coming soon.

Connect these signals from the root to your future HUD/match controller:
  damaged(amount, total_damage, source)
  damage_dealt(amount, target)
  defeated(source)
  attack_started(animation)

When a fighter crosses your blast-zone boundary, call fighter.defeat(). Handle
stocks and respawn delays in your arena; call fighter.respawn(world_position)
when ready. Defeat emits only once. Defeated fighters stop moving and cannot
deal or receive damage. Respawn resets movement, combat, health and DPS stats.
Arena knockout logic must ignore State.DEFEATED to avoid redundant work.

Get fighter.damage_percent, fighter.health, fighter.get_dps() and
fighter.total_damage_dealt for your HUD. reset_damage_stats() clears DPS/total.
Custom targets need a child Area2D on layer 3 and a method on their parent:
  receive_hit(attack: CyberpunkAttackData, direction: int, source: Node) -> float
Return actual damage dealt. Optional can_receive_hit(source: Node) -> bool
lets invulnerable targets reject contact without consuming the swing's hit.

For AI or future network input, disable Local Input Enabled and call
submit_command() once BEFORE each fighter physics tick. A command is:
  {"move": 1.0, "crouch": false, "jump": false, "jump_released": false,
   "light": true, "heavy": false, "dodge": false}
move is -1..1; crouch is held; the other actions are one-tick press/release
pulses. Missing commands are neutral. Use a controller with earlier physics
process priority if feeding commands from another node.

This separation prepares the input boundary for multiplayer, but online
synchronization, prediction, rollback and deterministic hit ordering are NOT
implemented. Godot physics queries and local instance IDs are not a rollback
simulation. A later authoritative/rollback system must synchronize combat,
movement, timers, hit registries and damage events, with stable fighter IDs.

TESTING

Run the training arena with two players. Check both movement directions, short/full
jump, double jump, crouch under ceilings, left/right ground/air attacks, hitstun,
dodge recovery and knockback at higher percentages. Verify separate controllers
do not control each other's fighter. Use Show Stats and Show Hitbox while tuning.
Running cyberpunk.tscn alone provides no floor or camera; falling is expected.
The training arena includes limits, a fixed camera, platforms and a practice
HUD. Competitive stocks and match rules have not been added.

Automated physics regression tests create temporary objects and save no arena:
  godot --headless --path . --fixed-fps 60 --script res://tests/test_cyberpunk.gd

Official API references used:
https://docs.godotengine.org/en/stable/classes/class_characterbody2d.html
https://docs.godotengine.org/en/stable/classes/class_spriteframes.html
https://docs.godotengine.org/en/stable/classes/class_physicsdirectspacestate2d.html
