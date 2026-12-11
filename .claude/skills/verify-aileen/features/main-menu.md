# Main menu and starting a run

The first screen: the title and three buttons. New game starts a run in the room. This is also the only way into the game: there is no way back to the menu from the room.

## Sub-features

- `menu-title` the title **Aileen and the Cursed Forest** (`Title`).
- `menu-new-game` **New game**, focused at launch, opens the game scene, which makes a new `RunState` with a random seed and loads the room.
- `menu-settings` **Settings** hides the three buttons and shows the Settings layer (see Settings).
- `menu-quit` **Quit** ends the game.
- `menu-focus` Up and Down move focus between the three buttons; after closing Settings the focus returns to **Settings**.
- `menu-music` the menu asks the Audio autoload to play `ambient_music`; no file is set yet, so it is silent.

## How to get to it (user POV)

- Launch the game (`run/main_scene` is the menu).
- Keyboard: Up and Down, then Enter or Space; pad: D-pad or stick, then A.

## Driving it with the verify driver

Preconditions: `verify doctor` says OK; a script that extends `driver.gd` starts on the menu.

- **Look.** `current_scene.name == "MainMenu"`; `find_text("New game")`, `find_text("Settings")`, `find_text("Quit")` are Buttons; `find_text("Aileen and the Cursed Forest")` is the title Label.
- **Focus.** `(find_text("New game") as Button).has_focus()`; `await tap(KEY_DOWN)` moves it to Settings, a second Down to Quit.
- **New game.** `await tap(KEY_ENTER)`, then `await until(func() -> bool: return current_scene != null and current_scene.name == "Game")`; `current_scene.get("run_state")` is not null and `current_scene.get("room")` is the room.
- **Quit.** with Quit focused `await tap(KEY_ENTER)`: the process exits with status 0 within a frame (`scripts/quit.gd`).
- **Proof.** `scripts/tour.gd` does Look, Focus and New game; `scripts/quit.gd` does Quit; `save("name")` dumps the tree.

## Gotchas

- The scene changes a frame or two after the press: `current_scene` is briefly null. Use `until`.
- Quit ends the process, so no step after it runs: give it its own script.
- `find_text` matches the exact words.
- Nothing is visible in headless mode: proof is the node state above.
