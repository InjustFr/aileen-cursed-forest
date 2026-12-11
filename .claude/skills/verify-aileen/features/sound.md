# Sound and music

Volume buses and music playback exist; the project has no audio files yet, so the game is silent.

## Sub-features

- `audio-buses` three buses: Master, Music, SFX, each with a volume 0 to 1.
- `audio-save` volumes are saved to and loaded from `user://settings.cfg` (see Settings).
- `audio-music-menu` the main menu asks to play its `ambient_music`, which is empty.
- `audio-music-fade` `play_music` crossfades two players over 1 s and ignores the track already playing.
- `audio-sfx-slots` light attack, heavy attack and dash have sound slots with no file.
- `audio-combat` a fight track is meant for arenas, which are not in the game.

## How to get to it (user POV)

- Volumes: Main menu › Settings. Nothing else is audible.

## Driving it with the verify driver

- **Autoload.** `root.get_node("Audio")` exists after the first frame.
- **Volume.** `audio.call("set_volume", &"Music", 0.5)` then `audio.call("get_volume", &"Music")` is 0.5; `AudioServer.get_bus_index("SFX")` is not -1.
- **Slots.** `(player.find_child("DashSound", true, false) as AudioStreamPlayer2D).stream == null`.
- **Proof.** `scripts/tour.gd` (volumes, saved file, reload, slots).

## Gotchas

- Headless uses a dummy audio driver: no sound is heard even when a file is added; assert `stream` and bus volumes.
- The bus name for sound effects is `SFX`, the label says Sound effects.
