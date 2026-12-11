# The room

The only place to play: one arena of ground and trees with Aileen, a target dummy, a camera that follows her, and containers for shots and beasts.

## Sub-features

- `room-floor` the ground tiles (`FloorLayer`) and the trees (`TreeLayer`) from the Fairy Forest tile set.
- `room-sprites` three still copies of Aileen (`Sprite2D`, `Sprite2D2`, `Sprite2D3`) as decoration.
- `room-start` Aileen starts at (256, 256) and the dummy stands at (320, 160).
- `room-camera` the `Camera2D` under Aileen keeps her centred.
- `room-containers` `Projectiles` and `Summons` hold what is spawned.
- `room-run-state` health, mana, runes and equipment are carried to the next room through the run state (only one room exists).
- `room-display` a 640 x 360 viewport shown at 1280 x 720, integer scale, nearest filter.
- `room-missing-art` the magenta `MissingArt` stand-ins: both attack hitboxes of Aileen, the dummy's shot, the test beast, and a rune with no icon.

## How to get to it (user POV)

- Main menu › **New game**. There is no other route and no exit.

## Driving it with the verify driver

Preconditions: after New game; `room = current_scene.get("room")`.

- **Nodes.** `room.find_child("FloorLayer", true, false)`, `"TreeLayer"`, `"Projectiles"`, `"Summons"`, `"TargetDummy"`; `room.find_children("Sprite2D*", "Sprite2D", false, false).size() == 3`.
- **Positions.** `room.get("player").global_position` at the start is (256, 256); the dummy's is (320, 160).
- **Camera.** `player.find_child("Camera2D", true, false).get_screen_center_position()` is within 2 px of `player.global_position`.
- **Run state.** `current_scene.get("run_state")` is not null.
- **Display.** `ProjectSettings.get_setting("display/window/size/viewport_width") == 640`.
- **Missing art.** `grep -rn MissingArt src` lists the stand-ins; at run time `find_child("MissingArt", true, false)` on the beast and the shot.
- **Proof.** `scripts/tour.gd`.

## Gotchas

- Tile art needs the Pixel Crawler packs: without the link the room still loads but shows no tiles (`AILEEN_NO_ASSETS` skips such tests in CI).
- Positions in the scene are placeholders and may move: read them from the nodes.
- Run state is only written when the room leaves the tree, which never happens in this build.
