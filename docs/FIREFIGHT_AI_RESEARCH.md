# Firefight AI research and Counterfire update plan

Research job for Jameson. No gameplay code changed.

## 0. Scope and version note

- Source: `hexatonhager/counterfire`, `main`, commit `70e240a`.
- **Version mismatch:** the brief says `main` is v0.19.0. The public repo does not show that:
  `project.godot` and `README.md` say **v0.11.0** (Phase 8). There are no tags; every other
  branch is an art input pack.
- **Difficulty:** in public `main`, `difficulty` (0..2) affects only support weapons, mines and
  smoke (`_ai_try_arty_for_team`, `_ai_try_smoke_for_team`, `_ai_try_mortar_for_team`,
  `_ai_try_air_for_team`, `_ai_retreat_or_open`, `_update_engineer_ai`,
  `_ai_mine_placement_target` in `sim/sim_world.gd`). There is no difficulty-driven AI speed
  here. **This plan keeps the current cadence:** `AI_EVERY = 15` (4 Hz), `ai_think` 1.5–2.2 s,
  `ai_order_time` gap 2.2–3.0 s, one squad job per tick (`_queue_ai`, `_run_ai_job`).
- All paths and functions below are from public `main`.

## 1. Sources and confidence

| Source | Gives | Confidence |
| --- | --- | --- |
| windowsgames.co.uk `ff.html`, `ffHistory.html`, `firefight_data_editor.html` | Author features: real projectiles, line of sight, route finding, "support fire, taking cover, tactically sneaking up, ambushing, retreating and routing", editable data files | High |
| Steam page + author posts (app 500190, 2016 rewrite) | Per-unit line of sight, no shared picture, per-unit data files | High |
| Fandom wiki (Commands, Infantry, Suppression, Small Arms, Casualties) | Named orders, suppression effects, 250 m ambush radius, wounds, surrender, deserters | Medium (players) |
| Steam threads, r/Firefight, reviews | Cover-seeking, auto spread/angle, tanks suppress buildings, static defenders | Medium (players) |

**Not verified:** exact Firefight numbers (accuracy, rate of fire, range, suppression amounts).
They sit in editable data files that are not indexed. Firefight numbers below are qualitative
or relative ("MG42 near 1200 rpm").

## 2. How fights work in Firefight

**Targets.** Each soldier sees for himself; there is no shared picture ("none of your units
know the bigger picture … if the enemy shoots first, that usually just means they saw you
first"). Fire discipline sets the rule: Fire At Will (default Attack), Self Defense (infantry
ignore infantry; anti-tank men ignore vehicles; vehicles ignore infantry), No Firing, Open Fire
(area fire at a held position), Ambush (default Defend; becomes Fire At Will when an enemy
enters line of sight within 250 m). Infantry never shoot tanks except the anti-tank man.
Grenades are thrown at close range, including at open-topped tanks from buildings. Contact is
automatic: men hit the dirt, run for cover or return fire; vehicles reverse.

**Fire rate and accuracy.** No to-hit roll. Bullets, shells and shrapnel are real projectiles
at 60 fps. Rate of fire follows the weapon. Inexperienced units hesitate and are less
accurate. One small-arms hit can put a man out of action. More bullets means better hit chance
and better suppression.

**Suppression.** Suppression reduces or prevents infantry from firing **and prevents them from
moving**; it applies to both sides. Sources: continuous machine-gun fire; tanks (the best
suppressors — they should keep firing into buildings even with no visible men); mortars (even
inside houses); artillery. The gauge players watch is heart rate. Long firefights without
casualties are normal. Suppressed men surrender when infantry rush them.

**Squad movement and cover.** One move marker; men spread and angle toward the enemy
automatically; cover-seeking is what players praise most. Move stances: Careful (default: stop
and fire when an enemy is spotted; Careful tanks may push on their own), Hurry, Sneak (crawl,
infantry only), Halt, Mount/Dismount. Route finding was added in 2016; tanks still take risky
roads.

