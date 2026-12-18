# Counterfire art contract (v0.5.0, art library v0.2 + Phase 2/3A/3B generated art)

This file is the agreement between the game code and the Counterfire art
library v0.2 plus the Phase 2 generated interior art (v0.3.0). All visible art is looked up by name through one layer,
`art/art_layer.gd` (`CFArt`). View and UI scripts never hard-code a sprite
path. If a sheet, frame, icon or file is missing, the lookup returns `null` or
an empty dictionary and the caller draws its own muted vector fallback, so the
game still runs with missing art.

## 1. Source library and what ships

- Source: `counterfire-art-v0.2.zip`, 192,951,587 bytes,
  SHA-256 `2638ddcf98aff6fa1e7f09aee35ff3275d73cfc116fe887e5135b83498a7c405`.
- Extracted to `art_library/counterfire-art-v0.2/` (development only, excluded
  from exports with `.gdignore`).
- `art/manifest.json` is an exact copy of the library manifest (307 sheets).
- `art/game_manifest.json` holds game-side additions: generated textures
  (`ground_base`, `vignette`, `grain`), the actor roster map, weapon icon map,
  cover prop map and rank/medal keys.
- 113 runtime files (about 38.1 MiB) are copied into `art/`:
  - 36 actor sheets: 12 actors x 3 stances (US: `usa_squad_leader`,
    `usa_auto_rifleman`, `usa_team_leader`, `usa_combat_medic`, `usa_rifleman`,
    `usa_grenadier`; INS: `ins_leader`, `ins_lmg_gunner`, `ins_rpg_gunner`,
    `ins_rifleman`, `ins_rifleman_2`, `ins_rpg_loader`).
  - MBT hull and turret, technical MG and rocket sheets, both technical crew
    overlays.
  - `house_01_roof_states.png`, `house_01_breach_rubble.png`, `rubble_piles.png`.
  - All `buildings/env/*.png` and `buildings/env_extra/*.png` sheets.
  - Terrain tiles and decals used by the map.
  - 21 FX sheets (all except `water_splash`).
  - All `ui/icons/*.png`, all `ui/runtime/*.png`, emblems `us_army`,
    `insurgent`, `counterfire`, and `weapons/weapons_extra.png`.
- Not shipped: `previews/`, `tools/`, `references/`, `_source/`, indexes,
  README/STYLE, unused actors, unused vehicles, unused UI screens/keyart.
- `art/generated/` holds 5 generated PNGs:
  - Phase 1 overlays: `ground_base.png`, `vignette.png`, `grain.png`.
  - Phase 2 generated art (`tools/gen_phase2_art.py`, Pillow): `interior_kit.png`
    and `ground_cleared.png`, registered in `art/game_manifest.json` under
    `generated_sheets`.
- Phase 2 uses the existing building library art: 10 roof-state sheets
  (5 states each), `house_01` ground floor, upper floor and FX overlay, and
  13 kit sheets (walls, floors, doors, windows, stairs, balcony, roofs, breach
  pieces, rubble piles, `house_01_breach_rubble`). Runtime `art/` is about
  54 MiB.

## 2. Scale and coordinates

- The library is authored at 32 px/m. The game world is effectively 16 px/m.
  `CFArt.ART_SCALE = 0.5` scales every world sprite, tile, decal and FX.
  Map layout, cover rectangles and balance are unchanged.
- UI art (icons, emblems, 9-slice frames, status bars, selection rings) is
  drawn 1:1 in logical UI pixels.
- World origin is top-left. Facing angle 0 points east (+X); angles increase
  clockwise on screen (Godot 2D convention).
- Direction tables: 8 directions `N, NE, E, SE, S, SW, W, NW` clockwise from
  north; 16 directions add `NNE, ENE, ESE, SSE, SSW, WSW, WNW, NNW`.
  `dir8_row(facing) = round((facing + PI/2) / (PI/4)) mod 8`;
  `dir16_col(facing) = round((facing + PI/2) / (PI/8)) mod 16`.

## 3. Actors (soldiers)

- Path: `art/sprites/actors/<faction>/<actor>/<actor>_<stance>.png`.
- Sheet entry id: `<actor>:<stance>`; category `soldier`.
- Cell: **96x96** px, anchor **(48, 48)** px. Rows = 8 directions (row 0 = N,
  clockwise). Columns = action frames listed per stance.
- Actions per stance (identical for all 12 actors):

| Stance | Actions: frames @ fps (loop) |
|---|---|
| `stand` | `idle` 1@1 loop, `walk` 8@10 loop, `aim` 1@1 loop, `fire` 2@12 once, `reload` 6@10 once, `hit` 1@12 once, `surrender` 2@3 loop, `dead` 1@1 loop |
| `crouch` | `idle` 1@1 loop, `walk` 6@10 loop, `aim` 1@1 loop, `fire` 2@12 once, `reload` 6@10 once, `hit` 1@12 once, `dead` 1@1 loop |
| `prone` | `idle` 1@1 loop, `crawl` 6@8 loop, `aim` 1@1 loop, `fire` 2@12 once, `reload` 6@10 once, `hit` 1@12 once, `wounded_idle` 1@1 loop, `wounded_crawl` 6@5 loop, `dead` 1@1 loop |

