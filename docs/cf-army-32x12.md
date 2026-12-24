# 32 squads of 12: what holds and what is short

Measured on cf-next cc9eb44, headless, no build.

## What holds

- 32 squads a side, 12 men each: 384 men a side, 768 on the field. Every squad
  is a unit and holds 12 men (army scale suite 27/0).
- The squad picker offers 33 slots for the US army (32 squads and the armour
  slot) and 32 for the insurgent side.
- A squad card reads 12 men and the roles that deploy: "12 MEN · LEADER · LMG ·
  MARKSMAN · GRENADE · MEDIC · ENGINEER".
- The jump bar lists all 32 squads, plus 8 sector chips and GROUP, 41 chips:
  4 rows at 1280 x 720 (panel bottom 236) and 6 rows at 844 x 390 (panel bottom
  332), both on screen.
- The AI moves all 32 of its squads off the deploy line within 30 s.
- One field army step is 6.58 ms with 768 men; in contact it is 9.81 ms mean and
  19.53 ms worst of a 33.33 ms frame, 0 of 240 ticks over.

## What is short

1. Keyboard: 1 of 32 squads has a key. KEY_1 selects the player squad, KEY_2 the
   Warhorse and KEY_3 the mortar team. The other squads take a tap or a jump
   chip. This changes controls, so it waits for a yes.
2. Unit card column: 10 of 32 cards fit at 1280 x 720 and 1 of 32 at 844 x 390,
   the rest by the scroll rail. That is the raised design call on the phone
   column, not a fault.
3. Roster panel, 12 men: the panel at 844 x 390 is 242 px tall, ending at 294,
   above the hint panel at 314. Twelve rows at the 22 px touch height need
   336 px, so every man is drawn in two columns of six, 26.7 px each. Fixed on
   branch freebuff/cf-army-roster, test suite tests/run_cf_army_roster_tests.gd.
4. Save: a record holds no soldier or vehicle state, so a 768 man battle is not
   saved. Beta saves between missions only, by design.
