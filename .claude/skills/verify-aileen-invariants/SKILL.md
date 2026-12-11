---
name: verify-aileen-invariants
description: Checks the promises of Aileen's fights (safe while dashing, one hit per swing, nothing after death, human again after a form) and of her runes and equipment (nothing lost, doubled or left on). Run it before finishing any change to player.gd, hurtbox_component.gd, hitbox_component.gd, melee_attack_component.gd, resource_component.gd, summon_component.gd, projectile.gd, a Form, anything in src/runes or src/equipment, room.gd or run_state.gd.
---

# Verify Aileen's invariants

```sh
.claude/skills/verify-aileen-invariants/run.sh
```

About 20 seconds. One part only: `run.sh fight` or `run.sh build`. `SEEDS=200 run.sh fight` plays more fights (40 by default). Set `GODOT` if Godot is not in `/Applications`.

It copies the game's code to a temporary folder under the gitignored `.godot/` and runs it there with Godot headless and a throwaway `HOME`: no window, no sound, no Pixel Crawler packs needed, and neither the project's import cache nor Louis's saved settings are touched.

## What is checked

| Run | Promise | Covers | How far |
| --- | --- | --- | --- |
| `fight` | Health goes down by exactly the hits that land, never during the safe time after a hit and always outside it. If not, the player dies of hits she dodged, or never dies. | `HurtboxComponent`, `ResourceComponent`, `Projectile`, `Player._on_hurt()` | 40 fights of 900 random frames with the real player scene and real shots, at 20, 30, 60 and 144 drawn frames a second |
| `fight` | A dash is safe until it ends. If not, dodging hurts. | `Player._try_dash()`, `HurtboxComponent.start_invulnerability()` | The same fights, at 60 frames a second only (see D1) |
| `fight` | A swing hits each enemy in reach exactly once, and nothing stays armed after it. | `MeleeAttackComponent`, `HitboxComponent` | The same fights, with a target always in reach and random animal forms |
| `fight` | After its time, a form leaves Aileen exactly as she was; after death, she does not move, dash, swing or summon. | `Player.transform()`, `revert()`, `_apply_form()`, `_on_depleted()`, `SummonComponent` | The same fights, then 240 frames with no key pressed |
| `build` | What Aileen wears, her bag, her health and her mana follow her from room to room, and taking off a rune or an item undoes all it did. If not, a run loses runes, or keeps bonuses it no longer has. | `Equippable`, `Rune`, `Equipment`, `RuneEffect`, `RuneInventory`, `Room`, `RunState`, the HUD's runes and health bar | 200 runs of 80 random actions, compared with a plain list of what she wears |

The seeds are fixed and named in every failure.

## Known findings

The game does this today. Each prints `KNOWN … still there`, and turns red with "no longer happens" once fixed. Then delete its block (`_known_traps()` or the D1 line in `fight.gd`) and check the promise for good where it says.

- **D1** On slow frames, the safety of a dash ends before the dash: the dash counts physics frames, the safety (`HurtboxComponent._iframe_timer`) counts drawn ones. At 20 frames a second, a shot can hurt in the last two of nine frames. Once fixed: set `_strict_dash` to true in `ring.gd`.
- **S1** Every second light swing on the dummy does nothing: a swing can start every 0.35 s, the dummy is safe for 0.5 s after a hit. Numbers are Louis's to choose.
- **F1** A form without a light or heavy attack keeps the one of the form before, so it depends on the order of transformations (`_apply_form()`). No such form exists yet.
- **F2** A swing started in the physics frame of a transformation can touch nothing: `MeleeAttackComponent.cancel()` switches the shape off at the end of the frame, after the swing switched it on. Not reachable until a key transforms.
- **B1** `RuneInventory.add()` takes a rune that is already worn: it is then in the bag too, and can be neither worn nor taken off from there. `build` never does it; once fixed, remove that exception in `_step()`.
- **B2** Taking off a rune that raised `max_value` leaves health above its maximum (15 of 10); the next hit of 1 costs 5. `ResourceComponent` only clamps `current` when it changes.

## Reading a result

- **`FAIL fight at 60 fps, seed 3, frame 120: …`**: that seed at that speed replays the same fight. Print what you need in `check()` of `ring.gd` around that frame. Is the sentence true of the game? Follow the keys and timers in `player.gd` before touching the check.
- **Only at 20 or 144 frames a second**: a timer that counts drawn frames against something that counts physics frames.
- **Off by one frame**: the engine reports a touch one physics frame after it happens, and `_slack` allows for drawn frames. If a new check needs more, say why here; never raise `_slack` to make a red check green.
- **`FAIL build, run 2, step 31, after store: …`**: the action named broke what the sentence says. The list on the test's side is `_worn`, `_bag` and `_slots`.
- **`did not finish cleanly`** with a `SCRIPT ERROR`: a name the checks use changed (`_dashing`, `_dash_timer`, `_phase`…). Update the check.
- **`FAIL … no longer happens`**: fixed, or the scenario no longer runs. Read it to tell which.

Never change a promise to make it pass. If Louis decides a new rule (attacks go through a dash, a form keeps its safety…), change the promise and say so.

## When the game changes on purpose

- A new action of the player: add its key to `KEYS` in `ring.gd`.
- A new enemy attack: launch it in `_shoot()`.
- A new thing to wear or carry: add it to `_make_loot()` and `_step()` in `build.gd`.

Last confirmed against commit `f781976`. Before you trust a pass, look at what moved since:

```sh
git log --oneline f781976.. -- src/entities src/runes src/equipment src/game src/map src/ui/hud
```

Move the commit forward only after reading those changes and confirming that the checks still describe the game.

## Not covered

- **The room, its walls and the dummy scene**: they need the Pixel Crawler packs. The fights use an empty field and real shots.
- **Real time**: the frame rate is fixed for a whole fight; a game that stutters is only approached by the 20 frames a second run.
- **Left out as already tested**: the arena's `cleared`, spawn weights, hex coordinates, `StateMachine`, volumes, music. Note for the encounter ticket: an arena with no enemy to spawn is never cleared, and one that adds its waves one after the other is cleared at the end of the first.
- **An attack that stays on Aileen** hurts once: touching is what hurts, not staying in contact. It is the game's behaviour with shots; decide it when an enemy that hurts by contact comes.