- There is no `surrender` in crouch/prone and no `aid` or `radio` action in
  v0.2. The view falls back: missing action -> same action in `stand` ->
  `idle` in the current stance -> `idle` in `stand`. Surrender always uses
  `stand:surrender`; downed men use `prone:wounded_idle` / `wounded_crawl`;
  aiding uses `idle`.
- Muzzle offsets: `muzzle_offsets_px[stance][dir]` is in cell pixels relative
  to the actor anchor. The full stand/crouch/prone table lives on the `stand`
  sheet; `CFArt.actor_muzzle()` reads it from there for every stance.
  Example east offsets: `stand` (23.6, 2.2), `crouch` (24.0, 2.2), `prone`
  (25.6, 2.2) for `usa_rifleman`; `usa_auto_rifleman` east (28.0, 2.5);
  `ins_rifleman` east (25.5, 2.2); `ins_lmg_gunner` east (32.0, 2.5).
  Multiply by `ART_SCALE` for world space.
- Muzzle flash FX point north; draw at `facing + PI/2`.
- Roster mapping (`game_manifest.json` `actor_roster`):
  US leader `usa_squad_leader`, mg `usa_auto_rifleman`, dmr `usa_team_leader`,
  medic `usa_combat_medic`, rifleman `usa_rifleman`, rifleman2 `usa_grenadier`.
  INS leader `ins_leader`, mg `ins_lmg_gunner`, rpg `ins_rpg_gunner`,
  rifleman `ins_rifleman`, rifleman2 `ins_rifleman_2`, medic `ins_rpg_loader`.
- Scenario rosters carry `"actor"` per entry; `CFArt.actor_for_role()` is the
  fallback when an entry has no actor.

## 4. Vehicles

All vehicle cells are square; the anchor is the rotation pivot. Columns are
rotations clockwise from north; rows are states.

### MBT-7 Vanguard (`mbt_vanguard`)

| Part | Path | Cell | Anchor | Grid | States (rows) |
|---|---|---|---|---|---|
| `hull` | `art/vehicles/mbt_vanguard/mbt_vanguard_hull.png` | **352x352** | **(176, 176)** | 16 cols x 4 rows, 22.5 deg step | `intact` 0, `scarred` 1, `disabled_track_thrown` 2, `wreck` 3 |
| `turret` | `art/vehicles/mbt_vanguard/mbt_vanguard_turret.png` | **416x416** | **(208, 208)** | 16 cols x 3 rows, 22.5 deg step | `intact` 0, `damaged_open_hatch` 1, `destroyed` 2 |

- Turret mount: `turret_mount_offsets_px` (16 directions, hull cell pixels
  relative to the hull anchor, rotated with the hull). N (0, -11), E (11, 0),
  S (0, 11), W (-11, 0). The turret anchor is placed at
  `hull_pos + mount * ART_SCALE`.
- Main gun muzzle: `muzzle_offsets_px` (16 directions, turret cell pixels
  relative to the turret anchor, rotated with the turret). N (0, -179.5),
  E (179.5, 0), S (0, 179.5), W (-179.5, 0). `muzzle_flash_large` points north.
- Game state mapping: alive and hp > 60% -> hull `intact`, turret `intact`;
  alive and hp <= 60% -> hull `scarred`, turret `damaged_open_hatch`; dead ->
  hull `wreck`, turret `destroyed` (turret drawn tilted and offset, with
  `wreck_smoke` and `fire_loop`).

### Technicals (`technical_mg`, `technical_rocket`)

| Sheet | Path | Cell | Anchor | Grid | States (rows) |
|---|---|---|---|---|---|
| `technical_mg` | `art/vehicles/technical/technical_mg.png` | **224x224** | **(112, 112)** | 8 cols x 3 rows | `intact` 0, `damaged` 1, `wreck` 2 |
| `technical_rocket` | `art/vehicles/technical/technical_rocket.png` | **224x224** | **(112, 112)** | 8 cols x 3 rows | `intact` 0, `damaged` 1, `wreck` 2 |
| `technical_mg:crew_overlay` | `art/vehicles/technical/technical_crew_mg.png` | 224x224 | (112, 112) | 8 cols x 1 row | crew figure, same rotation |
| `technical_rocket:crew_overlay` | `art/vehicles/technical/technical_crew_rocket.png` | 224x224 | (112, 112) | 8 cols x 1 row | crew figure, same rotation |

- Technicals have no turret part or mount/muzzle tables. `CFArt.vehicle_sheet(id, "")`
  addresses the single sheet.
- The scenario cover kind `car` is drawn as a wrecked technical (`technical_mg`
  or `technical_rocket`, state `wreck`, 8 directions) so technicals are used in
  the default 6v6 battle without adding vehicles to the simulation.

