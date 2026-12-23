# Counterfire

Counterfire is a modern top-down real-time tactical game in the spirit of Sean O'Connor's *Firefight*.
You command a small force in close, cover-based firefights: pick your squads before the match, give
orders in the field, use cover, suppression, smoke, medics, vehicles and fire support, and take or
hold objectives. The game is Android-first and also exports to the web.

- **Engine:** Godot 4.7.2 (built and tested on it; the project also loads on 4.8), GL Compatibility renderer
- **Current version:** v0.11.0 (Phase 8: pre-match force picker, persistent in-game squad picker, slim HUD)
- **Platforms:** Android (arm64-v8a, landscape) and Web
- **Modes:** Firefight, Attack, Defense, combined arms, missions and a Test map; 32 vs 32 battles on the 8192 x 8192 Grand Citadel map

## Original work

All art, maps, names, sounds and writing in this project are original work made for Counterfire.
The only third-party assets are the **Barlow** and **Barlow Condensed** fonts, used under the SIL Open
Font License (see `assets/fonts/OFL.txt`).

The project is released under the MIT License (see `LICENSE`). What ships in a public copy, and what
stays out, is listed in `docs/PUBLIC-EXPORT.md`.

## Open and run in Godot

1. Install a Godot 4 standard build (not .NET). The game is built and tested on **Godot 4.7.2** and
   also loads on 4.8. The exact build version for each release is in its release notes.
2. Open Godot and choose **Import**, then select `project.godot` from this repository.
3. Let Godot import the assets on first open (it creates the `.godot/` cache, which is not committed).
4. Press **F6** or **F5** to run the main scene (`main.tscn`). The desktop window starts at 1280 x 720.

The game can also be started from a terminal:

```sh
godot --path .
```

## Run the headless tests

From the repository root:

```sh
godot --headless --path . --import   # first run on a fresh clone: build the import and class cache
godot --headless --path . -s tests/run_tests.gd
```

The import step is needed once on a fresh clone, or after removing `.godot/`. The suite exits with
code 0 when all checks pass and prints a pass/fail summary at the end. It takes a few minutes because
it runs full simulated battles and UI flows. The simulation benchmark is separate:

```sh
godot --headless --path . -s tools/bench_sim.gd
```

## Export the Android APK

Requirements:

- A Godot 4 standard build with the Android export templates installed (Editor > Manage Export
  Templates). Releases are built with 4.7.2.
- JDK 17 and an Android SDK with platform 36 and build-tools installed. Set `JAVA_HOME`,
  `ANDROID_HOME` and `ANDROID_SDK_ROOT` in your shell.
- A release keystore of your own. The repository has no keystore or password; `export_presets.cfg`
  leaves the keystore fields empty on purpose.

The **Android** export preset builds `build/Counterfire-Phase8-v0.11.0.apk` (arm64-v8a, minSdk 24,
targetSdk 36, versionName 0.11.0, versionCode 12). Set the keystore through Godot's Android export
settings, or with Godot's Android keystore environment variables:

```sh
export JAVA_HOME=/path/to/jdk17
export ANDROID_HOME=/path/to/android-sdk
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/release.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=your-key-alias
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=your-keystore-password

mkdir -p build
godot --headless --path . --export-release "Android" build/Counterfire-Phase8-v0.11.0.apk
```

For the web build, install the Web export templates and run:

```sh
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
```

## Source layout

| Path | Contents |
| --- | --- |
| `project.godot`, `main.gd`, `main.tscn` | Project settings, screen flow, input, camera, audio and app state |
| `sim/` | Deterministic 60 Hz simulation: soldiers, vehicles, buildings, navigation, projectiles, AI |
| `data/` | Weapons, factions, maps, missions, vehicles, support, mines, loadouts and saved settings |
| `ui/` | HUD, menus, loadout picker, tactical map and theme |
| `view/` | World render layers (ground, cover, buildings, dynamics, lighting) |
| `art/` | Runtime game art and art manifests |
| `assets/` | Fonts, icons and sound effects |
| `tests/` | Headless test suite (`tests/run_tests.gd`) |
| `tools/` | Simulation benchmark, art/sound generators and icon tools |
| `export_presets.cfg` | Web and Android export presets |
| `docs/DESIGN.md` | The game in one page: what you do, the modes and the core rules |
| `docs/PUBLIC-EXPORT.md` | What ships in a public copy and what stays out |

## Notes

- Save data and settings are stored by Godot under `user://`, not in the repository.
- Build outputs, APKs, screenshots, hosting workers, the Godot import cache and dev art libraries are
  not committed. See `.gitignore`.
- The headless test log mentions a non-fatal `Out of bounds get index '4'` script error in
  `unit_effective_count`; it does not fail any check.
