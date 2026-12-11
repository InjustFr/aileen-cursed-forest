# Aileen and the Cursed Forest

Top-down 2D pixel-art action roguelite in Godot (GDScript). Aileen, a druid, fights corrupted enemies in arena encounters with a staff (light/heavy attacks), a dash, animal transformations (bear, wolf, lynx) and summoned beasts. Between encounters the player picks the next node on a hex-grid overworld map, trading time and corruption for loot (Ship of Fools). Runes (Hades-style boons) and equipment transform abilities. Design: `doc/game-design-document.md`. Board: GitHub issues and milestones on `InjustFr/aileen-cursed-forest`, kanban in the GitHub Project https://github.com/users/InjustFr/projects/4

The architecture below is the **target**; build toward it, do not scaffold empty folders or components ahead of need.

This game is the successor of two Louis prototypes. Reuse their ideas, not their code verbatim (see "Lineage" for their known bugs):
- `~/Dev/natures-champion` (isometric, same druid concept): component nodes wired by `@export`, generic resource component for health/mana, `Stats`/form Resources, upgrade Resources carrying an optional script, strict typing, CLAUDE.md pitfalls.
- `~/Dev/CallOfTheMask` (top-down roguelite): feature-based folders, Hitbox→Health chain with `died` signal, `LevelResource`/`EnemySpawnSet` data Resources, main menu → game root → restart flow.

## App map

[APP-MAP.md](APP-MAP.md) maps every screen, HUD element, control, sound and visible thing in the game to the file it lives in.

- **Find**: when a request names a part of the game, look it up there first (grep the word on screen, or read the section), then open the file it points to. Do not explore the codebase to find the spot.
- **Update**: a change that adds, removes, renames or moves anything the player sees, presses or hears (a screen, HUD element, entity, key, sound, scene node the map names, or the file it lives in) updates `APP-MAP.md` in the same commit. If the map turned out wrong or was missing what you looked for, fix that too.

## Engine and running