## 5. Buildings and environment props

- Ten building roof-state sheets exist under
  `art/buildings/<house_id>/<house_id>_roof_states.png`: `house_01`, `house_02`,
  `house_03`, `corner_shop`, `apartment_block`, `clinic`, `mosque`,
  `police_post`, `school`, `warehouse`. Each sheet is 5 columns x 1 row.
  States (columns): `intact` 0, `scarred` 1, `damaged` 2,
  `partially_collapsed` 3, `ruined` 4.
- Phase 2 world buildings use 4 of them: `house_01` (AL-SALAM BAKERY, art house
  `house_01`), `corner_shop` (art house `corner_shop`), `apartment_block` (art
  house `apartment_block`) and `clinic` (art house `clinic`). Each roof sheet
  is fitted (non-uniform scale, centred) to the building footprint.
- Building states map to roof columns: `INTACT` -> `intact`, `SCARRED` ->
  `scarred`, `DAMAGED` -> `damaged`, `PARTIALLY_COLLAPSED` ->
  `partially_collapsed`, `RUINED` -> `ruined`. `GROUND_CLEARED` has no roof;
  the building layer draws the generated `ground_cleared` overlay instead.
  `CFBuilding.art_state_name()` gives the key for the current state.
- Damage icons (`damage_icons`, 4x2): `intact`, `scarred`, `damaged`,
  `partially_collapsed`, `ruined`, `breach`, `fire`, `smoke`. The selected
  building badge draws the icon for the state plus the short state label and
  pips.
- Local damage art in `view/building_layer.gd`:
  - interior cutaway (shown when any man occupies the building, or when it is
    partially collapsed/ruined): `house_01_ground_floor.png`,
    `house_01_upper_floor.png` art for `house_01`; kit pieces for other art
    houses: `walls_outer_h/v`, `walls_inner_h/v`, `floors`, `doors`, `windows`,
    `stairs_straight`, plus generated furniture from `interior_kit`.
  - breaches: `breach_pieces` (`breach_large`/`breach_small` gaps) and
    `house_01_breach_rubble` (`house_wall_breach`); rubble cover uses
    `rubble_piles` (`small`/`medium`/`large`).
  - roof holes and broken windows draw dark hole/broken-glass shapes from the
    kit windows (`windows:intact` / `windows:broken`) and scar decals
    (`decals_scorch`, `decals_debris`, `crater`).
  - `house_01_fx_overlay.png` is available library art and is bound as an FX
    piece; fires and smoke use `fire_loop`, `smoke_column`, `smoke_puff`,
    `collapse_dust`, `explosion_large`, `debris_particles`.
  - selected building: `selection_rings:selected` or footprint outline plus
    state badge.
- Vehicle art in Phase 2: the tank keeps MBT hull/turret/wreck art; it rams
  walls and creates the same breach/rubble art at the nose.

### Generated Phase 2 art (`art/generated/`, `generated_sheets`)

Generated in the same dark, desaturated top-down style and palette as the
library (Pillow script `tools/gen_phase2_art.py`):

| Sheet id | File | Size | Grid | Keys (row-major) |
|---|---|---|---|---|
| `interior_kit` | `art/generated/interior_kit.png` | 384x192 | 4 cols x 2 rows, 96x96 cells | `table_wood`, `shelf_wood`, `kitchen_counter`, `bed`, `sofa`, `rug`, `crate_stack`, `cabinet_metal` |
| `ground_cleared` | `art/generated/ground_cleared.png` | 472x316 | 1 cell | `ground_cleared` |

- `interior_kit` covers the 8 large-object types used in building rooms
  (`table_wood`, `shelf_wood`, `kitchen_counter`, `bed`, `sofa`, `rug`,
  `crate_stack`, `cabinet_metal`). Every `CFBuilding` object `type` maps to a
  kit key. Objects are drawn at the object rectangle, rotated for vertical
  beds/sofas as needed, faded/darkened when destroyed.
- `ground_cleared` is a top-down scorched slab with ash, broken wall lines and
  rubble stains, drawn over the building footprint for `GROUND_CLEARED`.
- Library kit sheets used as fallback/gap pieces:
  `floors` (`concrete`, `wood`, ...), `walls_outer_h` / `walls_outer_v`
  (`solid`), `walls_inner_h` / `walls_inner_v` (`solid`), `doors`
  (`open_swing`), `windows` (`intact`, `broken`), `stairs_straight`
  (`intact`), `breach_pieces` (`breach_large`), `rubble_piles` (`medium`),
  `house_01_breach_rubble` (`house_wall_breach`), `roofs`, `balcony_6m`.
- What the library covers vs generated: library art covers roofs (10 buildings
  x 5 states), house_01 floors/FX, and all wall/floor/door/window/stair/
  breach/rubble kit pieces. Generated art covers top-down interior furniture
  (8 types) and the ground-cleared slab; no other new art is needed.