**Losses, retreat, buildings.** Wounds are light, moderate, severe. Wounded shout "Medic!";
any nearby unpinned friendly runs over. Wounded men and tank crews leave the field. Men
traumatised by heavy artillery tend to desert. Surrender needs local superiority at the point
of contact plus suppression; captors can be freed. The author lists retreating and routing as
AI behaviour; no numeric threshold is published. **Buildings:** no documented "bail out on hit"
rule; what is documented is that MG and high-explosive fire suppresses buildings and the men
inside whether the shooter sees them or not. There is no Hold/Defend/Retreat button: holding is
leaving the marker on the unit with Ambush or No Firing; retreat is a move to the rear or map
edge.

**Tanks with infantry.** Tanks suppress with MG and main gun, including into unseen buildings.
Infantry protect tanks from close anti-tank weapons. "Infantry needs tanks to work, and tanks
need infantry to work." Players scout with infantry, then flank with armour.

**Orders.** Attack defaults to Fire At Will; Defend to Ambush (250 m). Scenario defenders are
static and do not counter-attack on their own.

## 3. Counterfire's current AI (`sim/sim_world.gd` unless noted)

| Area | Functions | Behaviour now |
| --- | --- | --- |
| Schedule | `step`, `_queue_ai`, `_run_ai_job`, `_update_unit_timers` | 4 Hz queue, one squad job per tick. Only `kind == "infantry"` is queued; no vehicle is. |
| Spotting | `_refresh_spotting`, `_refresh_spotting_grand`, `_update_spot_timers` | One man, vehicle or drone with LOS sets `spot_timer(team)` for the **whole team** for 0.42 s. |
| Target pick | `_pick_soldier_target`, `_soldier_target_still_valid` | Retarget 0.22 s. Nearest team-spotted enemy in range **with own LOS**. Score: aiming at me −25, leader −28, medic −8, LMG −18, cluster within 70 px −15 each (lmg/launcher), DMR vs leader/LMG −22, moving +12, patched +16. Anti-tank and throwables target vehicles only. |
| Firing | `_update_soldier_combat`, `_soldier_fire_one_shot`, `_start_reload` | Aim time, burst, cooldown, reload from `data/weapons.gd`. Spread = weapon spread + movement 2° + suppress>30 1.6° + morale<30 1.4° + patched 0.8° − prone 0.5° − crouch 0.25° + range error `(dist−110)/70` ≤ 4°. Then a binary aim-quality roll (rifle 0.52, smg 0.48, lmg 0.42, dmr 0.85, scaled by movement/suppression/morale/distance; area fire ×0.35); a miss adds 14–36°. |
| Bullets | `_update_bullet`, `apply_suppression`, `get_exposure` | Real projectiles. Near miss within 38 px: `(2.4 bullet / 3.2 other) × weapon suppress (0.35–1.2)`. Hit radius `6.4 px × exposure` (crouch ×0.86, prone ×0.64, cover with cover between ×0.60, without ×0.84, window 0.55/0.85; clamp 0.24–1.0). |
| Suppression | `_update_soldier_status`, `_soldier_fire_one_shot`, `_update_soldier_movement` | Decay 7.5/s. ≥50: auto-prone 3 s, speed ×0.86, spread +1.6°, aim-quality ×0.60. Morale drains while ≥55. **Men still fire and move.** |
| Morale, surrender | `_update_soldier_status`, `_check_surrenders`, `_surrender_unit`, `order_rally` | Morale drops from suppression, nearby deaths, dust, collapse. Whole-unit surrender at 4 Hz on unit averages when the leader is down; ends the match. |
| Cover | `_refresh_soldier_cover`, `_nearest_spot_for_soldier`, `_refresh_all_cover_and_stance` | `in_cover` only within 18 px of a cover spot; auto crouch when in cover and still. No dive for cover on contact. |
| Move order | `issue_move_order`, `_resolve_soldier_position`, `_update_soldier_movement` | Line slots 27 px × frontage (0.70–1.40); cover spot within 98 px of slot and 165 px of target (score = slot distance + facing alignment). All men move at once by A*; grand battles share one route; men fire while walking. |
| Squad AI | `_ai_update_unit`, `_ai_move`, `_ai_choose_advance_target_small/_grand`, `_ai_stage_target`, `_ai_grand_firefight` | Contact: LMG area suppression every 3.7 s at the enemy cluster (75–560 px); advance to cover 165–360 px from the enemy when too far or under half in cover; hold when half in cover and >95 px. No contact: push last seen 8 s; Attack goes to the player centroid/objectives and holds ≤120 px; grand Firefight gives each squad a sector; small Firefight insurgents hold, probe at 14 s, push 150 px every 3 s, fall back when the player has ≤2 men. |
| Defence | `_defender_pick_spot`, `_ai_defender_deploy`, `_ai_defender_update`, `_update_defender_ai`, `_ai_attack_advance` | Deploy in cover within 250 px of an objective; score \|d−95\|×0.7 + distances; LOS to approach −35, road −12, overlap <28 px blocked. Hold post, face threat. 2 Hz: send 1–2 men from the quietest sector to the hottest (threat = heat + 12×enemies + 10, +20 if not owned; ≥18 triggers; 4 s cooldown). Heat from damage only. Ground floor only (`floor != 0` skipped). |
| Building hits | `_apply_dust_to_occupants`, `_collapse_occupants`, `_update_fire_occupants`, `_on_state_changed` | Dust: blind, +26 suppress, −6 morale, prone. Collapse: 10–20 damage, trap 2 s or 9 s, stun. Fire in room: exit via door/breach/stairs, **skipped if suppress ≥ 55**, force-prone or surrendered. |
| Vehicles | `_update_tank_combat`, `_update_light_vehicle_combat`, `_pick_tank_target`, `_pick_coax_target`, `_pick_vehicle_main_target`, `issue_vehicle_move_order` | Auto-fire only. Cannon: nearest spotted vehicle, else largest infantry cluster (cluster×90 − 0.16×dist, ≤780 px); friendly within 56–64 px blocks fire. Coax: nearest spotted man ≤430 px. **Every target needs spot > 0 and LOS.** AI never issues a vehicle move order. |
| Player orders | `issue_move_order`, `issue_hold_order`, `order_suppress`, `order_rally`, `order_resupply`, `order_stairs`, `issue_fire_order`, `set_unit_hold_fire`, `set_unit_prone` | Move, hold, LMG area suppress (6 s), rally, resupply, stairs, tank manual shot, hold fire, force prone. No Careful/Hurry/Sneak; no Ambush/Self Defense/Open Fire. |
| Medics | `_assign_medics`, `_medic_eval_casualty`, `_medic_route_danger`, `_medic_start_sidestep`, `_medic_blacklist` | A* path; score = length + 360×exposure fraction (4 samples; enemy LOS 320 px, vehicle 360 px); wait in cover at danger ≥0.75; sidestep on stuck; blacklist 4 s. Tests exist. |
| Faction data | `data/factions.gd` | `desired_range` US 205, INS 235, militia 240; morale and surrender thresholds. `aggression` is not read by the sim. |

