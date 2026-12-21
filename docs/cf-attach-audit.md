# Counterfire scopes and attachments: plan list audit

Read only. No branch, no code change, no data change. Base: `freebuff/cf-attach-unlock` 03a437a, which is `freebuff/cf-planpicker` f97f7b3 plus the unlock rules.

Scope: every weapon in `data/weapons.gd`, every scope and attachment id the plan screen offers, every id in the art sets, and the ids that exist in one place and not the other.

## 1. The plan list

`data/attachments.gd` (`CFAttachments`) offers 6 slots and 19 parts. 8 of them start locked.

| Slot | Parts in order | Locked parts |
| --- | --- | --- |
| optic | optic_iron, optic_reddot, optic_scope2, optic_scope4 | optic_reddot, optic_scope4 |
| muzzle | muzzle_none, muzzle_suppressor, muzzle_brake, muzzle_comp | muzzle_suppressor, muzzle_comp |
| under | under_grip, under_bipod, under_laser, under_launcher | under_bipod, under_launcher |
| mag | mag_std, mag_ext, mag_drum | mag_drum |
| stock | stock_none, stock_light, stock_heavy | stock_heavy |
| rail | rail_none, rail_light, rail_laser | none |

The plan screen is a mission-level screen. It does not ask which weapon the player carries, so every one of the 19 parts is offered for every mission. `world.player_attachments` is filled at mission start and nothing in `sim/` or `view/` reads it yet.

## 2. Weapon data

`data/weapons.gd` has 20 entries: 10 infantry weapons, 8 vehicle and support weapons, and 2 grenades. Not one entry names a scope, an attachment id, a zoom value or a reticle. There is no per-weapon offer list to compare against the plan list.

| Weapon id | Name | Class | Factions | Attachment ids offered | Plan ids that match |
| --- | --- | --- | --- | --- | --- |
| carbine | M4A1 Carbine | rifle | us_army, contractors | none | none |
| saw | M249 SAW | lmg | us_army, contractors | none | none |
| m14 | M14 EBR | dmr | us_army, contractors | none | none |
| mp5 | MP5A3 | smg | us_army, contractors | none | none |
| ak | AKM | rifle | insurgents, militia | none | none |
| rpk | RPK | lmg | insurgents, militia | none | none |
| pkm | PKM | lmg | insurgents | none | none |
| rpg | RPG-7 | launcher | insurgents, militia | none | none |
| sks | SKS | rifle | militia | none | none |
| g3 | G3A3 | dmr | militia | none | none |
| coax | 7.62 Coax MG | lmg | us_army | none | none |
| cannon | 120mm Cannon | cannon | us_army | none | none |
| recoilless | SPG-9 Recoilless Rifle | launcher | insurgents, militia | none | none |
| atgm | FGM-148 Javelin | atgm | us_army, contractors | none | none |
| grenade | Frag Grenade | grenade | us_army, insurgents, militia | none | none |
| molotov | Molotov Cocktail | grenade | insurgents, militia | none | none |
| vehicle_mg | M240 Vehicle MG | lmg | us_army | none | none |
| hmg | M2 Heavy MG | lmg | us_army | none | none |
| autocannon | 25mm Autocannon | cannon | us_army | none | none |
| rocket_pod | Rocket Pod | launcher | insurgents, militia | none | none |

The RPG-7 and the launchers can show a 4X scope and a grenade launcher in the plan, which a real launcher would not take. Nothing breaks, because nothing applies the parts yet, but the plan screen has no weapon check.

## 3. The art sets

The plan icons and reticles are on artist branches, none of them merged into this base:

