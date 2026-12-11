# Systems not in the game yet

Code that exists and has unit tests, but nothing the player can reach. Listed so nobody looks for it in the game.

## Sub-features

- `ng-form` animal forms: R and left trigger would swap Aileen's form for its duration, shown in the HUD with `FormName` and `TimeLeft`.
- `ng-runes` runes and the rune bag: equipping runes would fill the HUD rune row.
- `ng-equipment` equipment slots.
- `ng-arena` encounters, arenas and spawn waves, with fight music.
- `ng-hex-map` the overworld hex map.
- `ng-state-machine` a generic state machine helper.
- `ng-interact` the E key.

## How to get to it (user POV)

- Not reachable. No menu, key or level starts any of them.

## Driving it with the verify driver

- Not driven. Their behaviour is covered by the unit tests run by `make qa`.
- The tour only checks their visible traces: the rune indicator is shown and empty, the transform indicator hidden.

## Gotchas

- When one of these gets a way in, move it out of this file into its own feature file and add it to the tour.
- The run state already stores runes and equipment for the next room.
