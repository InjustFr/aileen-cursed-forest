# The target dummy and its shots

The only enemy: a dummy that cannot move, takes hits and fires at Aileen.

## Sub-features

- `dummy-body` the `TargetDummy` stands in the room with 10 health.
- `dummy-hurt` it takes damage from Aileen's attacks and from nothing else.
- `dummy-refill` at 0 health it refills to 10 and keeps standing.
- `dummy-fire` every 1.5 s it fires a `Projectile` straight down into `Projectiles`.
- `shot-fly` a shot moves at 120 px per second, dies at 5 s, on a wall or tree, or on Aileen.
- `shot-hit` a shot that lands takes 1 health from Aileen (see Aileen: walking...).
- `shot-art` the shot is a magenta `MissingArt` rectangle.

## How to get to it (user POV)

- Always in the room; stand under it to be shot at, attack it to hurt it.

## Driving it with the verify driver

- **Dummy.** `room.find_child("TargetDummy", true, false)`; `dummy.get("health").get("current")`; connect `changed` to log values.
- **Shots.** walk to x of the dummy and below it (`walk_to(player, dummy.global_position + Vector2(0, 40))`): `await until(func() -> bool: return projectiles.get_child_count() > 0, 4.0)`; `projectile.find_child("MissingArt", true, false)` is not null.
- **Hit.** `await until(func() -> bool: return health.get("current") < 10, 8.0)`.
- **Proof.** `scripts/tour.gd`, `scripts/play.gd`.

## Gotchas

- It only fires straight down: stand under it, not beside it.
- A shot disappears a frame after landing: check `Projectiles` count before it lands.
- Standing still the whole run kills Aileen in about 15 s.