- Environment sheets (`art/buildings/env/*.png`, `art/buildings/env_extra/*.png`)
  are multi-piece sheets addressed by `CFArt.env_piece(env_id, piece_key)`
  using the manifest `pieces` map. Ground layer uses palms, poles, street
  clutter, trees, wires, barriers, containers, market stalls, checkpoint booth,
  fences, street furniture, traffic controls.
- Cover prop map (`game_manifest.json` `cover_props`):
  `barrier` -> `concrete_barriers` (`intact` / `broken`),
  `sandbags` -> `sandbags` (`straight` / `damaged`),
  `drums` -> `checkpoint_extras` (`fuel_drums_stack`),
  `crates` -> `checkpoint_extras` (`ammo_crates`),
  `dumpster` -> `street_furniture` (`dumpster`),
  `stall` -> `market_stalls` (`stall_red`),
  `low_wall` -> `fences` (`wall_low_straight` / `wall_low_broken`),
  `planter` -> `fences` (`hedge_low`),
  `rubble` -> `checkpoint_extras` (`rubble_roadblock`),
  `car` -> wrecked technical (see section 4).
  Crushed covers use the third entry when present.

## 6. Terrain tiles and decals

- Tiles: `art/terrain/tile_<name>.png`, 256x256, category `terrain_tile`.
  Used: `paving`, `asphalt`, `concrete`, `dirt`, `sand`. Also copied:
  `cobblestone`, `grass`, `water`, `stairs`.
- Decals (`art/terrain/decals/`), category `terrain_decal`:

| Id | File | Cell | Frames / keys |
|---|---|---|---|
| `crater` | `crater.png` | 256x256 | `artillery_crater` col 0 |
| `decals_scorch` | `decals_scorch.png` | 192x192 | `round` 0, `directional` 1, `burst` 2 |
| `decals_blood` | `decals_blood.png` | 96x96 | `pool_fresh` 0, `pool_dried` 1, `splatter` 2, `spray` 3, `drag_smear` 4, `drops` 5 |
| `decals_tracks` | `decals_tracks.png` | 256x128 | `tire_tracks` 0, `tank_tracks` 1 |
| `decals_casings` | `decals_casings.png` | 48x48 | 8 casings, cols 0-7 |
| `decals_debris` | `decals_debris.png` | 128x128 | 6 debris types, cols 0-5 |

- Known manifest defect: `decals_tracks` declares `columns: 1` while
  `tank_tracks` points at col 1. `CFArt.terrain_decal()` clamps the column, so
  `tank_tracks` would return col 0. The game always requests `tire_tracks`
  (col 0) and never uses `tank_tracks`.
- Ground layer paints a paving base, asphalt road (y 310..438), concrete
  bakery lot, dirt yard, sand, dirt alley, curb lines, static decals (crater,
  scorch, tracks, debris, casings) and street props, then a dark wash and
  vignette. If a tile or decal is missing, the old flat-colour ground is drawn.

## 7. FX sheets

All under `art/fx/`, category `fx`. Frames are row-major. Anchors are in cell
pixels. World FX are drawn at `ART_SCALE` (some scaled per effect).

| Id | Cell | Frames | Fps | Loop | Anchor | Use |
|---|---|---|---|---|---|---|
| `muzzle_flash_rifle` | 64x64 | 4 | 20 | once | (32, 46) | rifles, SMG, DMR, RPG; points north |
| `muzzle_flash_mg` | 96x96 | 4 | 18 | once | (48, 66) | SAW, RPK, PKM; points north |
| `muzzle_flash_large` | 224x224 | 4 | 10 | once | (112, 164) | tank main gun, RPG; points north |
| `tracers` | 96x24 | 4 | 60 | once | (88, 12) | bullets, coax, shells; points east |
| `smoke_puff` | 96x96 | 8 | 12 | once | (48, 48) | small smoke, exhaust |
| `smoke_column` | 128x192 | 6 | 9 | loop | (46, 170) | large smoke |
| `dust_cloud` | 128x96 | 6 | 12 | once | (64, 48) | dust, step dust |
| `explosion_small` | 128x128 | 6 | 14 | once | (64, 64) | small explosions |
| `explosion_large` | 256x256 | 8 | 12 | once | (128, 128) | tank rounds, large explosions |
| `debris_particles` | 32x32 | 8 | 0 | once | (16, 16) | debris chunks |
| `fire_loop` | 96x96 | 8 | 10 | loop | (48, 56) | burning wreck |
| `blood_hit` | 64x64 | 6 | 18 | once | (32, 32) | bullet hit on a man |
| `impact_sparks` | 64x64 | 6 | 20 | once | (32, 32) | bullet impact sparks |
| `rpg_backblast` | 128x96 | 5 | 16 | once | (14, 48) | RPG backblast; points east |
| `rocket_trail` | 64x64 | 4 | 24 | loop | (44, 32) | RPG rocket in flight; points east |
| `wreck_smoke` | 128x160 | 8 | 8 | loop | (64, 142) | wreck smoke column |
| `collapse_dust` | 192x192 | 6 | 10 | once | (96, 104) | building collapse |
| `molotov_burst` | 128x128 | 6 | 10 | once | (64, 66) | fire burst |
| `armor_hit_sparks` | 96x96 | 6 | 20 | once | (48, 48) | hits on armour |
| `wall_impact_concrete` | 128x128 | 6 | 16 | once | (64, 64) | wall hits |
| `wall_impact_wood` | 128x128 | 6 | 16 | once | (64, 64) | wood hits |

