# Counterfire civilian count chip: zero, lost and over-limit

Job: the civilian count chip at zero, at lost and at over-limit, on both
canvases, in the normal, pressed and hot states, with a manifest that names each
piece for the hooks to load.

Same plate, mark and size rules as the accepted chip (`art/cfcivchipbar`,
`art/cfcivpressedchip`). The size follows the label and the font scale only, so
one count never changes size between states.

## Counts

| count | label | text | edge | mark |
|---|---|---|---|---|
| zero | CIVILIANS 0 | `#948f7e` muted, 6.02:1 on the bar | `#6e6b57` at 150, plain | civilian_32 |
| lost | CIVILIANS 5 | `#c96a5c` red, 5.29:1 | `#c96a5c` full, 1 px | civilian_lost_32 |
| over | CIVILIANS 9/6 | `#c96a5c` red, 5.29:1 | `#c96a5c` full, 1 px | civilian_lost_32 |

The over-limit label shows the count and the mission limit, so the red reads as
"over the limit" and not "already lost". It is the only wider chip: 131 px
against 119 at 1280, 162 against 146 at 1080. The chip is placed 12 px left of
MAP at both canvases, so the extra 12 or 16 px eats empty bar. Clearance to the
objective line stays 763 px at 1280 and 532 px at 1080 with the longest
objective text.

## States

| state | plate | edge | label | when |
|---|---|---|---|---|
| normal | `#10120f` at 219 | per count | per count | the bar look today |
| pressed | `#221e16` at 240 | `#c9a25a` full | `#c9a25a` amber, 8.17:1 | the detail panel is open |
| hot | `#1e1e1a` at 240 | `#f4f7f9` bone full | `#f4f7f9` bone, 18.12:1 | the count just changed, 300 ms |

The pressed look is the accepted `art/cfcivpressedchip` look, kept for all three
counts so the panel-open state never depends on the count. The hot look lifts one
step and takes the bone edge, so a count change reads at a glance on sand,
asphalt and the dark bar alike.

## Sizes

| canvas | font | zero | lost | over | bar row |
|---|---|---|---|---|---|
| 1280x720 | 1.0 | 120x40 | 119x40 | 131x40 | top bar 50, chip y 5 |
| 1080x608 | 1.3 | 146x42 | 146x42 | 162x42 | top bar 50, chip y 4 |

Every state of one count is the same size as its normal state, checked in the
manifest (`one_size_per_count`).

## Hooks

    civ_chip_zero_normal    civ_chip_zero_pressed    civ_chip_zero_hot
    civ_chip_lost_normal    civ_chip_lost_pressed    civ_chip_lost_hot
    civ_chip_over_normal    civ_chip_over_pressed    civ_chip_over_hot

each at `_1280.png` and `_1080.png`. The bar rows are `civ_bar_over_normal`,
`civ_bar_zero_pressed` and `civ_bar_lost_hot`.

## Files

    art/cfcivhudzero/civchip_<count>_<state>_<canvas>.png   18 chips
    art/cfcivhudzero/civbar_<count>_<state>_<canvas>.png   3 bar rows per canvas
    art/cfcivhudzero/contact_civchip_zero_1280.png         3 x 3 grid, 1280 sizes
    art/cfcivhudzero/contact_civchip_zero_1080.png         3 x 3 grid, 1080 sizes
    art/cfcivhudzero/cfcivhudzero_manifest.json            hooks, sizes, colours, contrast

## Build

    cd tools/art_cf_civ_hud_zero
    python3 gen_zero.py