## 4. Concrete differences

| # | Subject | Firefight | Counterfire now | Where |
| --- | --- | --- | --- | --- |
| D1 | Contact sharing | Per-soldier sight, no relay | Team-wide spot timer feeds AI squad decisions | `_refresh_spotting`, `_ai_update_unit` |
| D2 | Suppression | Stops firing and moving; surrender when rushed | Penalties only; men still fire and walk | `_update_soldier_status`, `_soldier_fire_one_shot` |
| D3 | Tank suppression | Fires into unseen buildings; best suppressor | Needs spotted target with LOS | `_pick_tank_target`, `_pick_coax_target` |
| D4 | Vehicles | Push with infantry | AI never orders vehicles; they stay at spawn and shoot | `_queue_ai`, `issue_vehicle_move_order` |
| D5 | Wounded, broken | Wounded leave; traumatised desert; retreat and rout | Downed stay (patch or bleed 34 s); broken squads hold in place | `_down_soldier`, `_ai_update_unit` |
| D6 | Building hit | Suppressed whether seen or not; artillery traumatises | Dust/collapse suppress; men leave a burning room unless pinned; no desertion | `_apply_dust_to_occupants`, `_update_fire_occupants` |
| D7 | Move discipline | Careful (stop and shoot), Hurry, Sneak, Halt | One style; fire while walking | `issue_move_order`, `_soldier_fire_one_shot` |
| D8 | Fire discipline | Fire At Will, Self Defense, No Firing, Open Fire, Ambush 250 m | Only `hold_fire`; LMG-only `order_suppress` | `set_unit_hold_fire`, `order_suppress` |
| D9 | Squad spread | Auto spread and angle; cover-seeking | 27 px line slots at destination; no reactive cover | `issue_move_order`, `_refresh_soldier_cover` |
| D10 | Bounding | Fire and movement | Whole squad bounds at once | `_ai_update_unit`, `_ai_attack_advance` |
| D11 | Accuracy | Real projectiles, weapon rate; one hit can kill | Real projectiles plus binary 14–36° miss roll; 120 HP vs 19–64 damage | `_soldier_fire_one_shot`, `soldier.gd` |
| D12 | Surrender | Local superiority plus suppression | Whole-unit average; ends match | `_check_surrenders` |
| D13 | Defence | Static, Ambush 250 m | Places and reinforces (good); ground floor only; heat from damage only; picks men far from the quiet objective | `_defender_pick_spot`, `_update_defender_ai` |
| D14 | Medics | Nearby unpinned friend helps | Dedicated medic with path, danger, wait, sidestep | `_assign_medics` |

