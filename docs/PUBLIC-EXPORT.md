# Public export list

What goes into a public Counterfire repository, and what stays out. This list is a draft for
Jameson's review. Nothing here has been pushed to a public remote, and Jameson decides when that
happens.

Base for this list: `freebuff/cf-opensource` off `freebuff/cf-merge-train` b3f0755, version 0.11.0.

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
| `LICENSE` | MIT for the code. Copyright Jameson Hager (hexatonhager). Art and sound stay with him |
| `README.md` | What the game is, how to run it, how to test and export |
| `docs/DESIGN.md` | The game in one page |
| `docs/PUBLIC-EXPORT.md` | This file |
| `.gitignore`, `.coderabbit.yaml` | Keeps build output and keys out; code review settings |

## What stays out

| Path | Why |
| --- | --- |
| The internal `docs/` notes | 217 files of design notes, art contracts and preview images. They are original and safe, but they are working notes. Only the public docs set above ships, plus the five files listed under "Docs the tests read" |
| `/.godot/` | Imported resource cache, not source |
| `build/`, `export/`, `exports/`, `*.apk`, `*.aab`, `*.pck`, `*.idsig` | Build output |
| `shots/`, `docs/screenshots/`, `site/`, `site_v*/`, `art_library/`, `*.zip` | Test captures, hosting, deploy and the large art library |
| `.env`, `.env.*`, `*.keystore`, `*.jks`, `*.pem`, `*.key` | Secrets and signing keys. `export_presets.cfg` keeps the key fields empty on purpose |
| `*.log`, `*.tmp`, `*.swp`, `*~`, `__pycache__/`, `*.pyc` | Local files and Python cache |
| `.DS_Store`, `Thumbs.db`, `.vscode/`, `.idea/` | OS and editor folders |
| The store server, the deploy folder and the release upload scripts | They are not in this repository at all. Releases go through the separate downloads repositories |

## Docs the tests read

The headless suite reads five docs files and two preview folders. They must ship, or the checks that
read them must change first:

| Path | Who reads it |
| --- | --- |
| `docs/art-contract.md` | `tests/run_tests.gd`. This one is a hard check: the file must exist and be over 3000 bytes |
| `docs/art-cf-civwarn.md` | `tests/run_cf_civwarn_tests.gd` |
| `docs/cf-civwarn-wire.md` | `tests/run_cf_civwarn_wire_tests.gd` |
| `docs/art-cf-endcard.md` | `tests/run_cf_endcard_tests.gd` |
| `docs/cf-endcard-wire.md` | `tests/run_cf_endcard_wire_tests.gd` |
| `docs/art-previews/cfcivwarn/` | `tests/run_cf_civwarn_wire_tests.gd` |
| `docs/art-previews/cfendcard/` | `tests/run_cf_endcard_wire_tests.gd` |

Nothing else in `docs/` is needed to build or run the game. The art build scripts print their own
contracts from code, and they only read `docs/art-previews/…` if that folder is already there.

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

## Tidy items, now done

1. The five committed `__pycache__/*.pyc` files are removed, and `.gitignore` now has `__pycache__/`
   and `*.pyc`.
2. The four orphan `.uid` files with no script (`tools/_debug_medic.gd.uid` and `_debug_medic2` to
   `4`) are removed.
3. The README says the project is built and tested on Godot 4.7.2 and also loads on 4.8. It does not
   pin one version, and the exact build version goes in each release's notes.
4. The public docs set is `README.md`, `LICENSE`, `docs/DESIGN.md` and `docs/PUBLIC-EXPORT.md`, plus
   the five files the tests read, listed above. The rest of `docs/` stays out.

## Publish step

The old history may hold files that are ignored today, so a public repository must not reuse it.

1. Pick the head commit that becomes public, with all checks green on it.
2. Run the suite on that exact commit:
   `godot --headless --path . --import` then `godot --headless --path . -s tests/run_tests.gd`.
3. Copy the chosen tree into a fresh folder with no `.git`, and copy in the docs files from the table
   above that are not already in it.
4. `git init` there and make one commit. That single commit is the first public history.
5. Push it to the public remote.

Jameson decides if and when this happens. No one else pushes to a public remote.

## Before the push

- Run the suite on the exact commit that becomes public.
- Check the fresh tree once more for keys, paths, IP addresses and account names.
- Read the first commit's file list against this document.
