# Settings

A layer of the main menu with three volume sliders, Master, Music and Sound effects, in 5 percent steps with their percentage. Changes apply at once and are saved between launches in `user://settings.cfg`.

## Sub-features

- `settings-open` **Settings** hides the menu buttons and shows the layer, focus on the Master slider.
- `settings-volume` Left and Right change the focused slider, its percentage label and the matching audio bus at once.
- `settings-focus` Up and Down move between **Master**, **Music**, **Sound effects** and **Back**.
- `settings-back` the **Back** button, or Esc, hides Settings and shows the menu with **Settings** focused.
- `settings-save` each change writes `[audio]` with `Master`, `Music` and `SFX` as numbers from 0 to 1.
- `settings-load` the saved volumes are applied when the game starts and shown when Settings opens.

## How to get to it (user POV)

- Main menu, **Settings** (Down from New game, then Enter or A).
- Close with **Back**, Esc, or B on a pad (`ui_cancel`).

## Driving it with the verify driver

Preconditions: on the main menu; `settings = current_scene.get("settings_menu")`.

- **Open.** `await tap(KEY_DOWN)`, `await tap(KEY_ENTER)`; `settings.visible` is true and `current_scene.get("main_panel").visible` is false.
- **Labels.** `find_text("Master", settings)`, `"Music"`, `"Sound effects"`, `"Back"`; the percentages are `settings.get("master_value").text` (and `music_value`, `sfx_value`), `100%` at first.
- **Change.** `await tap(KEY_LEFT)` twice on Master: `90%`; Down then Left: Music `95%`; Down and Left three times: Sound effects `85%`.
- **Back.** Down to **Back**, `await tap(KEY_ENTER)`: `settings.visible` false, the panel visible, `find_text("Settings")` focused. Esc does the same from any slider.
- **Stored result.** `ConfigFile.new().load("user://settings.cfg")` is OK; `get_value("audio", "Master")` is 0.9, `"SFX"` 0.85. The file is in the throwaway `HOME`.
- **Load.** write a value with `ConfigFile`, call `root.get_node("Audio").call("load_settings")`: `get_volume(&"Music")` returns it.
- **Proof.** `scripts/tour.gd`.

## Gotchas

- The bus keys are `Master`, `Music` and `SFX` (upper case SFX).
- Each run starts with 100 percent because `HOME` is fresh.
- There is no audible check: the audio driver is a dummy.
- Do not name `Audio` in a script as a class; use `root.get_node("Audio")`.
