# The screen fit suite fails on a script error

`tests/run_cf_screen_fit_tests.gd` used to only count tap boxes that end off the
screen. A draw that hits a script error still returns, so the boxes stayed where
they were, the counts stayed green, and a red draw read as a green build. That
is how the C3 split shipped `_draw_text_button` reading `float(v.size)` in
`ui/cf_battle_draw.gd`: `v` is the CFGameUI node, `v.size` is a Vector2, so the
draw errored 72 times and the label size was wrong, and the suite still passed.

## The guard

The suite now draws every screen once more in a child process of itself
(`OS.execute` with `-- fit-probe`) and counts the lines the engine printed with
`SCRIPT ERROR` in them. Any script error fails the suite, and so does a child
that does not exit clean.

Checked both ways: with the shadowed `size` put back the suite fails with
`drawing every screen prints no script error [72]` and exits 1; with the fix it
reports 0 and exits 0.

## The fix

`CFBattleDraw._draw_text_button` takes the font size as its own `size` argument
and now uses it. Every other moved function in the C3 split was checked for a
parameter or local with the node's name: one shadow, this one, and no other.
