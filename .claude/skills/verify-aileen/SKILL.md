---
name: verify-aileen
description: Drive Aileen and the Cursed Forest (a Godot 4.7 top-down 2D game) the way a player does, headless, and prove the result from game state. Use to confirm that a change to the menu, Settings, movement, dash, attacks, summon, enemies, HUD or run flow works in the real main scene, not only in GUT tests.
---

# Verify Aileen

Surface: a game window. It is only ever run headless (`--headless`: no window, no sound, no focus). The headless renderer draws nothing, so there are no screenshots; proof is game state read after real input. Details under Evidence.

One helper does everything: `.claude/skills/verify-aileen/scripts/verify` (written `verify` below; call it by that path from the repo root).

## Launch

```
verify up        # links the packs if missing, then imports the project (make import)
verify doctor    # read-only: Godot 4.7, packs present and not self-linked, project imported
```

The paid art packs are not in git. `verify up` links them from the main checkout when the worktree has none (`ln -sfn`: plain `ln -s` can make a self-referencing link that hangs the import, and `make guard` catches it). The link stays ignored by git. Never run this in the main checkout, which Louis may be using.

There is no server to keep running: each `verify run` starts Godot, plays, and exits. `doctor` printing `OK: ready to drive` means the project is imported and ready. A change in `src/` needs no rebuild; a new asset or `.tscn` resource needs `verify up` again.

## Doctor

Run `verify doctor` first, and again when a run fails strangely. It never starts the game. `make check` (main scene headless for about 2 s, fails on any engine error) is the quick smoke test.

## Drive

A drive script is GDScript that plays the game with real input and reads state. Copy `scripts/play.gd`:

```gdscript
extends "res://.claude/skills/verify-aileen/scripts/driver.gd"

func steps() -> void:
	await tap(KEY_ENTER)
	...
```

```
verify run .verify/scripts/my-path.gd     # any path; the script runs against the real project
```

`driver.gd` boots the real main scene (`application/run/main_scene`, the main menu) and gives you:

- `await tap(KEY_ENTER)`, `await hold(KEY_D, 0.5)`, `key(code, pressed)`: physical keys, so they hit the same `move_*`, `dash`, `summon`, `ui_*` actions as a keyboard (WASD = `KEY_W/A/S/D`, Space dash, F summon, R transform, E interact).
- `await mouse_to(screen_position)` and `await click(MOUSE_BUTTON_LEFT)`: aim and light attack (right button is the heavy attack). Screen position of a world node is `viewport.get_canvas_transform() * node.global_position`.
- `mouse_button(button, pressed)`, `pad_axis(JOY_AXIS_LEFT_X, 1.0)`, `pad_button(JOY_BUTTON_A, true)`: press and release without time, for held buttons and pad input.
- `await frames(n)`, `await wait(seconds)`, `await until(callable, timeout)` (use `until` after a scene change: the new scene appears a frame or two later).
- `find_text("New game")` finds a Button or Label by its words. `current_scene` is `MainMenu`, then `Game`; `Game.room` is the `Room` with `player`, `hud`, `summons`, and a child `TargetDummy`.
- `check(cond, message)` prints `PASS`/`FAIL` and sets the exit code; `note(label, value)` records a value; `save(name)` writes the notes and a dump of the scene tree to `$VERIFY_EVIDENCE/<name>.txt`.

Rules that cost time if forgotten:

- Do not name project classes (`Player`, `Room`, `MainMenu`) in a drive script. A `-s` script compiles before the `Audio` autoload exists, so any script that mentions `Audio` fails with `Identifier not found: Audio`. Reach nodes with `get("room")`, `get_node`, `find_child` and read properties with `get`.
- The project turns most GDScript warnings into errors (shadowed names, unused variables, `await` on something that is not a coroutine). A parse error shows as `SCRIPT ERROR` and `verify run` exits 1.
- Press keys, do not call the game's methods: calling `player.transform()` or setting `health.current` is setup, not proof. Reading is fine.
- The player moves at 80 px/s; time is real (headless runs physics at 60 Hz), so walk by `hold` seconds, then read `global_position`.

## Evidence

`verify run` keeps the full engine log in `.verify/evidence/<script>.log` and your `save(name)` file in `.verify/evidence/<name>.txt`. `.verify/` is gitignored and `down` never deletes `evidence/`.

A proof is: the `PASS` lines, the recorded state before and after the action (position, health, `dummy health`, button focus, label text, `visible` of a panel), and the stored result when the feature stores one (Settings writes `user://settings.cfg`; read it with `ConfigFile`).

Screenshots: not possible. In `--headless` the dummy renderer has no texture for the viewport (`get_viewport().get_texture().get_image()` fails with `Parameter "t" is null`). Taking a picture needs a real window (`--display-driver macos`), which would appear on Louis's screen, so it was not tried and must not be. Prove looks by state instead: node `visible`, `text`, `modulate` (the red hit flash), the `MissingArt` nodes (`grep -rn MissingArt src` lists the stand-ins), and the tree dump. Say in the report that nothing was seen on screen.

`user://` is redirected: every run gets a throwaway `HOME` under `.verify/home/`, so the real settings file and logs of Godot are never touched.

## Cleanup

```
verify down      # removes .verify/home; keeps .verify/evidence
```

A run ends by itself (script `quit()`, or after `VERIFY_TIMEOUT`, default 90 s, status 142). Nothing listens on a port. If you started a process yourself, stop it by its pid; never kill Godot by name, Louis may have the editor open.

## Features

The map of every feature and how to reach it is `features/README.md`, one file per area. `scripts/tour.gd` goes through all of them that the game reaches and asserts the state of each: `verify run .claude/skills/verify-aileen/scripts/tour.gd` (about a minute; it ends with Aileen dead). `scripts/quit.gd` drives the Quit button, which ends the process.

## Limits

- Only the Room (one arena with a dummy that shoots) exists: no overworld, encounters, runes or forms in the running game. `transform` and `interact` are bound but nothing reads them.
- No sound is checked (dummy audio driver, and most sound slots have no file).
- Gamepad is faked with `pad_axis(axis, value)` and `pad_button(button, pressed)` (joypad events with device -1); the tour uses them for walking and dashing.
- The full regression is `make qa`; use `verify` for a targeted path.