## 5. Priority list of AI changes

Headless run: `godot --headless --path . --import` then
`godot --headless --path . -s tests/run_tests.gd`. New checks are `func test_<name>()` in
`tests/run_tests.gd`, called from `_initialize()`; build worlds with `SimWorld.new(...)`, place
men with `_place_soldier`, step with `w.step()` and `w.drain_events()`.

### P0-1. Pinning: suppression stops movement and mostly stops fire
- **Firefight:** suppressed men cannot move and fire only weakly or not at all; suppressed men
  surrender when rushed.
- **Counterfire now:** penalties only (spread +1.6°, aim ×0.60, speed ×0.86, auto-prone);
  men keep walking and firing.
- **Change:** add `PIN_AT` ≈ 72 with release ≈ 35. While pinned: `_update_soldier_movement`
  does not advance the path (medics still crawl); `_try_close_throw` and area fire stop; aim
  time ×2.2; spread +3°; auto-prone; shooting back stays possible. Keep decay 7.5/s. Raise
  near-miss suppression for vehicle MG/coax so a tank burst pins a squad in the open in 2–3 s.
  Not tied to `difficulty`.
- **Feel:** cover and machine guns become decisive; a tank plus an infantry rush works; open
  ground under coax fire is deadly.
- **Headless test:** place enemy in the open, `apply_suppression(s, 80.0)`, give a move order;
  after 30 ticks position did not advance, stance `PRONE`, `shots_fired` far below baseline.
  Then add friendly infantry within 80 px and check surrender within N ticks. After fire stops,
  check release within 1 s in cover.

### P0-2. Tanks suppress, and tanks move with infantry
- **Firefight:** tanks fire MG and HE into unseen buildings; tanks and infantry move together.
- **Counterfire now:** all vehicle targeting needs spot > 0 and LOS; AI never moves vehicles.
- **Change:** (a) when a tank or vehicle MG has no spotted target, fire bursts at the last
  known enemy position or the cover point a friendly squad was shot from, within coax range;
  add a small suppression pulse to building occupants for MG hits; (b) add a low-rate AI vehicle
  controller (about 1 Hz, outside `_queue_ai`): take the nearest friendly squad's destination
  and move to a standoff 120–180 px beside or behind it, hold when it holds. Attack and
  Firefight only, not Defence.
- **Feel:** armoured pushes look like Firefight: infantry finds, tank suppresses, infantry
  closes.
- **Headless test:** `DISTRICT_ID`, `firefight`, grand, AI on, `spawn_map_vehicles()`, 300
  ticks: an AI vehicle moved >80 px and is within 260 px of an AI squad. Second: enemy inside a
  building with no tank LOS; after 120 ticks his `suppress` rose >20 and `coax_ammo` dropped.

### P0-3. Per-soldier contact for AI decisions
- **Firefight:** each soldier has his own picture; contacts are not relayed.
- **Counterfire now:** `_refresh_spotting` sets `spot_timer(team)`; `_ai_update_unit` builds
  `targets` from the team timer; `_pick_soldier_target` accepts any team-spotted enemy with own
  LOS.
