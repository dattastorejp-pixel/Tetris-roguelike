# BLOCKBOUND

A portrait-first Android Tetris roguelike prototype built with Godot 4.

## Current prototype

- 540 × 960 portrait game layout.
- Touch controls plus swipe gestures.
- Standard seven-piece bag, rotation, soft drop, hard drop, and ghost piece.
- 10 × 20 shared well.
- Enemy HP, armor, player HP, and shield.
- Enemy interference timer: one random hazard tile is launched every 10 seconds.
- A warning appears during the final 3 seconds before an enemy tile launches.
- Enemy tiles fall independently and settle into the board without replacing the active player piece.
- Hazard types:
  - **Fire**: damages player HP when it lands; deals bonus enemy damage when cleared.
  - **Goo**: spreads to one neighboring empty cell periodically.
  - **Bomb**: explodes in a 3 × 3 area when its line is cleared.
  - **Iron**: takes two completed-line hits to remove.
  - **Frost**: freezes neighboring blocks visually and damages player HP.
  - **Curse**: survives its first completed-line hit, then becomes removable; deals player damage on landing.
- Combat line clears:
  - Single: 8 base damage and 2 shield.
  - Double: 20 base damage and enemy armor reduction.
  - Triple: 36 base damage and delays the next hazard.
  - Tetris: 60 base damage, armor piercing, and bottom hazard cleanup.
- Combo damage multiplier and back-to-back Tetris bonus.

## Controls

### Touch
- Swipe left/right: move piece.
- Swipe down: soft drop one row.
- Swipe up: rotate.
- On-screen buttons: left, down, right, rotate left, rotate right, hard drop.

### Keyboard (editor / desktop testing)
- Left / A: move left
- Right / D: move right
- Down / S: soft drop
- Up / X: rotate clockwise
- Z: rotate counter-clockwise
- Space: hard drop
- Enter: restart after victory or game over

## Open in Godot

1. Install Godot 4.x.
2. Clone or download this repository.
3. Open `project.godot` in Godot.
4. Press F6/F5 to run the main scene.

## Android export

1. Install the matching Godot export templates.
2. In Godot, install/configure the Android build template and Android SDK/JDK paths in Editor Settings.
3. Open **Project → Export**, add an **Android** preset, and set a unique package identifier.
4. Keep the project orientation set to **Portrait** (already configured in `project.godot`).
5. Export a debug APK for device testing. Configure a release keystore before publishing.

## Prototype scope

This is the first combat vertical slice: one Slime encounter and the core falling-hazard loop. Boss progression, relic draft screens, shops, audio, animations, and final Android export signing are not implemented yet.

## Repository structure

- `project.godot` — portrait project configuration
- `Main.tscn` — main scene
- `Main.gd` — prototype gameplay, rendering, combat, hazards, and touch input