- Simulation `muzzle` effects with radius 10 or 19 are skipped in the view;
  the flash is drawn at the manifest muzzle offset from `muzzle_timer`. Coax
  flashes (radius 8) are still drawn from the effect.
- Missing FX fall back to the old vector circles, lines and polygons.

## 8. UI icons, runtime pieces and emblems

- Icon sheets (`art/ui/icons/`, category `ui_icon_sheet`, 64 px cells unless
  noted):
  - `unit_icons` 5x6: `rifle_squad` (0,0), `mbt` (0,3), `technical_mg` (1,4),
    `technical_rocket` (2,4), etc.
  - `weapon_icons` 4x2, cell 112x44: `m4`, `m4_m320`, `m249`, `m240b`, `akm`,
    `pkm`, `rpg7`, `vest`.
  - `weapon_icons_extra` 4x2, cell 112x44: `sniper`, `pistol`, `shotgun`, `m2`,
    `mk19`, `dshk`, `rpg22`, `rpg26`.
  - `order_icons` 8x1: `move`, `hold`, `fire_at_will`, `hold_fire`, `assault`,
    `fall_back`, `grenade`, `reload`.
  - `stance_icons` 3x1, cell 56x56: `stand`, `crouch`, `prone`.
  - `minimap_markers` 4x4, cell 24x24: `friendly_unit`, `friendly_squad`,
    `enemy_infantry`, `enemy_vehicle`, `unknown_contact`, `objective`,
    `ammo_cache`, `waypoint`, etc.
  - `damage_icons` 4x2: `intact`, `scarred`, `damaged`, `partially_collapsed`,
    `ruined`, `breach`, `fire`, `smoke`.
  - `rank_medals` 6x2: row 0 ranks `private`, `corporal`, `sergeant`,
    `staff_sergeant`, `warrant`, `officer`; row 1 medals `bronze_star`,
    `silver_cross`, `valor_shield`, `distinguished_wings`, `lifesaver`,
    `marksman`. The manifest has no `keys` array for this sheet; `CFArt` maps
    keys through `game_manifest.json` `rank_medals`.
  - `support_icons` 6x1: `artillery`, `mortar`, `recon_drone`, `air_strike`,
    `smoke_screen`, `medevac` (copied, not used in the Phase 1 HUD).
- Runtime sheets (`art/ui/runtime/`, category `ui_runtime`):
  - `cursors` 8x1, 64 px: `cursor_default`, `cursor_move`, `cursor_attack`, ...
    Used for the mouse cursor in battle (default, move, attack).
  - `selection_rings` 4x2, cell 128x128, anchor (64, 64): `selected` (0,0),
    `squad_selected` (2,0), `waypoint` (1,1), etc.
  - `ui_frames_9slice` 4x2, cell 48x48, slice margin 12 px: `panel_dark`,
    `panel_light`, `tooltip`, `slot`, `button_normal`, `button_hover`,
    `button_pressed`, `button_disabled`. `panel_dark` is the panel frame;
    `slot` frames unit icons.
  - `status_bars` 4x2, cell 128x24: `bar_frame`, `health_high`, `health_mid`,
    `health_low`, `bar_track`, `suppression_fill`, `xp_fill`,
    `vehicle_hp_fill`. Draw `bar_frame`, then track and clipped fill inset 2 px.
- Emblems (`art/ui/emblems/`): `emblem_us_army.png`, `emblem_insurgent.png`,
  `emblem_counterfire.png`. Used in the menu, HUD, roster, building/tank cards
  and after-action report.
- Weapon icon map (`game_manifest.json` `weapon_icons`): `carbine` -> `m4`,
  `saw` -> `m249`, `m14` -> `sniper` (extra), `mp5` -> `m4`, `ak` -> `akm`,
  `rpk` -> `pkm`, `pkm` -> `pkm`, `rpg` -> `rpg7`, `sks` -> `sniper` (extra),
  `g3` -> `m240b`.
- Weapon pickup sprites: `art/weapons/weapons_extra.png`, 8x1, cell 96x96,
  keys `sniper`, `pistol`, `shotgun`, `m2`, `mk19`, `dshk`, `rpg22`, `rpg26`.

## 9. Where the art is used

- `view/ground_layer.gd`: real tiles, static decals, palms and street props.
- `view/cover_layer.gd`: real cover props; `car` = wrecked technical.
- `view/building_layer.gd`: all 4 world buildings' roof-state sheets, fitted
  overlays, cutaway interiors (library kit + generated `interior_kit`),
  breaches, roof holes, broken windows, rubble, generated `ground_cleared`
  overlay, selection outline and state badge with `damage_icons`.
