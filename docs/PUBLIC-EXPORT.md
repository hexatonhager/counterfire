# Public export list

What goes into a public Counterfire repository, and what stays out. This list is a draft for
Jameson's review. Nothing here has been pushed to a public remote.

Base for this list: `freebuff/cf-merge-train` at b3f0755, version 0.11.0, Godot 4.8.

## What ships

| Path | What it is |
| --- | --- |
| `project.godot`, `main.tscn`, `main.gd` | Project settings, main scene and entry script |
| `sim/` | Battle simulation and save state |
| `data/` | Rules, loadouts, weapon and squad tables |
| `view/`, `ui/` | Drawing and interface |
| `audio/` | Sound bank (sound is built from numbers, not files) |
| `art/` | All game art, made for this game |
| `assets/fonts/` | Barlow and Barlow Condensed, with `OFL.txt` |
| `assets/icons/`, `assets/sounds/` | App icons and sound files, made for this game |
| `tests/` | Headless test suite (`tests/run_tests.gd` and the single suites) |
| `tools/` | Art build scripts and the simulation benchmark |
| `docs/` | Design notes, art contracts, timing notes |
| `LICENSE` | MIT, copyright Jameson Hager (hexatonhager) |
| `README.md` | What the game is, how to run it, how to test and export |
| `.gitignore` | Keeps build output, keys and local files out |
| `.coderabbit.yaml` | Code review settings |

## What stays out

| Path | Why |
| --- | --- |
| `/.godot/` | Imported resource cache, not source |
| `build/`, `export/`, `exports/`, `*.apk`, `*.aab`, `*.pck`, `*.idsig` | Build output |
| `shots/`, `docs/screenshots/`, `site/`, `site_v*/`, `art_library/`, `*.zip` | Test captures, hosting, deploy and the large art library |
| `.env`, `.env.*`, `*.keystore`, `*.jks`, `*.pem`, `*.key` | Secrets and signing keys. `export_presets.cfg` keeps the key fields empty on purpose |
| `*.log`, `*.tmp`, `*.swp`, `*~` | Local files |
| `.DS_Store`, `Thumbs.db`, `.vscode/`, `.idea/` | OS and editor folders |
| The store server, the deploy folder and the release upload scripts | They are not in this repository at all. Releases go through the separate downloads repositories |

## Audit result

The tree was walked at b3f0755. The checks covered keys, tokens, `.env` files, SSH keys, API keys,
absolute machine paths, IP addresses, real account names and addresses, and third-party assets.

No secrets were found. In detail:

- No token, private key, `.env` file, keystore or signing file is tracked.
- No absolute machine path and no IP address is tracked, in code, tools or docs.
- No account name, email address or postal address is tracked.
- The only third-party assets are the Barlow fonts, covered by `assets/fonts/OFL.txt` (SIL Open Font License).
- All other art, maps, names, sounds and writing are original work for this game.
- The one personal detail in the tree is the copyright line in `LICENSE` (`Jameson Hager (hexatonhager)`). Jameson wrote the code, so that line stays unless he says otherwise.

## Items to clear before a public push

These do not block on secrets. They are tidiness, and each one is a small commit.

1. Five committed Python cache files: `tools/art_cf_civ_chip_bar/__pycache__/pnglib.cpython-311.pyc`
   and four more under `tools/art_cf_civ_flee/`, `tools/art_cf_rocket_fx/` and
   `tools/art_cf_wounded_aid/`. Build output. Remove them and add `__pycache__/` and `*.pyc` to `.gitignore`.
2. Four orphan `.uid` files with no script: `tools/_debug_medic.gd.uid` and `_debug_medic2` to `4`.
   They point at debug scripts that are gone.
3. The README says Godot 4.8, the current project says the same, and the tests here run on 4.7.2.
   A reader on 4.8 will be fine. Say which version the release was built with in the release notes.
4. Decide if `docs/` ships whole. It is 216 files of design notes and art contracts. They are
   original and safe, but they are internal notes. The option is to ship all of it or a short subset.

## Before the push

- Run the suite on the exact commit that becomes public:
  `godot --headless --path . --import` then `godot --headless --path . -s tests/run_tests.gd`.
- Make the public repository from a fresh clone of that commit, so no old history travels with it.
  Old history may hold files that are ignored today.
