# Aileen app map

Where each thing you see, press or hear in the game lives in the code. Read it when someone names a part of the game ("the health bar", "the dash", "the dummy's shots"), then open only the file in that row.

**Any change to what the player sees, presses or hears updates this file in the same commit** (rule in [CLAUDE.md](CLAUDE.md)).

How to read it:

- Paths are relative to `src/`, unless they start with `test/`, `assets/`, `doc/` or name a file at the repository root.
- `Name` in backticks is a node of the scene, or a variable or function of the script, in the file of that row. `.tscn` holds looks, positions and values set in the editor; `.gd` holds behaviour.
- **Bold** = the words on screen.
- **[not in game]** marks code that exists and is tested but that nothing in the running game reaches yet.
- What a thing should do is in `doc/game-design-document.md`; this file only says where it is.

## Contents

1. [Words for things](#words-for-things)
2. [Main menu](#main-menu)
3. [Settings](#settings)
4. [HUD](#hud)
5. [The room](#the-room)
6. [Aileen](#aileen)
7. [Enemies and shots](#enemies-and-shots)
8. [Summoned beast](#summoned-beast)
9. [Keys and pad](#keys-and-pad)
10. [Sound and music](#sound-and-music)
11. [Systems without a screen yet](#systems-without-a-screen-yet)
12. [Missing art](#missing-art)
13. [From launch to a fight](#from-launch-to-a-fight)

## Words for things

| You may say | It is | Start at |
| --- | --- | --- |
| title screen, start screen | Main menu | `game/main_menu.tscn` |
| options, volume | Settings | `ui/settings/settings_menu.tscn` |
| interface, bars, top left | HUD | `ui/hud/hud.tscn` |
| map, arena, level, forest | The room | `map/room.tscn` |
| hero, druid, character | `Player` | `entities/player/player.tscn`, `entities/player/player.gd` |
| form, animal, transformation | `Form` | `entities/player/forms/form.gd` |
| beast, pet, companion | `Summon` | `entities/summons/summon.gd` |
| dummy, scarecrow | `TargetDummy` | `entities/enemies/target_dummy/target_dummy.tscn` |
| bullet, shot | `Projectile` | `entities/projectiles/projectile.tscn` |
| run, save of the run | `RunState` | `game/run_state.gd` |
| pink or magenta square | Missing art | [Missing art](#missing-art) |

## Main menu

`game/main_menu.tscn`, the first scene. Logic: `game/main_menu.gd`. Test: `test/test_main_menu.gd`.

| On screen | Node | Does |
| --- | --- | --- |
| **Aileen and the Cursed Forest** | `Title` | |
| **New game** (focused at the start) | `NewGame` | `_on_new_game_pressed`: opens `game/game.tscn` |
| **Settings** | `Settings` | `_on_settings_pressed`: hides the buttons, opens [Settings](#settings) |
| **Quit** | `Quit` | `_on_quit_pressed` |

## Settings

`ui/settings/settings_menu.tscn`, a layer of the main menu. Logic: `ui/settings/settings_menu.gd`. Test: `test/test_settings_menu.gd`.

| On screen | Node | Does |
| --- | --- | --- |
| **Settings** title | `Title` | |
| **Master**, its slider and percentage | `MasterSlider`, `MasterValue` | `_on_volume_changed`, kept by `audio/audio.gd` (`save_settings`) |
| **Music** | `MusicSlider`, `MusicValue` | same |
| **Sound effects** | `SfxSlider`, `SfxValue` | same |
| **Back**, or Esc | `Back` | `_close` |

## HUD

`ui/hud/hud.tscn`, top left, over the room. `ui/hud/hud.gd` only holds its parts; `map/room.gd` (`_ready`) connects them to the player. Test: `test/test_hud.gd`.

| On screen | Node | Logic |
| --- | --- | --- |
| Health bar | `HealthBar` | `ui/components/resource_bar.gd` |
| Mana bar | `ManaBar` | `ui/components/resource_bar.gd` |
| Icons of the equipped runes, hidden with no player | `RuneIndicator` | `ui/hud/rune_indicator.gd` (`_rebuild`) |
| Name of the animal form and its time left, only while transformed | `TransformIndicator`, `FormName`, `TimeLeft` | `ui/hud/transform_indicator.gd` (`_show_form`) |

Bar sizes and margins are in `ui/hud/hud.tscn`.

## The room

`map/room.tscn`, the only place to play. Logic: `map/room.gd`. Tests: `test/test_room.gd`, `test/test_room_run_state.gd`.

| On screen | Node or file |
| --- | --- |
| Ground | `FloorLayer`, tiles in `map/room_tileset.tres` |
| Trees | `TreeLayer`, tiles in `map/room_tileset.tres` |
| The three still copies of Aileen | `Sprite2D`, `Sprite2D2`, `Sprite2D3` |
| Where Aileen and the dummy start | position of `Player` and `TargetDummy` |
| Camera following Aileen | `Camera2D`, child of `Player` |
| Where shots and beasts are placed in the tree | `Projectiles`, `Summons` |
| Health, mana, runes and equipment carried from one room to the next | `map/room.gd` (`_ready`, `_exit_tree`), kept in `game/run_state.gd` |

Window size, pixel scaling: `[display]` in `project.godot`.

## Aileen

Scene `entities/player/player.tscn`, script `entities/player/player.gd`. Her numbers per form (speed, attacks, hitbox size) are in `entities/player/forms/human.tres`, not in the script.

| What you see | File and anchor | Test |
| --- | --- | --- |
| Her picture and its frames | `entities/player/forms/human.tres` (`SpriteFrames`), image `assets/aileen.png` | `test/test_player_visuals.gd` |
| Walk or idle, facing left or right | `entities/entity.gd` (`update_animation`) | `test/test_entity.gd` |
| Walking; speed | `player.gd` (`_physics_process`); `speed` in `human.tres` | `test/test_player_movement.gd` |
| Aiming, mouse or right stick | `player.gd` (`update_aim`, `using_pad`) | `test/test_player_aim.gd` |
| Light attack | `LightAttack` and `Hitbox` in `player.tscn`; timing in `entities/components/melee_attack_component.gd`; numbers in `human.tres` (`light`) | `test/test_player_light_attack.gd` |
| Heavy attack | `HeavyAttack` and `HeavyHitbox` in `player.tscn`; same component; numbers in `human.tres` (`heavy`) | `test/test_player_heavy_attack.gd` |
| Dash: distance, time, cooldown, direction | `player.gd` (`_try_dash`, `dash_distance`, `dash_cooldown`) | `test/test_player_dash.gd` |
| Red flash and push when hit | `player.gd` (`_on_hurt`, `hit_flash_color`, `knockback_duration`) | `test/test_player_hit.gd` |
| Safe time after a hit or during a dash | `entities/components/hurtbox_component.gd` (`iframe_duration`, `start_invulnerability`) | `test/test_combat_components.gd` |
| Health and mana amounts | `Health` and `Mana` in `player.tscn`, `entities/components/resource_component.gd` | `test/test_player_health.gd`, `test/test_player_mana.gd` |
| Death: she stops, nothing follows yet | `player.gd` (`_on_depleted`, signal `died`) | `test/test_player_health.gd` |
| Animal form: swap, time left, return [not in game] | `player.gd` (`transform`, `revert`, `_apply_form`); a form is a `.tres` of `entities/player/forms/form.gd`, its attacks `entities/player/forms/form_attack.gd` | `test/test_player_form.gd` |

How a hit works: a `HitboxComponent` (`entities/components/hitbox_component.gd`) carries an `Attack` (`entities/components/attack.gd`: damage, knockback) into a `HurtboxComponent`, which lowers a `ResourceComponent`.

## Enemies and shots

| What you see | File and anchor | Test |
| --- | --- | --- |
| The target dummy: picture, size, health, how often it fires | `entities/enemies/target_dummy/target_dummy.tscn` | `test/test_target_dummy.gd` |
| It fires, its health refills at zero | `entities/enemies/target_dummy/target_dummy.gd` (`fire`, `_refill`) | same |
| Its shot: look, size, damage | `entities/projectiles/projectile.tscn` | `test/test_projectile.gd` |
| Its shot: speed, lifetime, what stops it | `entities/projectiles/projectile.gd` | same |
| Base of every enemy | `entities/enemies/enemy.gd` | |

## Summoned beast

| What you see | File and anchor |
| --- | --- |
| The test beast: look, health | `entities/summons/test_summon/test_summon.tscn` |
| How long it stays, how it leaves | `entities/summons/summon.gd` (`lifetime`, `_vanish`) |
| How many at once, where it appears | `entities/components/summon_component.gd` (`max_active`, `spawn_offset`); set on `SummonComponent` in `entities/player/player.tscn` |

Test: `test/test_summon.gd`.

## Keys and pad

Bindings: `[input]` in `project.godot`. Checked by `test/test_project_config.gd`.

| Action | Keyboard and mouse | Xbox pad | Read in |
| --- | --- | --- | --- |
| `move_up`, `move_down`, `move_left`, `move_right` | WASD (ZQSD on AZERTY) | Left stick | `entities/player/player.gd` |
| `aim_up`, `aim_down`, `aim_left`, `aim_right` | Mouse position | Right stick | `entities/player/player.gd` |
| `light_attack` | Left click | X | `entities/player/player.gd` |
| `heavy_attack` | Right click | Y | `entities/player/player.gd` |
| `dash` | Space | A | `entities/player/player.gd` |
| `summon` | F | RT | `entities/player/player.gd` |
| `transform` | R | LT | [not in game] no script reads it |
| `interact` | E | RB | [not in game] no script reads it |
| `ui_accept` (press a menu button) | Enter, Space | A | the engine |

## Sound and music

| What you hear | File and anchor |
| --- | --- |
| Volumes, saved between launches | `audio/audio.gd` (`set_volume`, `load_settings`, `save_settings`); the buses are in `default_bus_layout.tres` |
| Change of music with a fade | `audio/audio.gd` (`play_music`) |
| Menu music | `ambient_music` of `game/main_menu.gd`, no file set yet |
| Fight music, and back to calm when it is won [not in game] | `encounters/arena.gd` (`combat_music`, `ambient_music`) |
| Attack and dash sounds | `LightAttackSound`, `HeavyAttackSound`, `DashSound` in `entities/player/player.tscn`, no file set yet |
| The dummy's shot | `ShotSound` in `entities/enemies/target_dummy/target_dummy.tscn`, no file set yet |

Tests: `test/test_audio.gd`, `test/test_sfx.gd`, `test/test_arena_music.gd`.

## Systems without a screen yet

All [not in game], except that `RunState` already stores runes and equipment.

| System | File | Test |
| --- | --- | --- |
| Hex overworld map | `overworld/hex_map.gd`, `overworld/hex_coord.gd` | `test/test_hex_map.gd`, `test/test_hex_coord.gd` |
| Fights in waves, arena won | `encounters/encounter.gd`, `encounters/spawn_wave.gd`, `encounters/spawner.gd`, `encounters/arena.gd` | `test/test_encounter.gd` |
| Runes and their effects | `runes/rune.gd`, `runes/rune_effect.gd`, shared with equipment `runes/equippable.gd` | `test/test_runes.gd` |
| Rune bag (3 places) | `runes/rune_inventory.gd` | `test/test_rune_inventory.gd` |
| Equipment by slot | `equipment/equipment.gd` | `test/test_equipment.gd` |
| State machine for enemies | `utils/state_machine.gd` | `test/test_state_machine.gd` |

## Missing art

A magenta rectangle is a stand-in, in a node named `MissingArt`: `grep -rn MissingArt src`. Today: both of Aileen's attacks (`entities/player/player.tscn`), the shot (`entities/projectiles/projectile.tscn`), the test beast (`entities/summons/test_summon/test_summon.tscn`), and a rune with no icon (`ui/hud/rune_indicator.gd`).

## From launch to a fight

1. `project.godot` starts `game/main_menu.tscn`.
2. **New game** opens `game/game.tscn`; `game/game.gd` makes a new `RunState` with a random seed.
3. It loads its `arena` scene, today `map/room.tscn`, and hands it the `RunState`.
4. `map/room.gd` equips the player and connects the HUD.
5. To change the place the game starts in: `arena` in `game/game.tscn`.
