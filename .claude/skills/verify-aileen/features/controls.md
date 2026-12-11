# Keys, mouse and pad

Every action is an input action in the project; the game scripts read these, and nothing else.

## Sub-features

- `key-move` `move_up`, `move_down`, `move_left`, `move_right`: W, A, S, D; left stick.
- `key-aim` `aim_left`, `aim_right`, `aim_up`, `aim_down`: right stick only; the mouse aims otherwise.
- `key-light` `light_attack`: left mouse button; pad X.
- `key-heavy` `heavy_attack`: right mouse button; pad Y.
- `key-dash` `dash`: Space; pad A.
- `key-summon` `summon`: F; right trigger.
- `key-transform` `transform`: R; left trigger (no script reads it).
- `key-interact` `interact`: E; pad right bumper (no script reads it).
- `key-ui` `ui_accept` (Enter, Space, pad A) presses a focused button; Up and Down move focus; Left and Right change a slider; Esc closes Settings.

## How to get to it (user POV)

- Keyboard and mouse, or a pad, as soon as the game runs. The menu and the game both take both.

## Driving it with the verify driver

- **Exist.** `InputMap.has_action(name)` for each name above, and `InputMap.action_get_events(name).size() >= 1`.
- **Press.** `await tap(KEY_x)`, `await hold(KEY_x, seconds)`, `await click(button, seconds)`, `pad_axis(axis, value)`, `pad_button(button, pressed)` from `driver.gd` send real input events.
- **Proof.** `scripts/tour.gd` checks every action exists and uses keys, mouse and pad.

## Gotchas

- Keyboard events use `physical_keycode`: send the same.
- The pad events are sent as joypad events with device -1: no real pad is needed.
- `transform` and `interact` are bound but unused: pressing them changes nothing.
