# Counterfire: the game in one page

Counterfire is a modern top-down real-time tactical game for Android and the web. It is in the spirit
of Sean O'Connor's *Firefight*. You command a small force in close, cover-based firefights.

## What you do

- Pick your squads before the match. Each squad has a role, a loadout and a cost.
- Deploy on one side of the map and take or hold the objectives.
- Give orders in the field: move, hold, fire at will, use cover, throw smoke, call a medic, bring up a
  vehicle or call fire support.
- Win by holding the objectives when the clock runs out, or by breaking the other side first.

## How a fight works

- Cover matters. A soldier in good cover is hard to hit and hard to suppress. Flanking a position is
  the usual answer to a strong one.
- Suppression matters. Sustained fire pins a squad even when it does not kill, and a pinned squad
  cannot move or shoot well.
- Casualties matter. A wounded soldier can be saved by a medic. A dead one is gone for the match.
- Vehicles, mines, smoke, fire support and buildings are all part of the field. Vehicles are strong
  but blind without infantry beside them.
- Civilians can be on the map. Fire that harms them costs you.

## Modes

- **Firefight:** two forces meet, take objectives and fight for them.
- **Attack:** one side holds the ground, the other takes it before the clock runs out.
- **Defense:** the other side of Attack.
- **Combined arms:** the same fight with vehicles and support in both orders of battle.
- **Missions:** hand-built fights with their own objectives and forces.
- **Test map:** an open map for trying squads, weapons and orders.

## The simulation

- The battle runs at a fixed 60 Hz and is deterministic: the same start and the same orders give the
  same result. The headless test suite relies on this.
- The simulation has no drawing in it. `sim/` holds soldiers, vehicles, buildings, navigation,
  projectiles and AI. `view/` draws the world from it.
- The biggest map is the 8192 x 8192 Grand Citadel, and battles of 32 against 32 run on it.

## Look and sound

- Top-down, drawn on the phone at a steady frame rate. Art is flat and readable at phone size.
- All art, maps, names, sounds and writing are original work made for this game. Sound is built from
  numbers in the sound bank, so there are no large audio files to load.

## Where things live

- `sim/` simulation, `view/` and `ui/` drawing and interface, `data/` rules and tables, `art/` and
  `assets/` art and fonts, `tests/` the headless suite, `tools/` art build scripts and the benchmark.
- See `README.md` to run it and `docs/PUBLIC-EXPORT.md` for what ships in a public copy.