- **Change:** keep the team timer for the HUD, support and victory checks, but write a
  per-soldier sight record in `_refresh_spotting` when that soldier's own check succeeds. AI
  squad contact lists and last-seen use only men within the squad. `_pick_soldier_target` uses
  the shooter's own record plus LOS. Same-squad sharing stays.
- **Feel:** ambushes and flanking work; the first shot decides who saw whom.
- **Headless test:** two US squads apart, one enemy visible only to squad A; after
  `_refresh_spotting` and `_update_ai`, the enemy is not in squad B's contact list and B keeps
  its order; `_pick_soldier_target` returns −1 for a man without personal sight.

### P0-4. Broken squads fall back
- **Firefight:** wounded leave; traumatised men desert; retreat and rout are AI behaviour;
  defenders stay put.
- **Counterfire now:** downed men stay until patched or dead after 34 s; a squad with morale
  <30 stops and holds; only small-map insurgents retreat, when the player has ≤2 men.
- **Change:** in Attack and Firefight, when average morale <22 (or leader dead and effective
  ≤ half) and in contact, pick a cover spot 150–260 px further from the enemy (reuse
  `_ai_choose_advance_target` with the enemy flipped), move the squad there and hold until
  morale >40. Never in Defence mode. Patching stays as is.
- **Feel:** fights show a breaking point; a mauled attacker pulls back; morale is visible.
- **Headless test:** AI squad in contact, all morale 15, leader dead; after 240 ticks centroid
  moved ≥120 px away and most men are in cover or prone. Same in `defense` mode: defenders stay
  within 45 px of posts. Morale 60: no fallback.

### P1-1. Fire discipline and move stances
- **Firefight:** Fire At Will, Self Defense, No Firing, Open Fire, Ambush 250 m; Careful,
  Hurry, Sneak, Halt.
- **Counterfire now:** `hold_fire` only; LMG-only `order_suppress` (6 s); all men advance and
  fire together.
- **Change:** add a per-unit move style (`careful` default for AI; `hurry`). Careful: a man
  with a valid target stops at his current waypoint and fires, then resumes. Hurry: current
  behaviour. Defence ambush: hold fire beyond about 220–250 px unless suppressed or the enemy
  is inside the radius. Let any squad area-fire through `order_suppress`, longer for the LMG.
- **Feel:** Attack becomes stop-and-shoot; defenders do not give themselves away; fire and
  movement can be directed.
- **Headless test:** order a squad to move past a visible enemy; Careful: after 2 s position
  barely changed and `shots_fired` increased; Hurry: centroid moved >60 px. Defence: enemy at
  300 px draws 0 shots, at 150 px he fires.

### P1-2. Two-team bounding for AI attack and firefight
- **Firefight:** squads spread, hit the dirt on contact, and use fire and movement.
- **Counterfire now:** one whole-squad order to one destination; all men move together.
- **Change:** split each AI squad into two stable halves (odd/even member index). Issue the
  advance spot to one half only while the other holds in cover with the same facing and fires.
  Alternate on arrival or after about 4 s. Add an optional member filter to `issue_move_order`,
  or hold the other half in place after the order.
- **Feel:** AI attacks look like bounds; the player can hit the moving half.
- **Headless test:** AI Attack on `DISTRICT_ID` for 10 s; no sample has all effective members
  `moving`, and each half moves at least once. Same in Firefight.

### P1-3. Defence: placement and reinforcement (player wish)
- **Firefight:** static defence, strong cover use, Ambush 250 m; no numeric rules published.
- **Counterfire now:** places defenders in cover and reinforces the hot sector. Gaps:
  `_defender_pick_spot` skips `floor != 0`, so upper-floor and window spots are unused; heat
  comes only from damage; reinforcement candidates are sorted by distance to the quiet
  objective, not the hot one; dead men's spots are not re-manned.
- **Change:** allow floor-1 window spots; add suppression of AI defenders to sector heat in
  `apply_suppression`; sort candidates by distance to the hot objective (1–2 men, or 3 if fewer
  than 2 defenders there); each 2 Hz tick send a nearby unassigned defender to a free spot
  within the objective radius. Keep the 4 s cooldown and hold-without-contact rule.
