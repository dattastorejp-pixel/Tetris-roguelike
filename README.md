# BLOCKBOUND

A portrait-first Android Tetris roguelike built with Godot 4.

## Current playable vertical slice

- Native Godot project configured for a 540 × 960 portrait viewport.
- Touch controls, swipe gestures, and keyboard support for editor testing.
- Standard seven-piece bag, rotation, soft drop, hard drop, and ghost piece.
- 10 × 20 shared well.
- Player HP, enemy HP, enemy armor, shield, score, line count, combos, and back-to-back Tetrises.
- Enemy interference: a random hazard tile is launched on a timed interval, with a warning during the final 3 seconds.
- Enemy hazards fall independently and wait rather than overlapping the active player piece.
- Six hazard types:
  - **Fire**: damages player HP on landing; deals bonus damage when cleared.
  - **Goo**: periodically spreads into a neighboring empty cell.
  - **Bomb**: explodes in a 3 × 3 area when its line is cleared.
  - **Iron**: requires two completed-line hits to remove.
  - **Frost**: freezes neighboring cells; frozen full rows are temporarily locked.
  - **Curse**: survives its first completed-line hit, then becomes removable.
- Combat line clears:
  - Single: 8 base damage and 2 Shield.
  - Double: 20 base damage and reduces enemy armor.
  - Triple: 36 base damage and delays the next enemy attack.
  - Tetris: 60 base damage, pierces armor, and clears bottom-row hazards.
  - Consecutive line clears increase the damage multiplier; back-to-back Tetrises add a bonus.
- Four sequential encounters with distinct enemy hazard pools:
  1. **The Ooze / Slime** — Goo-focused interference.
  2. **Keeper of Rot / Necromancer** — Curse and Iron tiles.
  3. **The Frozen One / Frost Giant** — Frost and Iron tiles.
  4. **The Reflecting Doom / Mirror Knight** — high-pressure hazards and reflected Iron attacks after singles.
- Animated enemy portrait with pulsing idle motion and warning flash.
- After each of the first three encounters, choose one of three relics. Player HP restores by 15 (up to 100) and Shield gains 5 between encounters.
- Seven relics: Iron Wall, Overcharge, Time Distortion, Hazard Magnet, Purification, Counterstrike, and Volatile Defense.
- Win screen after defeating all four encounters; game-over screen with restart.

## Controls

### Touch
- Swipe left/right: move the active piece.
- Swipe down: move down one row.
- Swipe up: rotate clockwise.
- On-screen buttons: left, down, right, rotate left, rotate right, hard drop.
- Tap a relic card after winning an encounter.

### Keyboard (desktop/editor testing)
- Left / A: move left
- Right / D: move right
- Down / S: soft drop
- Up / X: rotate clockwise
- Z: rotate counter-clockwise
- Space: hard drop
- Enter: restart after game over or run completion

## Open in Godot

1. Install Godot 4.x.
2. Clone or download this repository.
3. Open `project.godot` in Godot.
4. Press F6/F5 to run the main scene.

## Android export

1. Install the matching Godot export templates.
2. Configure the Android SDK and Java SDK paths in Godot Editor Settings.
3. Open **Project → Export**, add an **Android** preset, and set a unique package identifier.
4. Keep the project orientation set to **Portrait** (already configured in `project.godot`).
5. Export a debug APK for device testing. Configure a release keystore before publishing.

## Known prototype limitations

- This is a gameplay prototype, not a store-ready release.
- Enemy portraits are currently drawn procedurally; final character art, sprite animation, sound, music, and screen transitions remain to be added.
- T-Spin detection, hold queue, next-piece preview, shops, persistent meta-progression, save data, and difficulty selection are not implemented.
- Android export signing and on-device performance/touch testing have not yet been performed.

## Repository structure

- `project.godot` — portrait project configuration
- `Main.tscn` — main scene
- `Main.gd` — gameplay, enemy encounters, relics, hazards, rendering, and touch input