- `view/dynamic_layer.gd`: actor sheets (all stances/actions), muzzle flashes
  at manifest offsets, MBT hull/turret with mount and muzzle tables, wreck
  smoke/fire, tracers, rocket trail, explosions, smoke, dust, backblast, debris,
  blood, sparks, decals, selection rings, waypoint ring, status bars, building
  fires (glow, `fire_loop`, embers), thick fire smoke (`smoke_column`), and
  TRAPPED/STUNNED/DUST/UP/IN markers.
- `ui/cf_theme.gd`: 9-slice `panel_dark` frame for all panels.
- `ui/game_ui.gd`: emblems, unit icons, order/stance/weapon/rank/medal/damage
  icons, minimap markers, building thumbnail, status bars, mission toggles.

## 10. `CFArt` API

- Manifest: `manifest()`, `game_manifest()`, `has_manifest()`,
  `reload_manifest()`, `entry(section, name)`, `entry_names(section)`,
  `texture(section, name)`, `has_texture(section, name)`.
- Sheets: `sheet(category, id)`, `sheet_by_id(id)`, `sheet_texture(category, id)`,
  `has_sheet(category, id)`.
- Actors: `actor_sheet(actor, stance)`, `actor_texture(actor, stance)`,
  `actor_action(actor, stance, action)`, `actor_has_action(...)`,
  `actor_frame(actor, stance, action, frame, facing)`,
  `actor_muzzle(actor, stance, facing)`, `actor_for_role(faction, role_key)`.
- Directions: `dir8_row(facing)`, `dir8_name(facing)`, `dir16_col(facing)`,
  `dir16_name(facing)`.
- Vehicles: `vehicle_sheet(id, part)`, `vehicle_texture(id, part)`,
  `vehicle_state_row(id, part, state)`, `vehicle_frame(id, part, state, facing)`,
  `vehicle_mount_offset(id, part, hull_facing)`,
  `vehicle_muzzle_offset(id, part, turret_facing)`, `vehicle_crew_texture(id)`.
- Buildings: `building_sheet(house_id)`, `building_frame(house_id, state)`,
  `env_piece(env_id, piece_key)`, `cover_prop(kind, crushed)`.
- Generated sheets: `generated_frame(sheet_id, key)` (reads
  `game_manifest.json` `generated_sheets`); `interior_kit` keys and
  `ground_cleared` as in section 5.
- Terrain: `terrain_tile(name)`, `terrain_decal(decal_id, frame_key)`.
- FX: `fx_sheet(fx_id)`, `fx_frame(fx_id, frame)`.
- UI: `ui_sheet(sheet_id)`, `ui_icon(sheet_id, icon_key)`,
  `ui_runtime(piece_key, sheet_id)`, `ui_frame_style(piece_key)`,
  `emblem(faction)`, `weapon_icon(weapon_id)`, `weapon_sprite(sprite_key)`.

## 11. Fallback rules

- Missing file, sheet, frame, icon or emblem -> `null` or `{}`; the caller
  draws its vector fallback (soldier silhouettes, vector tank, flat ground,
  flat cover shapes, vector FX, text-only buttons, flat panels and bars).
- Missing actor action -> stand action -> idle -> stand idle.
- Missing vehicle part -> vector tank fallback.
- Missing building frame -> vector building fallback.
- Missing generated interior-kit frame -> muted vector furniture fallback.
- Missing generated ground-cleared overlay -> dark scorched rectangle fallback.
- Missing roof/breach/rubble kit piece -> vector damage shapes fallback.
- Missing cover prop -> vector cover fallback.
- Missing FX -> vector FX fallback.
- Missing UI icon/emblem/frame -> text/vector fallback.

## 12. Verification checklist

- [x] `art/manifest.json` parses and matches the library manifest.
- [x] 12 actors x 3 stances present; 96x96 cells, anchor (48,48), 8 rows.
- [x] MBT hull 352x352 anchor (176,176), turret 416x416 anchor (208,208),
      mount and muzzle tables read from the manifest.
- [x] Technicals 224x224 anchor (112,112), 8 directions, 3 states, crew overlays.
- [x] `house_01` roof states 448x400 anchor (224,200), 5 columns.
- [x] Phase 2: 10 roof-state sheets load; 4 world buildings fit their roof.
- [x] Phase 2: `interior_kit` 8/8 keys and `ground_cleared` bind via
      `generated_frame`; all 6 state icons and 13 kit pieces bind.
- [x] Phase 2: every building object type has an interior-kit frame.
- [x] Terrain tiles 256x256 and decals present; `tire_tracks` used.
- [x] FX sheets present; muzzle flashes drawn at manifest offsets.
- [x] UI icons, runtime pieces, emblems and weapon icons present.
- [x] No previews, tools, references or `_source` inside `art/`.
- [x] Remove-a-file swap test: fallbacks still draw (covered by unit tests).


