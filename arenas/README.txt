RIVALS - FOREST TRAINING ARENA

PLAY

Press F5 from Godot to run Rivals. Solo Training (1 Player) is focused by default:
press Enter/Space to launch directly as one keyboard player with the dummy.
Controller A launches solo using that controller. Clicking Solo Training uses
the keyboard. Solo always replaces old player selections with exactly one
fighter; no second player or lobby is required.

In the main menu, W/S or arrows choose a button and Enter/Space activates it.
Controllers use stick/D-pad and A. For the roster or multiplayer, choose
Character Select / Local Play. Enter/Space joins a keyboard player; another press readies that
player; another press starts once all joined players are ready. Controllers
use A for the same actions, or Start to launch when everyone is ready.
Cyberpunk is selected by default. The existing other portraits are retained
and marked coming soon; they cannot ready until their gameplay scenes exist.
Escape/B unreadies, then leaves a player slot, then returns to the main menu.
Character select also supports a single ready player; empty slots are optional.
Both menus reuse the arena's forest artwork via ui/forest_menu_background.tscn.

One keyboard plus up to three controllers can play together, or up to four
controllers. Controller device IDs are preserved from character selection.
Open forest_training.tscn and press F6 for a direct keyboard-only test when
GameData.selected_players is empty.

GAMEPLAY

Keyboard                              Controller (Godot/Xbox names)
A/D or left/right: move               Left stick or D-pad: move
W/Space/up: jump/double jump           A or D-pad up: jump/double jump
S/down: crouch                        Down: crouch
R: light attack                       X: light attack
F: heavy attack                       Y: heavy attack
Shift: dodge                          B: dodge
Tab: reset training                   Back/Select: reset training
Escape: pause/resume                  Start: pause/resume; B: resume

Release jump early for a short hop. Upper platforms need a double jump from
the main platform. They allow upward passage and catch the fighter on descent.
Walk off the side to fall; crossing the blast bounds respawns you after 0.75 s.
This is unlimited local practice, not a stocks-based competitive match.

Pause offers Resume, Reset Training, Dummy Knockback, Character Select and
Main Menu. W/S, arrows, stick and D-pad navigate; Enter/Space/A activates.
The character simulation stops while paused. Controller disconnection pauses
the game so you can reconnect or return to character select using the keyboard.
Buttons held while closing pause do not immediately trigger an attack/jump.

TRAINING DUMMY

The dummy uses the supplied Chibi Pixel Training Dummy Sprite.webp artwork.
It has no health limit: each accepted strike adds damage and increments hits.
Damage scales its knockback using the same attack resources as the fighters.
After 2.5 seconds without a new hit it returns to its spawn point. It also
returns if knocked outside arena bounds. These automatic returns retain stats.
Reset Training clears the dummy's stats and all fighters' damage and DPS.

Turn Dummy Knockback off in pause to keep the target anchored for DPS practice.
The top HUD shows each fighter's outgoing total/DPS and the dummy's received
last-hit damage, total and DPS. DPS is damage in the last 5 seconds / 5; one
8-damage light attack shows 1.6 DPS. All timers freeze while paused.

NODES AND SCRIPT LOCATIONS

forest_training.tscn
  ForestTraining (Node2D)                 forest_training.gd
    Background (Sprite2D)
    Camera2D                             fixed frame, 1280x720 logical viewport
    Platforms
      MainPlatform (StaticBody2D)
        Sprite2D                         main_platform.webp atlas region
        CollisionPolygon2D               flat top + solid tapered underside
      LeftPlatform / RightPlatform       floating_platform.tscn instances
    SpawnPoints / Player1..Player4        Marker2D spawn positions
    Fighters                             runtime Cyberpunk scene instances
    TrainingDummy                        training_dummy.tscn instance
    HUD (CanvasLayer)
      player/dummy stats, controls
      PauseOverlay                       keyboard/controller accessible controls

floating_platform.tscn
  FloatingPlatform (StaticBody2D)
    Sprite2D                             upper_platform.webp atlas region
    CollisionShape2D                     one-way top, 8-pixel margin

Characters/TrainingDummy/training_dummy.tscn
  TrainingDummy (CharacterBody2D)         training_dummy.gd
    Sprite2D                             dummy.webp atlas region, visual scale only
    BodyShape (CollisionShape2D)
    Hurtbox (Area2D)
      CollisionShape2D
    Readout (Label)

Inspector configuration is saved in these scenes. Physics layer 1 is world
geometry, layer 2 is fighter/dummy bodies, and layer 3 is hurtboxes. Fighters
and the dummy collide with layer 1 and attacks query layer 3. Their bodies do
not block each other. Keep actor roots at unit scale and zero rotation.

TUNE OR EXTEND

Move the platform nodes and spawn markers in forest_training.tscn to change
the layout. Keep spawn points just above a platform. The upper platforms use
the smaller version of your supplied art and can be duplicated as scene
instances. Atlas regions trim transparent padding without editing source art.

On ForestTraining, edit Blast Bounds or Respawn Delay. On TrainingDummy,
edit Knockback Enabled or Return Delay. On the Cyberpunk scene, edit movement
and Light/Heavy Attack resources. See Characters/Cyberpunk/README.txt.

The arena script creates players from GameData.selected_players and assigns
their individual input_device values. It owns pause, blast-zone defeat and
respawn/reset calls. The fighter still owns movement and attack simulation;
the dummy implements the same can_receive_hit/receive_hit contract.

Example of placing a passive target in another scene:

const DUMMY = preload("res://Characters/TrainingDummy/training_dummy.tscn")

func add_target(at_position: Vector2) -> void:
    var target: TrainingDummy = DUMMY.instantiate()
    target.position = at_position # parent-local position before adding
    add_child(target)             # saves world-space home position in _ready
    target.knockback_enabled = false

The existing main-menu/options scripts now set keyboard focus. GameData adds
WASD to built-in ui_* actions while keeping default keys/controller inputs.
The options volume slider now adjusts the master audio bus, but these supplied
assets contain no sounds. Rendering method is unchanged from the original
project. Window sizing/stretch is configured for a 1280x720 logical viewport.

VALIDATION AND LIMITS

Run with your Godot executable from the project folder:
  godot --headless --path . --fixed-fps 60 --script res://tests/test_training.gd
  godot --headless --path . --fixed-fps 60 --script res://tests/test_cyberpunk.gd

The training test sends keyboard/controller events through Godot, navigates
the real menus, and verifies independent local players, damage, DPS, pause,
reset, platforms and respawn. Controller checks use simulated input events;
the feel and mapping of your physical controller still need a hands-on check.
For screenshots, omit --headless and append -- --capture. The rendered arena,
character-select and pause previews are saved in the Windows TEMP directory.

Online synchronization, rollback, competitive match rules, other playable
heroes, AI opponents and platform drop-through are not included. The fixed
camera shows the full training stage; it does not track launched fighters.

Official API references:
https://docs.godotengine.org/en/stable/classes/class_collisionshape2d.html
https://docs.godotengine.org/en/stable/classes/class_input.html
https://docs.godotengine.org/en/stable/classes/class_canvaslayer.html
