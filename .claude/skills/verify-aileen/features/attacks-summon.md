# Attacks and the summoned beast

Aileen has two melee attacks and one summon. Their hit areas are magenta stand-ins until art exists, and no attack makes a sound yet.

## Sub-features

- `atk-light` left mouse button (or pad X): a quick swing toward the aim direction, 1 damage, short cooldown while busy.
- `atk-heavy` right mouse button (or pad Y): a slower, stronger swing, 3 damage.
- `atk-busy` a swing in progress ignores a second press.
- `atk-hit` a hit takes health from a target with a hurtbox, here the target dummy.
- `atk-sound` the light attack, heavy attack and dash each have an audio player with no sound file yet.
- `summon-beast` F (or right trigger) calls the test beast in front of her under `Summons`; it is a magenta stand-in.
- `summon-limit` one beast at a time: F again does nothing until it is gone.
- `summon-lifetime` the beast vanishes after 10 s.

## How to get to it (user POV)

- In the room: mouse buttons, F; pad X, Y and right trigger.

## Driving it with the verify driver

Preconditions: in the room, Aileen close to the dummy (`walk_to` in `scripts/tour.gd`), mouse on the dummy (`await mouse_to(canvas_transform * dummy.global_position)`).

- **Light.** `mouse_button(MOUSE_BUTTON_LEFT, true)`, then false: `player.get("light_attack").get("busy")` true two frames after the press, and after 1 s the dummy's `health.current` is 1 lower (`scripts/play.gd` uses `click`).
- **Heavy.** `await click(MOUSE_BUTTON_RIGHT, 0.2)`: 3 lower. Three heavy hits take it from 10 to 0 and it refills to 10 (the dummy's `health.changed` shows 9, 6, 3, 0, 10).
- **Summon.** `await tap(KEY_F)`: `room.find_child("Summons", true, false).get_child_count() == 1`; a second tap leaves 1; after 10 s it is 0.
- **Stand-ins.** `beast.find_child("MissingArt", true, false)` is not null.
- **Proof.** `scripts/tour.gd`, `scripts/play.gd`.

## Gotchas

- A swing must overlap the dummy: walk to within about 30 px first.
- `click` needs the mouse moved first (`mouse_to`) or it clicks where the cursor was.
- The beast does nothing except exist: no attack, no movement.
- Do not assert damage numbers from the scene; read health before and after.