- Plan icons, `freebuff/art-cf-planicons` e5863e6: `art/cfplan/`, all 19 part ids at 64 and 32. The 8 locked parts also have `_locked` files. So every part in the plan list has a sprite there, `has_icon()` finds them once merged.
- Slot icons, `freebuff/art-cf-attach` 183bd67: `art/cfatt/`, 6 slot icons at 96 and 48 plus worn and empty 32 px pips per slot. Its slot names are `optic`, `muzzle`, `underbarrel`, `magazine`, `stock`, `side_rail`; the plan uses `optic`, `muzzle`, `under`, `mag`, `stock`, `rail`, so three of the six do not match by name.
- Reticles, `freebuff/art-cf-reticles` cb590dd: `art/cfreticle/`, 8 marks at 128 and 64. Rim files on `freebuff/art-cf-reticle-rim` bbd77f1.
- Optics, `freebuff/art-cf-optics`: `art/optics/`, reticles at 256 and 4 attachment icons at 96 and 48.

At 03a437a there is no `art/cfplan` and no `art/cfreticle`, so `CFAttachments.has_icon()` is false for all 19 parts and the plan screen shows text names. That is the intended fallback and it works.

## 4. Ids that exist in one place and not the other

Plan ids with no weapon data that names them: all 19. The weapon data has no attachment ids at all.

Plan ids with no art in any art set: none. Every part id has a plan icon on e5863e6.

Reticle ids in art with no plan part:

- `reticle_optic_holo` (cfreticle) and `reticle_holo_256` (optics): no holo sight in the plan.
- `reticle_optic_acog` (cfreticle): no ACOG in the plan.
- `reticle_optic_canted` (cfreticle): no canted sight in the plan.
- `reticle_hitmarker`, `reticle_hitkill`: hit feedback, not a sight.
- `reticle_reddot_256`, `reticle_scope2x_256`, `reticle_scope4x_256`: these are optics-set names that split the two scopes into 2x and 4x, while cfreticle has one `reticle_optic_scope` for both.

Attachment art ids that do not match a plan id (optics branch): `attach_extmag`, `attach_grip`, `attach_laser`, `attach_suppressor`. The plan ids are `mag_ext`, `under_grip`, `under_laser`, `muzzle_suppressor`. Two naming sets for four of the same things.

Plan ids with no attachment-body art outside the plan icon: the other 15. Only the 4 above have a second sprite.

## 5. Scopes with a zoom or a reticle and no sprite for it

The zoom is described in the plan notes only ("Two times zoom", "Four times zoom"). No code sets a scope zoom and no code draws a reticle, so nothing in game reads a scope sprite today. In terms of art:

| Optic | Zoom in plan notes | Reticle sprite for it | State |
| --- | --- | --- | --- |
| optic_iron | none, fixed battle sight | `reticle_optic_iron` (cfreticle) | has a sprite, unwired |
| optic_reddot | wide view | `reticle_optic_red_dot` (cfreticle), `reticle_reddot_256` (optics) | has a sprite, unwired |
| optic_scope2 | 2x | `reticle_optic_scope` (cfreticle, shared), `reticle_scope2x_256` (optics) | shared sprite on cfreticle, own sprite on optics |
| optic_scope4 | 4x | `reticle_optic_scope` (cfreticle, shared), `reticle_scope4x_256` (optics) | no separate 128/64 sprite of its own on cfreticle |

So the one gap: a 4X scope has no 128/64 reticle sprite of its own in the reticle set that matches the plan screen size. It borrows the 2X scope mark. The optics branch splits 2x and 4x but only at 256 px and under different ids.

## 6. What to fix, if wanted (not done)

1. Add a per-weapon allowed part list to `data/weapons.gd`, so a launcher cannot take a 4X scope.
2. Merge the plan icons, so the screen shows sprites instead of text.
3. Pick one id set for reticles and one for attachments; `optic_reddot` vs `optic_red_dot`, `mag_ext` vs `attach_extmag`.
4. Give the 4X scope its own reticle at 128 and 64, or accept the shared scope mark.
5. Decide what a scope does in game: zoom, reticle, both. Nothing reads `player_attachments` today.
