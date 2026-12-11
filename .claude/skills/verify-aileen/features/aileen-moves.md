# Aileen: walking, aiming, dashing, getting hurt and dying

The player character. She walks in eight directions, faces where she aims, dashes through danger, flashes red and is pushed back when hit, and stops responding when her health reaches 0.

## Sub-features

- `move-walk` W, A, S, D (or the left stick) walk at 80 px per second; diagonals are not faster.
- `move-idle-walk` the sprite plays walk while moving and idle when still.
- `move-facing` the sprite flips to face left when she moves left.
- `move-aim` the aim direction follows the mouse; a right stick push beyond the threshold switches to the pad (`using_pad`), moving the mouse switches back.
- `move-dash` Space (or pad A) dashes about 48 px (about 0.15 s) in the walking direction, or the way she last moved when standing still; she cannot be hurt during the dash.
- `move-dash-cooldown` a second dash is ignored until 0.4 s after the first one ends; no dash while being pushed back.
- `hurt-flash` a hit tints the sprite red for 0.1 s.
- `hurt-knockback` a hit with knockback pushes her away from the attacker for 0.15 s.
- `hurt-iframes` after a hit she cannot be hurt again for 0.5 s.
- `hurt-health` health 10, each dummy shot takes 1; mana 10 (nothing spends it).
- `hurt-death` at 0 health she dies: no more movement or attacks, the HUD bar is empty; there is no game over screen and no restart (close the game).
- `form-animal` the R key and left trigger are meant to change her into an animal form; they do nothing in the game yet (see Systems not in the game).

## How to get to it (user POV)

- Main menu › **New game**, then the keys of the sub-features.
- Pad: left stick, right stick, A.

## Driving it with the verify driver

Preconditions: in the room (see The room); `player = current_scene.get("room").get("player")`.

- **Walk.** `await hold(KEY_D, 0.5)`: `player.global_position.x` grows by about 40 px or more; sprite `(player.get("sprite") as AnimatedSprite2D).flip_h` false. `hold(KEY_A, 0.2)` sets `flip_h` true.
- **Pad.** `pad_axis(JOY_AXIS_LEFT_X, 1.0)`, `await wait(0.4)`, `pad_axis(JOY_AXIS_LEFT_X, 0.0)`: she moves right and `player.get("using_pad")` is true; `await mouse_to(point)` sets it false.
- **Dash.** `player.connect("dashed", ...)` counts dashes; hold D, tap Space: about 56 to 60 px farther than a walk; tap Space again at once: still one dash; after 0.6 s `pad_button(JOY_BUTTON_A, true/false)` is the second.
- **Hurt.** wait under the dummy's line of fire: `player.get("health").get("current")` drops by 1 per shot, `sprite.modulate.g` is below 0.5 right after the hit (connect `hurtbox`'s `hurt` signal), the HUD health bar follows.
- **Death.** stay in the line of fire until `player.get("is_dead") == true`; hold W: position unchanged, bar value 0.
- **Proof.** `scripts/tour.gd`, `scripts/play.gd`.

## Gotchas

- The dash is slightly shorter or longer than 48 px depending on frame times: assert more than 30 px, not an exact number.
- The dummy fires straight down: dashing sideways avoids it.
- Walking speed is per second: use `hold(key, seconds)` and compare positions, not frame counts.
- Death is permanent in this build: do it last in a script.
