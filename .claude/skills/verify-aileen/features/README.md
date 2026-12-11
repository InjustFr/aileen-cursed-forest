# Aileen verification map

Read `../SKILL.md` first (how to launch, drive and clean up), then open the file for the area: each has `Sub-features`, `How to get to it (user POV)`, `Driving it with the verify driver` and `Gotchas`.

## Baseline

- Every drive starts on the main menu (`MainMenu`) with default settings, in a throwaway `HOME`.
- The game is one room: Aileen at (256, 256), a target dummy at (320, 160) that fires straight down every 1.5 s, a HUD with health and mana bars. Aileen has 10 health, the dummy 10 and refills at zero.
- Nothing is seen on screen: every proof is state (see Evidence in `SKILL.md`).
- `../scripts/tour.gd` goes through every feature below that the game reaches and asserts its state: `verify run .claude/skills/verify-aileen/scripts/tour.gd`. `play.gd` is the short path (menu, New game, move, dash, attack, summon); `quit.gd` is the Quit button.

## Features by area

- [Main menu and starting a run](./main-menu.md): title, New game, Settings, Quit, focus, menu music, new run state.
- [Settings](./settings.md): Master, Music, Sound effects sliders and percentages, Back, Esc, saved volumes, user://settings.cfg.
- [HUD](./hud.md): health bar, mana bar, rune indicator, transform indicator (form name, time left).
- [The room](./room.md): floor, trees, three still Aileen copies, camera, Projectiles, Summons, run state, 640 x 360 display, missing art stand-ins.
- [Aileen: walking, aiming, dashing, getting hurt and dying](./aileen-moves.md): walk, idle, facing, aim mouse and right stick, dash, dash cooldown, red hit flash, knockback, invulnerability frames, health, mana, death.
- [Attacks and the summoned beast](./attacks-summon.md): light attack, heavy attack, hits, summon F, one beast, 10 s lifetime, attack sounds.
- [The target dummy and its shots](./enemies.md): dummy health and refill, projectile every 1.5 s, shot speed and lifetime, shot damage.
- [Keys, mouse and pad](./controls.md): move, aim, light attack, heavy attack, dash, summon, transform, interact, ui_accept.
- [Sound and music](./sound.md): Master, Music, SFX buses, saved volumes, menu music, music fade, sound slots without files.
- [Systems not in the game yet](./not-in-game.md): animal form, runes, equipment, arena and encounters, fight music, hex map, state machine, interact.

## Not driven

- Quit is driven in its own script (`quit.gd`), not in the tour, because it ends the process.
- Sounds, art and layout cannot be seen or heard headless: only nodes and values are asserted.
- Real pad hardware (events are injected), window resize and fullscreen.
- Everything in `not-in-game.md`.
