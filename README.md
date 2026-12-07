# Rivals

Rivals is a multiplayer fighting game built in **Godot 4** for CSE 2410. Up to four local players (keyboard and/or controllers) fight in a forest arena. There's also a solo training mode for practicing movement and combat with a training dummy.

> **Current state:** Cyberpunk is the only playable fighter so far. The other roster portraits are placeholders.

---

## Table of Contents

1. [Getting Started](#getting-started)
2. [How to Play](#how-to-play)
3. [Controls](#controls)
4. [Project Structure](#project-structure)
5. [Manual Testing](#manual-testing)
6. [Automated Tests](#automated-tests)
7. [Limitations](#limitations)
8. [Team](#team)

---

## Getting Started

### Requirements

- [Godot Engine](https://godotengine.org/download) **4.7**
- A keyboard, and optionally 1 to 4 controllers

### Run the game

1. Clone the repository:
   ```bash
   git clone https://github.com/ZachLovisone/CSE2410-Project.git
   ```
2. Open Godot, click **Import**, and select the `project.godot` file in the folder.
3. Press the Play button to run. The game starts at the main menu.

---

## How to Play

### Main menu

Navigate with **W/S** or the **arrow keys**, and activate with **Enter/Space**. Controllers use the stick or D-pad and **A**.

| Option | What it does |
| --- | --- |
| **Solo Training (1 Player)** | Starts immediately with one fighter and a training dummy. Selected by default. No lobby needed. |
| **Character Select / Local Play** | Opens the lobby for one or more local players. |
| **Options** | Master volume slider (A/D or left/right to adjust, Esc/B to go back). |
| **Quit** | Closes the game. |

### Solo training

Press **Enter/Space** (keyboard) or **A** (controller) on Solo Training. The device you use to launch controls your fighter. Hit the training dummy to see damage and DPS on the HUD.

### Local play (1 to 4 players)

1. Choose **Character Select / Local Play**.
2. Each player presses **Enter/Space** (keyboard) or **A** (controller) to **join**.
3. Press again to **ready up**. Cyberpunk is selected by default; the other characters can't be readied yet.
4. When all joined players are ready, press **Enter/Space** or **A** again to start (controllers can also press **Start**).
5. **Esc/B** steps backward: unready, then leave the slot, then return to the main menu.

One keyboard player plus up to three controllers can play together, or up to four controllers. Each controller only controls its own fighter.

### Arena rules

- Walk off the edge or get knocked past the blast bounds and you respawn after 0.75 seconds.
- Upper platforms need a **double jump** from the main platform. You can pass up through them and land on them when falling.
- Damage is shown as a **percentage**: the higher it is, the farther you get knocked back.
- Light attack: 8 damage. Heavy attack: 14 damage.
- Dodge gives a short invulnerability window (0.16 s of a 0.28 s dodge) with a 0.9 s cooldown. You get one air dodge per airtime.

### Training dummy and the pause menu

The dummy has no health limit. Each hit adds to its damage and hit count, and it returns to its spawn point after 2.5 seconds without being hit. The HUD shows total damage, last-hit damage, and DPS (damage over the last 5 seconds divided by 5).

Press **Esc** (or **Start** on a controller) to pause. The pause menu offers Resume, Reset Training, Dummy Knockback (toggle off to keep the dummy anchored for DPS practice), Character Select, and Main Menu. The game also pauses automatically if a controller disconnects.

---

## Controls

| Action | Keyboard | Controller (Xbox naming) |
| --- | --- | --- |
| Move | **A / D** or **Left / Right** | Left stick or D-pad |
| Jump / double jump | **W**, **Space**, or **Up** | **A** or D-pad up |
| Crouch | **S** or **Down** | Down |
| Light attack | **R** (also J / Z) | **X** |
| Heavy attack | **F** (also K / X) | **Y** |
| Dodge | **Shift** | **B** |
| Reset training | **Tab** | **Back / Select** |
| Pause / resume | **Esc** | **Start** (B also resumes) |

---

## Project Structure

```
CSE2410-Project/
├── project.godot            # Godot project config (main scene: main_menu.tscn)
├── main_menu.tscn / .gd     # Main menu
├── options_menu.tscn / .gd  # Volume settings
├── player_select.tscn / .gd # Character select / local lobby
├── win_screen.tscn / .gd    # Win screen
├── GameData.gd              # Autoload: shared state, input mapping helpers
├── arenas/                  # Forest training arena + floating platform scene
├── Characters/
│   ├── Cyberpunk/           # Playable fighter (movement, attacks, animations)
│   └── TrainingDummy/       # Passive practice target
├── ui/                      # Shared menu background
├── assets/                  # Arena art and icon
└── tests/                   # Automated GDScript tests
```

---

## Manual Testing

Gameplay in a fighting game depends heavily on feel, timing, and input from real devices, so we relied on **manual testing** as our primary way of verifying the game. Team members played the game directly in the Godot editor (F5) and on exported builds.

### Approach

- **Hands-on play sessions.** We ran the game and exercised each feature as a player would, rather than only reading code.
- **Input variety.** We tested keyboard-only play and, where hardware was available, one or more physical controllers.
- **Debug aids.** We used the in-game DPS/damage HUD, the `Show Stats` option, and the `Show Hitbox` option on the character to confirm numbers and attack ranges.

### Why manual testing

- Certain features such as jump height, attack timing, and knockback can only be judged by playing.
- Physical controller mapping and disconnect behavior can only be fully confirmed on real hardware.
- Menus, focus handling, and multi-player lobby flow are easiest to verify by clicking and pressing through them.

---

## Automated Tests

The `tests/` folder also contains headless GDScript regression tests that complement the manual checklist. From the project folder:

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/test_cyberpunk.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_training.gd
```

- `test_cyberpunk.gd` checks fighter physics, animations, and combat on temporary test fixtures.
- `test_training.gd` sends simulated keyboard and controller events through the real menus and checks local players, damage, DPS, pause, reset, platforms, and respawn.

These tests use simulated input, so the feel and mapping of a physical controller still need the manual checks above.

---

## Limitations

- Only one playable character (Cyberpunk); the others are "coming soon".
- Local play only.
- Platform drop-through is not implemented.
- The project contains no audio system

---

## Team

CSE 2410, Group 5.

Calia, Zach, Raiden, Nathan, Jordan