- **Feel:** the defence uses its buildings, notices a suppressed flank, and plugs holes.
- **Headless test:** extend `test_phase4_ai_defender_placement_and_reinforcement` and
  `test_phase5_grand_ai`: some defender uses `floor == 1`; suppression alone raises heat and
  triggers one wave; after a defender near the objective dies, a nearby defender takes a spot
  within 30 px of the freed one; reinforcements target within 1.0× radius on `VALLEY_ID` and
  `CITADEL_ID`.

### P2-1. Medics: vehicles, smoke, pinning (player wish)
- **Firefight:** a nearby unpinned friend helps.
- **Counterfire now:** A*, sidestep, cover wait, blacklist, tested. Gaps: vehicles are not A*
  blockers; smoke is not counted in `_medic_route_danger`; only 4 points are sampled.
- **Change:** with P0-1, medics crawl (speed ×0.6) while pinned instead of stopping. Check
  living vehicles on the route, count smoke as a sight blocker, and sample every point for
  paths up to 12 points.
- **Feel:** medics get there more often.
- **Headless test:** existing medic tests, plus a vehicle parked on the line: medic still
  arrives; smoke on the path lowers `_medic_route_danger`; a pinned medic still arrives.

### P2-2. Accuracy without the binary miss roll
- **Firefight:** real projectiles, weapon rate, no to-hit roll, one hit can kill.
- **Counterfire now:** binary well-aimed roll adds 14–36° on failure; 120 HP vs 19–64 damage.
- **Change:** per-shot error distribution (triangular or approximate normal) with sigma from
  weapon spread, stance, movement, suppression and morale; tune so `accuracy(team)` and
  time-to-down at 150–250 px stay close to today.
- **Feel:** tight groups when calm and crouched, wide sprays when running or suppressed.
- **Headless test:** fixed-seed 6v6 (`test_scripted_6v6_ai_battle` pattern) records shots and
  hits; assert hit rate and time per down stay within ±20% of the baseline.

### P2-3. Surrender on a pin plus a rush
- **Firefight:** local superiority plus suppression; captors can be freed.
- **Counterfire now:** whole-unit averages only; ends the match.
- **Change:** keep the unit check; add a 4 Hz per-man check: a pinned man with at least two
  effective enemy infantry within 80 px and no effective leader within 120 px surrenders
  individually (counts as a casualty, does not end the match). Freeing captors is out of scope.
- **Feel:** a tank pinning a house followed by a rush produces prisoners.
- **Headless test:** pin one enemy in a house with a tank, place three friendly infantry within
  70 px, step 60 ticks: that man is `surrendered` and `result == ""`; an unpinned man does not
  surrender.

## 6. Fit with the player's wishes

- **Attack and Firefight keep the current AI speed.** No item changes `AI_EVERY`, `ai_think` or
  `ai_order_time`. If an internal branch adds a difficulty speed factor, apply it to the order
  gap only.
- **Defence places units well and reinforces hard-hit areas.** Already present; P1-3 refines
  it (upper floors, suppression heat, nearest-to-hot selection, re-manning). Existing tests are
  the guard rail.
- **Medics path around obstacles.** Already present and tested; P2-1 extends it.

## 7. Suggested order

P0-1 pinning → P0-3 per-soldier contact → P0-2 tank suppression then vehicle controller →
P0-4 fallback → P1-1 stances and ambush → P1-3 defence → P1-2 bounding → P2-1, P2-2, P2-3.
Each step adds its headless checks in the same commit, keeps the suite green, and runs
`tools/bench_sim.gd` before and after for the Grand Citadel frame budget.

## 8. Sources

windowsgames.co.uk/ff.html, /ffHistory.html, /firefight_data_editor.html, /firefight_mods.html ·
store.steampowered.com/app/500190 ·
steamcommunity.com/app/500190/discussions/0/358417461606082864, /4626979420667684488,
/4839770694272788459, /359543542241996140 ·
firefight-sean-oconnor.fandom.com (Commands, Infantry, Suppression, Small Arms, Casualties) ·
reddit.com/r/Firefight/comments/1eghy44 ·
eurogamer.net/sean-oconnors-windows-games-review ·
awargamersneedfulthings.co.uk/2016/09/firefight-fom-sean-oconnor.html ·
saveorquit.com/2016/12/16/review-firefight · minireview.io/rts/firefight
