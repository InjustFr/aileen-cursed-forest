# HUD

Top left over the room: the health bar, the mana bar, the icons of equipped runes and, while transformed, the form name and its time left. It is wired to Aileen when the room loads.

## Sub-features

- `hud-health` `HealthBar` shows her current health out of 10 and follows every hit.
- `hud-mana` `ManaBar` shows her mana out of its maximum (10/10); nothing spends mana in the running game yet.
- `hud-runes` `RuneIndicator` shows one 16 px icon per equipped rune (a magenta `MissingArt` square for a rune with no icon); shown and empty because no rune can be equipped yet.
- `hud-transform` `TransformIndicator` with `FormName` and `TimeLeft`, hidden unless Aileen is in an animal form; no key reaches a form yet.
- `hud-hidden` the bars hide when there is no player to follow.

## How to get to it (user POV)

- Always on screen in the room after New game.

## Driving it with the verify driver

Preconditions: in the room; `hud = current_scene.get("room").get("hud")`.

- **Health.** `hud.get("health_bar")`: `visible`, `value == 10.0`, `max_value == 10.0`; after a hit `value` equals the player's `health.current`.
- **Mana.** `hud.get("mana_bar")`: visible, 10 of 10.
- **Runes.** `hud.get("rune_indicator")`: `visible` and `get_child_count() == 0`.
- **Transform.** `hud.get("transform_indicator").visible` is false.
- **Death.** after the last hit the health bar `value` is 0.
- **Proof.** `scripts/tour.gd` asserts all of it.

## Gotchas

- Bar sizes and margins are scene values: they are not asserted.
- Rune and transform displays are only reachable by code in this build: see Systems not in the game.
- The bars are `ProgressBar`s: read `value`, not text.