## 13. Phase 3A additions (v0.4.0, vehicles and anti-vehicle weapons)

Phase 3A adds vehicles and anti-vehicle infantry. No support weapons are part of
this phase.

### 13.1 Library sheets copied into the runtime

- Vehicles (top-down, 8 directions, 3 state rows: `intact`, `damaged`, `wreck`):
  - `art/vehicles/mrap_cougar/mrap_cougar.png` (238x238 cell, anchor 119,119).
  - `art/vehicles/apc_mule/apc_mule.png` (272x272 cell, anchor 136,136).
  - `art/vehicles/armored_car_scout/armored_car_scout.png` (206x206 cell, anchor 103,103).
  - Existing `art/vehicles/technical/technical_mg.png` and `technical_rocket.png`
    (224x224 cell, anchor 112,112) are used for the two pickup technicals.
  - Existing MBT `mbt_vanguard` hull/turret sheets keep their hull states
    (`intact`, `scarred`, `wreck`) and turret states (`intact`, `damaged_open_hatch`,
    `destroyed`).
- Anti-vehicle gunner actors (96x96 cells, 8 rows, stand/crouch/prone):
  - `art/sprites/actors/insurgent/ins_rpg_leader/ins_rpg_leader_{stand,crouch,prone}.png`
    (RPG and recoilless leader role).
  - `art/sprites/actors/militia/mil_at_gunner/mil_at_gunner_{stand,crouch,prone}.png`
    (insurgent ATGM gunner role).
  - `art/sprites/actors/philippine_sf/psf_at_gunner/psf_at_gunner_{stand,crouch,prone}.png`
    (US Army ATGM and recoilless gunner role; the library has no separate US
    Javelin actor, so this existing allied gunner sheet is reused).
- `art/game_manifest.json` adds `actor_roster` roles `atgm`, `recoilless` and
  `rpg_leader`, and `weapon_icons` entries for all new weapons.

### 13.2 Generated Phase 3A art (not in the library)

The library has no Javelin, recoilless rifle, grenade, molotov, vehicle MG,
autocannon, rocket pod or HMG weapon icons. They are generated in the library
UI icon style (112x44 cells, transparent background, muted olive/steel palette,
same grain and outline treatment) by the Pillow script recorded in
`tools/gen_phase3_icons.py`:

- `art/ui/icons/weapon_icons_av.png` - 448x88, 4x2 cells, keys in order:
  `recoilless`, `atgm`, `grenade`, `molotov`, `vehicle_mg`, `autocannon`,
  `rocket_pod`, `hmg`.
- Registered in `art/manifest.json` as a `ui_icon_sheet` with id
  `weapon_icons_av` and in `art/game_manifest.json` under `weapon_icons`:
  `recoilless`, `atgm`, `grenade`, `molotov`, `vehicle_mg`, `autocannon`,
  `rocket_pod`, `hmg` (plus `coax` -> existing `m240b` and `cannon` -> existing
  `mk19` icons).
- Wreck art for every vehicle uses the library sheet row `wreck` (row 2). The
  wreck cover entry in the sim uses the same `CFArt.vehicle_frame(..., "wreck", ...)`
  lookup; the cover layer skips the invisible wreck marker and the dynamic layer
  draws the wreck sprite with smoke and fire FX.
- HUD vehicle state overlay (health bar, name, gear/revs, status markers,
  module percentages, ammo) is drawn by `view/dynamic_layer.gd` with the
  existing `status_bars` and Barlow font assets; missing status-bar art falls
  back to flat bars.

### 13.3 Phase 3A verification checklist

- [x] Six vehicle specs bind to runtime sheets: `mbt`, `mrap`, `apc`,
      `armored_car`, `technical_mg`, `technical_rocket`.
- [x] Intact, damaged and wreck frames load for every non-MBT vehicle sheet;
      MBT hull/turret wreck frames load.
- [x] New gunner actor sheets load for stand/crouch/prone roles.
- [x] `weapon_icons_av` binds all 8 generated icons.
- [x] Wreck cover entries are invisible in `cover_layer.gd`; wreck sprites draw
      in `dynamic_layer.gd`; wreck blocks movement, line of sight and bullets.
- [x] `docs/art-contract.md` records every Phase 3A library and generated asset.
- [x] Missing Phase 3A art falls back safely (vector vehicle shape, flat cover,
      text-only weapon label).

## 14. Phase 3B additions (v0.5.0, fire support, smoke and air)

Phase 3B adds the on-map mortar team, off-board artillery (HE and smoke), smoke
grenades, the recon drone and the one-pass air strike. Existing infantry,
weapon, building and vehicle art is unchanged. Library pieces are reused first;
one generated sheet and five generated sound files are added.

### 14.1 Reused library assets (no new art)

