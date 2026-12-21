# Rainbow Six enemy AI and game feel: what Counterfire can use

Read only. No branch beyond this doc, no code change, no data change. Base: `freebuff/cf-attach-unlock` 03a437a.

Scope: the enemy AI and the feel of the fight in the original Rainbow Six (1998), Rogue Spear (1999), Raven Shield (2003), Vegas (2006), Vegas 2 (2008), Siege (2015) and Extraction (2022). For each: how a guard hears and sees, how a squad shares what it knows, how it clears a room, how it reacts to a grenade or a lost comrade, and what makes the player feel the tension. Ends with 8 rules for Counterfire, each written as a statement a test can check, with the value I propose.

Every claim gives its game and its source. Where a source does not name the map, the entry says so. Reviews describe what a player sees, not the code, so read them as behaviour, not as a spec. No source here is a design document.

## 1. Rainbow Six (1998)

- One or two bullets kill. The player and the enemy both die fast, which is what makes a single doorway dangerous (GameSpot review, https://www.gamespot.com/reviews/tom-clancys-rainbow-six-review/1900-2532683/).
- Hearing and sight were crude. In the same review, a terrorist in a side room guns down a four-man team passing the doorway one by one, and another stands over two dead comrades without reacting. So the game had per-guard sight and no squad knowledge worth the name (same review).
- Grenades barely worked: the review puts their blast at about two feet, so a grenade was not a tool for moving a guard (same review, no map named).
- Tension came from planning, not from the fight: the player maps waypoints and rules of engagement before the mission, and the fight is the plan meeting the map (planning described in the Raven Shield review of the series, https://game.watch.impress.co.jp/docs/20030409/rs3.htm).
- Room clearing was the player's job. The team followed waypoints and the player took the corners (same).

## 2. Rogue Spear (1999)

- Hearing worked. Attackers come running to help their comrades if they are within earshot of a fight, and the review calls this new and real (IGN preview/review, https://www.ign.com/articles/1999/09/25/rogue-spear).
- Enemies were tuned to hit hard and fast: "they react very quickly and shoot very straight, and they rarely, if ever, miss their targets". The same review says the computer team reacts slower than the terrorists (GameSpot review, https://www.gamespot.com/reviews/tom-clancys-rainbow-six-rogue-spear-review/1900-2532668/).
- Squad tactics were deeper on the Elite setting: a zone defence, reinforcements, and terrorists that "can fall back and regroup" (IGN interview with the developer, https://www.ign.com/articles/1999/06/25/rogue-spear-interview).
- Maps named in the sources: Kosovo and the hijacked airliner missions, where the terrorists always react first (GameSpot review, same link).
- The lesson: a guard that runs to gunfire and then regroups is more tense than a guard that only shoots what it sees.

## 3. Raven Shield (2003)

- Hearing is specific. "Footsteps or breaking glass can cause enemies to come running." The reviewer also notes one terrorist going to look at a fresh grenade blast, so the response was blunt as well as present (IGN review, https://www.ign.com/articles/2003/03/20/rainbow-six-3-raven-shield-review, no map named).
- Sight and squad sharing: enemies "will often work together as a team, they'll call for help if they spot you, they'll try to flank you, and if they can't, they'll try to buy time for their comrades to do so by trading arms fire" (GameSpot preview, https://www.gamespot.com/articles/rainbow-six-raven-shield-preview/1100-2861829/).
- Reaction to a lost comrade is visible and harsh: in mission 5, guards upstairs see a patrolling comrade shot through a window and "calmly turned and blew away the hostage". The guide's advice is to kill out of sight of other guards, and to accept that a guard who escapes "might set up an ambush or get help" (GameFAQs strategy guide, https://gamefaqs.gamespot.com/pc/556765-tom-clancys-rainbow-six-3-raven-shield/faqs/23029).
- The same guide says a guard that hears gunshots either comes to help or runs and waits for the player to be caught off guard. Two outcomes from one event, chosen by position.
- Team AI covers where the player does not look: on a breach, squadmates "automatically cover sectors of a room not in your direct line of sight, and they'll know better than to cover walls" (GameSpot preview, same link).
- Their stated aim was "situational AI": NPC behaviour as close to a human as possible, logical but not predictable (developer interview, http://www.combatsim.com/memb123/htm/2002/06/r6-rs).
- Tension: a quiet building where one noise can pull three guards toward you, and where a guard who sees a body becomes a different problem than a guard who sees you.

## 4. Vegas (2006)

- The door is the unit of play. The snake cam under the door, marking targets, then a simultaneous two-angle entry is the core loop. It works because the player sees the room before entering it (GameSpot review, https://www.gamespot.com/reviews/tom-clancys-rainbow-six-vegas-review/1900-6162184/, no map named).
- Sight matters more than hearing here. Enemy AI "is good about using cover and grenades as effectively as you do" and enemies rappel in from above mid-fight (same review).
- Squad knowledge is verbal: the two teammates call out what they see, and the player can order them to stack on a door or hold position (same review).
- The feel is close-quarters pressure with a safe pause before each door, then a short violent room.

## 5. Vegas 2 (2008)

- Guard reactions in a room: "foes who regularly pop in and out of cover, toss grenades, or walk around behind your position", with the noted failures being guards standing in the open or running the wrong way (IGN review, https://www.ign.com/articles/2008/04/21/rainbow-six-vegas-2-review, no map named).
- Cover is breakable, and that changes AI: wood and barrels break under fire, so a guard that hides behind a crate is not safe, and "enemies know that they can still attack you if you decide to hide behind weak objects" (Destructoid hands-on, https://www.destructoid.com/hands-on-with-rainbow-six-vegas-2s-single-player/; GameSpot first impressions, https://www.gamespot.com/articles/tom-clancys-rainbow-six-vegas-2-first-impressions/1100-6184590/).
- Movement is fire and move, not a straight line: "they head to a point in a fire-and-move pattern, alternately stopping to cover teammates and running themselves" (GameSpot first impressions, same link).
- Reaction to a fight: guards take better cover when hit, and a thrown smoke grenade no longer hides the player (Destructoid, same link).
- The feel: the room answers back. A guard that is losing ground moves rather than stands.

## 6. Siege (2015)

- The AI runs the same rules as a player. It can breach walls, barricade, reinforce, place traps and ambush, and an "AI Strategy Manager" re-routes it in answer to what the player does (Ubisoft, https://www.ubisoft.com/en-us/game/rainbow-six/siege/news-updates/2XcizywHyHKAGTfsg363rI/terrohunt-returns-in-rainbow-six-siege).
- Archetypes divide the work: an Engineer builds defences, a Roamer sets ambushes and flanks, a Bomber charges and detonates. The map named in the source is the Hereford Base situation in the closed beta (Ubisoft closed beta article, https://news.ubisoft.com/en-us/article/6pIdWWNMJWpjGrezFwi1yO/rainbow-six-siege-new-operators-and-devious-white-masks-in-the-closed-beta).
- Hearing is real: White Masks "exchange intel on suspicious movements, send commands to each other", and roamers "will move towards the location of gunfire and bomber detonations" (Rainbow Six wiki, https://rainbowsix.fandom.com/wiki/White_Masks; the wiki is secondary, treat as description).
- Preparation before contact is the tension: random traps and fortifications at the start of each match make the entry point unpredictable (Critical Hit, https://www.criticalhit.net/entertainment/breaking-down-rainbow-6s-terrohunt-and-highly-intelligent-ai/).
- The AI waits for a mistake: it uses hiding spots and strikes "when you slip up, say by reloading or turning your back" (Ubisoft closed beta article, same link).
- Failure modes to avoid: aimbot accuracy and wall-banging on hard, blind milling on normal. Players report both, which says the tuning matters more than the behaviour list (Steam discussion, https://steamcommunity.com/app/359550/discussions/0/350542145689449401; player posts, read as complaint not as fact).

## 7. Extraction (2022)

- One seen enemy becomes many. An Archaean that notices the player shrieks, the shriek wakes nearby nests, and an awake nest keeps spawning until it is destroyed (Rock Paper Shotgun, https://www.rockpapershotgun.com/rainbow-six-extraction-enemy-types; GameSpot guide, https://www.gamespot.com/articles/rainbow-six-extraction-beginners-guide-15-tips-for-surviving-the-archaeans/1100-6499749/).
- The warning is a window the player can beat: an enemy about to howl shows an orange aura for about three seconds, so a fast kill stops the alarm (Outsider Gaming, https://outsidergaming.com/rainbow-six-extraction-full-archaeans-tier-list-and-tips-to-kill-each-type; secondary, treat the 3 s as approximate).
- Enemies telegraph and block: a Spiker raises an arm over its face once alerted, which costs the player the clean headshot (GameSpot Archaeans guide, https://www.gamespot.com/articles/rainbow-six-extraction-archaeans-guide-all-enemies-and-weak-points-explained/1100-6499833/).
- Environmental noise is a trap: spores burst and make the operator cough, which alerts everything near (Rock Paper Shotgun, same link).
- Tension: silence is the resource. The whole loop is to keep nests asleep, so a single mistake turns a quiet room into a wave (IGN beginner guide, https://www.ign.com/wikis/rainbow-six-extraction/Rainbow_Six_Extraction_Beginner_Tips_Guide).

## 8. What Counterfire has today (03a437a)

So the rules below can name real values and real places:

- `sim/sim_world.gd`: spotting runs every 4 ticks (`SPOT_CHECK_EVERY`), range is 550 standing, 520 crouched, 450 prone (`BASE_SPOT_STAND`, `BASE_SPOT_CROUCH`, `BASE_SPOT_PRONE`), per team per soldier (`CFSoldier.spot_timer`).
- `sim/sim_world.gd`: suppression decays at `SUPPRESS_DECAY` 7.5 per second, and every weapon carries a `suppress` value in `data/weapons.gd` (0.35 for the MP5, 1.0 for the M249).
- `sim/sim_world.gd`: units issue fire orders (`issue_fire_order`, `_clear_area_fire`), hold fire per unit (`set_unit_hold_fire`), and there are generated cover spots inside and outside every building.
- There is no hearing model, no squad knowledge model, and no reaction to a comrade's death in the AI today. Those are the three real gaps against the series.

## 9. Eight rules for Counterfire

Each is written to be testable. Each names its value, the place it would live, and the game it comes from.

1. **A shot is heard.** Every enemy soldier within 320 px of a gunshot, and not behind two intact walls, gets `alert_pos` set to the shot position within 0.25 s and moves toward it if it is not already fighting. From Rogue Spear (runners within earshot) and Siege (roamers move to gunfire). Test: fire one rifle shot in the open, count enemies whose `alert_pos` changed within 0.25 s; must equal the enemies inside 320 px with a clear or single-wall path, and no enemy outside it.

2. **Hearing pulls no walls.** An enemy may only path toward a heard position by the nav grid, never straight through a building, and a heard sound past two intact walls sets no alert. From Raven Shield (guards come running for footsteps and glass, but by rooms). Test: shot behind two walls, `alert_pos` unchanged.

3. **The first shot is a warning, not a kill.** An enemy that acquires a new target waits 0.55 s before its first shot, and that wait is cancelled if the target breaks line of sight. From Siege (the AI strikes when you slip up, and players report unfair instant kills when it does not wait) and Extraction (the 3 s howl window). Test: teleport a target into a guard's view, check the first damaging shot lands no earlier than 0.55 s, and 0 shots if the target leaves cover line within that time.

4. **Accuracy falls with range.** Hit chance is 0.45 at 150 px or less, 0.30 at 300 px, and 0.15 at 500 px, and never above 0.60 after 2 s of aim. From Rogue Spear (they rarely miss, which reviewers call too hard) and Siege (aimbot complaint on hard). Test: 200 shots at each range with a fixed seed, hit rate within 0.05 of the table, and no run above 0.60.

5. **A squad knows what one of it sees, but forgets.** When one soldier of a unit spots a target, every soldier of that unit gets the position within 0.40 s with 32 px of error, and loses it 3 s after the last sighting. From Raven Shield (they call for help and flank) and Siege (White Masks exchange intel). Test: one spotter, three deaf squadmates at 400 px with no line of sight; all three get the position inside 0.40 s, and `alert_pos` is cleared 3 s after the spotter dies or loses sight.

6. **A grenade moves a room, and the spot stays empty for a while.** Enemies within 180 px of a blast that survive leave cover and move away for 1.5 s, and no enemy takes that same cover spot for 5 s. From Raven Shield (a guard goes to look at a blast, which reads as a mistake) and Vegas 2 (guards move when they lose ground). Test: throw one grenade into a room with three enemies, all three move at least 40 px away, and no soldier occupies the spot for 5 s.

7. **A dead comrade is a report, not a berserk button.** An enemy that sees a comrade die raises its unit's alert within 0.40 s and takes cover if it has one within 60 px; it fires only if it has a clear shot at 200 px or less. From Raven Shield (guards saw a comrade fall and killed the hostage) and Vegas 2 (guards take better cover when hit). Test: kill one soldier in view of another at 300 px, the survivor's state is cover within 0.5 s and it does not fire in the next 1.0 s.

8. **Silence is a resource, and noise spends it.** A mission starts with every enemy in "idle" and no shared knowledge; the first gunshot, grenade or breach raises alert for the whole map for 8 s. From Extraction (nests stay asleep until a shriek) and Rainbow Six 1998 (the plan is the tension, and the first noise breaks it). Test: at mission start every enemy alert timer is 0; after one unsuppressed shot every enemy alert timer is above 0 for 8 s; a suppressed shot (muzzle_suppressor) raises alert only inside rule 1's radius.

## 10. What this means for the order of work

Rules 1, 3 and 5 are the ones that change how a fight feels with the least code: a hearing table, a first-shot delay and a shared knowledge table. Rules 2 and 8 depend on the map's wall data, which the nav grid already has. Rules 4, 6 and 7 are tuning on systems that exist (accuracy already lives in the weapon data, suppression already decays, cover spots are already generated).

No code or data was changed for this doc.
