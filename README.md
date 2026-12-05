# Spiky Balloons 🎈

A 2D physics puzzle game for Android built with Godot 4. Pull the spiky ball backward like Angry Birds, aim, and release to pop every balloon. 100 fixed stages, with stage-specific balloon layouts, obstacles, and shot counts.

## Play locally
1. Install Godot 4.3 (standard build).
2. Import this folder as a project.
3. Open `main.tscn` and press Play.
4. Drag from the ball backward; release to launch. Click/tap after a win to advance. Tap after failure to retry.

## Android APK via GitHub Actions
Every push to `main` or manual **Run workflow** starts the APK export.
1. Open the **Actions** tab.
2. Select **Build Android APK**.
3. Download the `Spiky-Balloons-Android-APK` artifact from a successful run (ZIP containing the APK).

## Controls
- Touch or mouse: pull the ball backward and release.
- Tap anywhere after a level clears to continue.
- Tap after running out of shots to retry.

## Notes
- Project uses Godot's built-in drawing and lightweight 2D simulation; no external art or assets needed.
- Stage definitions are in `scripts/level_data.gd` (100 fixed entries).
- Export settings are in `export_presets.cfg`.