- **Mortar crew bodies**: existing allied and insurgent actor sheets, drawn
  with the existing `crouch` stance while the crew serves the tube
  (`psf_rifleman` / `ins_rifleman` entries from `actor_roster`), so the crew
  reads as kneeling around the tube without new actor sheets.
- **Unit icon**: existing `ui_icon_sheet` `unit_icons`, key `mortar_team`, for
  the MORTAR TEAM HUD card and minimap marker.
- **Support icons**: existing `ui_icon_sheet` `support_icons`, keys
  `artillery`, `mortar`, `recon_drone`, `air_strike`, `smoke_screen`, used in
  the FIRE SUPPORT panel and order buttons.
- **FX**: existing `fx` sheets for shell explosion, dust, flash, tracer and
  building debris are reused by the support blast and impact code. Smoke has
  its own generated cloud sprite drawn with layered tinted falloff.
- **Warning icon**: existing `order_icons` / `status_bars` shapes; the falling
  shell marker combines the generated `shell_marker` sprite with a pulsing
  vector ring so it stays readable over any ground.

### 14.2 Generated Phase 3B art (not in the library)

Generated by `tools/gen_phase3b_art.py` with Pillow in the existing top-down
realistic palette (muted olive/steel, soft grain, dark outlines, transparent
background):

- `art/generated/phase3b_support.png` - 768x128, 6x1 cells of 128x128 px.
  Keys in order:
  1. `mortar_tube` - 81mm mortar tube on a bipod and baseplate, top-down,
     olive steel with lighter tube highlight and sight unit.
  2. `recon_drone` - small quad-rotor recon drone, top-down, dark bodies with
     four rotor discs and a pale sensor dome.
  3. `attack_jet` - fast jet silhouette, top-down, swept wings and twin tail,
     with a canopy glint and engine glow.
  4. `smoke_cloud` - soft, lobed white-grey smoke puff with alpha falloff,
     drawn scaled, drifting and fading over its lifetime.
  5. `shell_marker` - amber/red falling-shell warning diamond with descending
     chevrons; drawn pulsing over incoming impact points.
  6. `smoke_grenade` - small canister with a pale smoke trail for thrown smoke.
- Registered in `art/game_manifest.json` under `generated_sheets.phase3b_support`
  with `file`, `cell_px` [128,128], `columns` 6 and the `keys` array above.
- Loaded only through `CFArt.generated_frame("phase3b_support", key)`.
- Fallback: if the sheet or a key is missing, `_draw_gen_sheet` returns false
  and `view/dynamic_layer.gd` draws vector shapes instead (tube lines, drone
  cross, jet delta, layered smoke circles, warning diamond, grenade dot), so
  the game stays readable without the sheet.

### 14.3 Generated Phase 3B sounds (not in the library)

Generated by `tools/gen_phase3b_sounds.py` as 16-bit mono WAV, 44.1 kHz, into
`assets/sounds/` and registered in `main.gd` `SOUND_NAMES`:

- `mortar_fire.wav` - deep tube thump and launch whoosh.
- `incoming_whistle.wav` - falling-shell whistle for the warning window.
- `smoke_pop.wav` - soft canister pop and hissing smoke.
- `drone_buzz.wav` - light electric rotor loop while a drone is airborne.
- `jet_pass.wav` - fast jet pass with engine roar.

### 14.4 Where Phase 3B art is drawn

- `view/dynamic_layer.gd` -> `_draw_mortar_tubes()` (tube sprite, crew crouch
  stance, setup/ready status ring), `_draw_smoke_clouds()` (clouds over effects),
  `_draw_support_overlays()` (mission target circles, incoming shell markers,
  friendly-fire warning ring, smoke grenade projectiles), `_draw_incoming_shells()`,
  `_draw_drones()`, `_draw_aircraft()`, `_draw_mission_circles()`,
  `_draw_support_cursor()`, `_draw_gen_sheet()`.
- `ui/game_ui.gd` draws the FIRE SUPPORT panel, SUPPORT HUD button with
  incoming red dot, MORTAR TEAM card, smoke/drone minimap markers, mortar
  order buttons and smoke grenade button with existing UI icon sheets.
- Roster/sim entries `UNIT_MORTAR` and `UNIT_MORTAR_INS` use `kind = "mortar"`
  with `mortar_team` icon and existing actor attempts.

### 14.5 Phase 3B verification checklist

- [x] `phase3b_support` binds all six keys through `CFArt.generated_frame`.
- [x] `phase3b_support.png` file exists, manifest entry valid, imported by Godot.
- [x] Mortar, drone, jet, smoke, shell marker and smoke grenade draw through the
      generated sheet with vector fallbacks when absent.
- [x] Five Phase 3B WAV files exist and are listed in `SOUND_NAMES`.
- [x] Support icons (`artillery`, `mortar`, `recon_drone`, `air_strike`,
      `smoke_screen`) and `mortar_team` unit icon resolve from the library.
- [x] Existing Phase 2/3A art is unchanged; no library sheets overwritten.
- [x] `docs/art-contract.md` records every Phase 3B library and generated asset.
