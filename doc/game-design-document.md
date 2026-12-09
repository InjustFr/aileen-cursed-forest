# Aileen and the Cursed Forest - Design Document

## Introduction

### Game Summary Pitch

Aileen is a roguelite game about a druid trying to save her forest of corruption,
battling the corrupted ennemies with her powers and companions
to get to the center of the forest  and destroy the corruption center

### Inspiration

#### Hades

Hades adds upgrades that transform the experience of a run for the player. Each
God has their specificity and collecting a boon from them on your core abilities
transforms them. With Demeter, you'll freeze your opponents or with Zeus you
can launch lightning bolts

#### Dungeons and Dragons

Dungeons and Dragons is the main inspiration of how a druid exists. It takes many
forms and different powers but one thing is common to all druids : they make one
with nature. They can transform themselves, turn into beasts or invoke power 
nature spells to achieve their goal

#### Ship of Fools

Ship of Fools provides an igenious way to progress through the game. Each round
the players choose the next location they want to got too, making other locations
inaccessible. The more the players take time on their journey, the more they loose
possible locations to darkness, making it a race again time as well.

### Player Experience

Battling through each encounter through the forest, the player will be able to
choose their next location to fight or gain an upgrade through an overworld map.
Beating the game will need the player to master the fights will planning their
journey, knowing what encounters come next and optimizing their upgrades

### Platform

The game is to be release on Windows, MacOs and Steam

### Development Software
- Godot 4 for programming
- Logic Pro for the music

### Genre

Singleplayer, Roguelite, Action

### Target Audience

The game is targeted to players interested in roguelite as well as action games
ready to rerun the game through challenging encounters, discovering and optimizing
synergies

## Concept

### Gameplay overview

The player controls a druid, Aileen, through battle encounters. A number of enemies
spawn and need to be defeated before moving to the next encounter. Between each
encounter, the player can choose their next move on a hex-grid map, trading time and corruption
for more loot or upgrades. The player will also be able to collect various upgrades
synergizing between themselve to help them beat the encounters, becoming more challenging
the more the game progresses.

### Primary Mechanics

#### Attack

The player can attack with the character's staff. They have to possible attacks:
heavy attacks or light attacks which respectively deal more damage but are slow
and deal less damage but are fast

#### Dash

The player can dash a short distance and be invulnerable during that time, allowing
to dodge attacks or get some distance between enemies and the player

#### Transformation

The player can transform into an animal for a short period of time changing their
appearance and how they interact in combat. The attacks change to fit the animal.
Some animals planned are : bear, wolf and lynx

#### Invocation

The player can invoke companion beasts to help them during combat. The beasts
can deal damage, heal or give various buffs.

### Secondary Mechanics

#### Runes

Runes are interchangeable upgrades that help the player progress through the game.
They transorm their abilities, adding effects or changing the interactions they
have through the game. A small amount of runes will be able to be stored in an
inventory, allowing the player to keep powerful runes and change builds depending
on the situation.

#### Equipment

The player will be able to buy, loot and equip some equipment like a stave to
upgrade their powers and transform their abilities. Equipement will be equipable in slots
corresponding to different parts of their characters. The player will also be able
to store some equipment in an inventory, allowing them to swap or change their
build later on depending on what they need.

## Art

### Theme inspiration

While the main colors should be nature themed using deep greens and browns,
some elements should be in contrasting colors. The forest corruption will be represented
by purple and black. Some other elements should have their own contrasting color,
like orange and red for fire.

### Design

While the background and surrounding elements can be lush and dense, the battle
arena should be clear of unnecessary decor and clutter, focusing on the main
gameplay elements like the ennemies and the character. Each gameplay element
should have one or two unique colors assigned to them allowing the player
to recognize what they are instantly.

## Audio

### Music

To add to the ambiance of the game, some instrumental music will be added. Combats should
be rhythmed by intense music composed of various drums, bass and some completing instruments.
Out of combat and in menus, the music will fade to a more softwer ambiance,
with flutes, reverb and delays, underline the forest theme of the game

### Sound Effects

To add to the crunch and satisfaction of the game, some sound effects will be added.
They will add more flare and polish as well as helping the player recognizing
certain elements of the game, like abilites and attacks. They will be a mix
of folley and electronic sound, depending on the element needing sound effects 
while being close to something realistic.

## Game Experience

### Ui

During combat, the UI will be minimal and clear UI leaving space for the player to focus on combat.
It will be composed of at least:
- health bar
- mana bar
- runes indicator

During a transform or an invocation, some elements of the UI will change to indicate the
temporary but transformative effects

All of the UI elements will be nature and mysticaly themed in accordance to the player's build.

### Controls

#### Keyboard

- Movement with WASD
- Attacks with the mouse
- Interaction with E
- Transform with R
- Summons with F
- Dash with Spacebar

#### Controller

- Movement with Left Joystick
- Attacks with X and Y
- Interaction with RB
- Summons with RT
- Transform with LT
- Dash with A

## Developpment plan

GitHub [project board](https://github.com/users/InjustFr/projects/4), [issues](https://github.com/InjustFr/aileen-cursed-forest/issues) and [milestones](https://github.com/InjustFr/aileen-cursed-forest/milestones)