- `project.godot` features say **4.5**; the installed editor is **4.7.2 standard, not mono** (`/Applications/Godot.app`). Opening in the editor may bump `config/features` and add `.uid` files: commit that on its own, never mixed with gameplay.
- `make run` runs the game, `make editor` opens the editor, `make check` runs the main scene headless ~2 s and fails on any engine error (filters the `.NET`/`dotnet` noise of the mono build). `check` only parses scripts the main scene loads (`game.tscn` is loaded through the menu's ext_resource).
- `make templates` installs the 4.7.2 export templates once per machine (SHA-512 checked; `GODOT_VERSION` in the Makefile follows `ci.yml`). `make export` then builds release `Windows Desktop` and `macOS` presets (`export_presets.cfg`) into the gitignored `build/`. Builds embed the Pixel Crawler packs (the licence allows it inside a game, not as raw files): never commit, attach or build them in CI. macOS is ad-hoc signed, Windows unsigned; no credentials in git.
- `make test` runs GUT 9.7.1 (`addons/gut/`, vendored, MIT; 9.7 is the line for Godot 4.7) headless on `test/test_*.gd` (`.gutconfig.json`); it imports first so a fresh clone works. `make qa` = check + test, run it before every commit. Tests extend `GutTest`; use `add_child_autofree` for scenes. Every new non-trivial logic (stats, rune equip/unequip, spawn weights, hex map) gets a test.
- `check` and `test` import first (`qa` imports once). Each Godot step has a timeout (`IMPORT_TIMEOUT=120`, `CHECK_TIMEOUT=60`, `TEST_TIMEOUT=120`, seconds) so a hang fails with `timeout after Ns`. `make guard` (run by import) fails on a symlink inside `PACKS` (default `assets/Pixel_Crawler`) pointing at itself, its parent or an ancestor, which hangs the import: in a worktree link the packs with `ln -sfn`, never plain `ln -s`.
- 640×360 viewport, window 1280×720, `stretch/mode=viewport`, integer scale, nearest filter. Pixel art: keep positions integer-friendly, 16 px tiles.
- Do not hand-edit `.tscn`/`.tres` beyond simple property values; the editor owns `uid`, `load_steps` and sub-resource ids. Never reference `res://.godot/imported/...` (editor drag artifact).

## Assets and licence

- Code: MIT (`LICENSE`). Original art in `assets/`: CC BY-SA 4.0 (`assets/LICENSE.md`).
- `assets/Pixel_Crawler/` (Anokolisa packs: Free Pack, Fairy Forest, Cave, …) is **gitignored on purpose**: the licence forbids redistributing the assets. `src/map/room_tileset.tres` depends on `Pixel Crawler - Fairy Forest 1.7/Assets/Tiles.png` and `Tree.png`, so a fresh clone needs the packs copied in locally.
- `assets/aileen.png` (128×64, 32 px cells) is the Aileen character sheet, outside the Pixel Crawler folder, so it is not ignored: commit it with its `.import`.

## Who decides what

Louis designs, Claude implements. Art is slower to make than code, so features never wait on it.

- **Never generate assets**: no drawn, edited, procedural or AI-made images, tiles, icons, fonts, sounds or music. Only pick files already in `assets/` (Pixel Crawler packs, or Louis's art such as `aileen.png`).
- **Art never blocks a feature.** Nothing fits → a magenta rectangle (missing-texture style) the size of the thing, in a node named `MissingArt`, so `grep -r MissingArt src` lists every spot to replace. A static image but no animation → use the static image for every state. UI uses Godot's default theme until art exists. Reference each piece of art from one place (its scene or its Resource) so swapping it is a file change, not code.
- **Never invent game loops or gameplay mechanics**: what an attack, enemy, form, summon, rune or item does, how it triggers, what it costs, and how a run flows come only from the GDD or the ticket. Missing → stop, ask Louis, label the ticket `needs design`.
- **Everything that can take a placeholder, fill it and move on**: tuning numbers (speed, damage, HP, cooldown…), hitbox and collision shapes, sizes, offsets, timings, start positions, camera settings. Put each in an `@export` or Resource field (or the scene) with a placeholder value and list them in the PR; Louis opens the project and refines them. A missing placeholder value never blocks a ticket.
- Tickets carry no mechanic until Louis writes it into them; a ticket that only waits on placeholder values is not `needs design`.

## Target layout

Feature folders under `src/`, scene next to its script, data `.tres` next to the feature that defines its Resource class:

```
src/game/            game.tscn/gd: run root (owns RunState, swaps overworld ↔ encounter), main_menu
src/entities/
  components/        shared *Component nodes (health, hurtbox, hitbox, movement, …)
  entity.gd          Entity base (CharacterBody2D): facing, shared anim switch
  player/            Aileen, player-only components, forms/ (Form resources: human, bear, wolf, lynx)
  enemies/           enemy.gd base + one folder per enemy
  summons/           companion beasts
  projectiles/       projectile.tscn/gd: enemy shot (Node2D + enemy HitboxComponent), `launch(container, at, toward, source)`
src/encounters/      Encounter / SpawnWave resources, arena scenes, spawner
src/map/             arenas' tilesets and rooms (current prototype lives here)
src/overworld/       hex map generation + view
src/runes/           Rune resource + RuneEffect scripts + .tres
src/equipment/       Equipment resource + .tres
src/ui/              hud (health, mana, runes), menus, ui/components
src/utils/           state_machine.gd and small helpers
src/audio/           Audio autoload (bus names, volumes, music crossfader `play_music`)
```

## Architecture rules

### Entities: composition, thin inheritance

- `Entity extends CharacterBody2D` holds what every body shares: `facing: Vector2`, the idle/walk/flip animation switch, death hook. `Player` and `Enemy` extend it; concrete enemies extend `Enemy`. Keeps the duplication of CallOfTheMask's `imp.gd`/`skeleton.gd` out.
- Behaviour lives in child `*Component` nodes with a `class_name`. Components get their collaborators by `@export var x: SomeComponent` (or `entity: Entity`) set in the `.tscn`; no `get_node`/`$Path` between components. The body itself owns `velocity` (no VelocityComponent blackboard: CharacterBody2D already has one).
- `ResourceComponent` is generic current/max for health **and** mana: signals `changed(current, max)` and `depleted` (emitted once). Initialise `current` from exports in `_ready`, not in a field initialiser.
- Combat: `HitboxComponent` (Area2D, deals: carries an `Attack`) entering `HurtboxComponent` (Area2D, receives) → hurtbox applies to its health `ResourceComponent`. Hurtbox owns invulnerability (`invulnerable` flag + i-frame Timer) so dash i-frames and post-hit i-frames share one path.
- `Attack` is a small data object (damage, knockback, source, tags). It passes through the attacker's modifiers before it lands, which is the hook runes use (freeze, burn, lightning…).
- State machine: tiny Callable FSM (`add_state(id, update, enter, exit)`, deferred `change_state`) from both prototypes, but it **extends RefCounted** and states are keyed by an enum, not strings. Used by player (idle/move/attack/dash) and enemies.
- Timing with `Timer` nodes or `SceneTreeTimer`, not `Time.get_ticks_msec()`.

### Data as Resources

- `Form` (Resource): sprite frames, speed, light/heavy attack definitions, hurtbox size. Human is a form too; transformation swaps the active form for a duration then restores it.
- Stats are computed: base (from the form + equipment) plus modifiers, exposed read-only. Never a getter that returns a fresh copy behind a setter that stores the base (natures-champion's `StatsComponent` bug: writes vanish, upgrades double-count).
- `Rune` / `Equipment` (Resource): stat modifiers + optional `RuneEffect` script with `on_equip(player)` / `on_unequip(player)` that connects to player signals (`attack_landed`, `dashed`, `transformed`…). Unequip must undo exactly what equip did.
- `Encounter` (Resource): arena scene + `Array[SpawnWave]`; `SpawnWave` holds weighted `enemy: PackedScene` + count. Arena emits `cleared` when the last enemy dies (count deaths, do not inspect `get_children()` timing).

### Run flow and coupling

- `Game` owns a `RunState` (seed, overworld map, corruption turn, player health/mana, runes, equipment) and passes it down to what it instantiates. **References down, signals up.** No `Global` service locator (CallOfTheMask's `Global.level.room_map` reach-ins). Add an autoload only for something truly global (audio bus manager, settings) and say why in this file.
- `Audio` is the one autoload (`src/audio/audio.gd`, no `class_name`, it would clash with the global): bus volumes are engine-global `AudioServer` state shared by the settings menu, music and every sound across scene swaps, and one owner keeps the bus names (`Audio.MUSIC`, `Audio.SFX`) in one place. Buses come from `default_bus_layout.tres`. It also loads (in `_ready`) and saves the three volumes in `user://settings.cfg` (section `audio`); `settings_path` exists so tests never touch the player's file.
- Overworld node chosen → `Game` instantiates the encounter arena with its `Encounter` data → arena `cleared` → back to the overworld. Restart = free the run subtree and build a new `RunState`.
- Spawned projectiles/effects go into a container the arena exposes, not `get_parent()` of the shooter.

## Physics layers

| Bit | Name | On it | Masks |
|---|---|---|---|
| 1 | world | tileset walls, props | — |
| 2 | player | Aileen body, summons | world, enemies |
| 3 | enemies | enemy bodies | world, player |
| 4 | player_hitbox | Aileen/summon HitboxComponents | enemy hurtboxes look at 4 |
| 5 | enemy_hitbox | enemy HitboxComponents | player hurtbox looks at 5 |
| 6 | interactable | overworld exits, chests, shops | player interact area looks at 6 |

Hurtboxes sit on no layer, they only mask the opposing hitbox layer. Use layer names in the inspector; never set `collision_layer` as a magic number in code.

## Input map

From the GDD. Keyboard: WASD (physical keys, so ZQSD on AZERTY) `move_*`, left mouse `light_attack`, right mouse `heavy_attack`, Space `dash`, E `interact`, R `transform`, F `summon`. Xbox pad: left stick move, X light, Y heavy, A dash, RB interact, LT transform, RT summon. Aim direction with the mouse on keyboard, right stick on pad. Aim is mapped: `aim_left/right/up/down` on right-stick axes 2/3 (pad-only, deadzone 0.2), mouse read by cursor position (no action). `Player.aim` is the unit direction; `using_pad` (last device used) picks the source, and a resting stick falls back to `facing`.

## Conventions

- Static typing everywhere; `project.godot` warns on untyped declarations and unsafe property/method access and call arguments. Every other GDScript warning (shadowing, unused, …) is an error (level 2 in `project.godot`; Godot has no working global treat-as-error here), so `make test` fails on it: `test/test_scripts_compile.gd` loads every script of `src/` and `test/`. Headless runs print no warnings, so lowering a level hides it from the gate. `:=` is fine when the type is inferred from a typed expression.
- One `class_name` per script, snake_case file name matching it. Components end in `Component`.
- Commits: conventional, `feat|fix|refactor|chore|doc(scope): …`. Scopes: core, player, enemies, combat, map, overworld, runes, ui, proto, design.
- Remote is GitHub (`InjustFr/aileen-cursed-forest`, **public**): use `gh`. `main` only takes PRs (ruleset: squash only, `gate` check required); the PR title becomes the commit, so write it as a conventional commit.
- CI: `.github/workflows/ci.yml` (job `gate`) downloads Godot, checks its SHA-512 and runs `make test` with `AILEEN_NO_ASSETS=1`. The Pixel Crawler packs are never in CI, so any test that needs them must `pending()` under that variable.
- Tickets: GitHub issues on the Project board (Status: Todo / In Progress / Done), read and moved through Kelta (source `aileen`; label `blocked` marks blocked work; `priority: high|medium|low` ranks; `bug` for bugs; `needs design` + `blocked` = waiting for Louis's design: he writes it into the body and removes both labels). Milestones are versions (`0.1.0 - Prototype` … `1.0.0 - Release`). An epic is an issue labelled `epic` + `blocked` (so board runs skip it) whose body checklists its child issues; each child says `Part of #<epic>`. `/ticket-pass-orchestrator` and the `ticket-pass` workflow know this project as `aileen`: gate `make qa`, PR + CI + squash-merge through `gh`, no deploy step.

## Lineage pitfalls (do not reproduce)

- natures-champion: StateMachine extends Node but never enters the tree (leak) → RefCounted. `WeaponComponent` adds a new weapon on every stats change without freeing the old one. `Array.remove_at(find(x))` with `find == -1` removes the last element. `while` loop picking a matching entry point loops forever if none matches.
- CallOfTheMask: `HealthComponent.take_damage` emits `died` again on every hit below zero and clamps after emitting. `Level` god object (generation + camera + teleport). Four copy-pasted door scripts (use one script with an exported direction).
