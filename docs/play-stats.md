# Play stats of the new game

What one party's record holds, number by number. The list in `newgame/scripts/stats/stat_list.gd` is the source; a
test keeps the tables here and that list to the same keys.

Players are named by number, never by name. Nothing is sent before a yes, and a player who said no is left out apart
from anonymous round totals. Names, colorblind mode, addresses, Wi-Fi and a device's own name are never recorded. The
answer to "Was that fun?" is not sent.

A record over 60,000 bytes leaves out the lap times first, then the time buttons were held, and says so.

## Rally: each player

| Key | What it tells |
|---|---|
| `player` | the player's number |
| `place` | place at the finish |
| `laps` | laps done |
| `lapS` | each lap's time in seconds |
| `bolts` | bolts picked up |
| `wallHits` | times the wall was hit |
| `hitsGiven` | times another car was run into |
| `hitsTaken` | times run into |
| `gravelTrips` | trips into the gravel |
| `gravelS` | seconds in the gravel |
| `drift1` | drifts that reached level 1 |
| `drift2` | drifts that reached level 2 |
| `driftBoosts` | boosts after a drift |
| `pads` | speed pads |
| `jumps` | jumps |
| `puddles` | puddles hit |
| `cones` | cones hit |
| `shields` | shields used |
| `standInS` | seconds the computer drove for the player |

## Rally: each round

| Key | What it tells |
|---|---|
| `game` | which game |
| `timeS` | how long it ran, in seconds |
| `skipped` | it was skipped |
| `players` | how many people played |
| `winner` | the player who won |
| `winners` | the side that won |
| `draw` | nobody won |
| `frames` | pictures drawn, late ones and the slowest (`drawn`, `late`, `worstMs`) |
| `each` | one entry per player |
| `leads` | changes of first place |
| `gapS` | seconds between the first and second player at the finish |

## Shape Race: each player

| Key | What it tells |
|---|---|
| `player` | the player's number |
| `picked` | pieces picked up |
| `placed` | pieces placed |
| `wrong` | wrong drops |
| `wrongDist` | mean distance of wrong drops, as a share of the piece |
| `wrongDistMax` | largest distance of a wrong drop, as a share of the piece |
| `wrongDeg` | mean angle of wrong drops in degrees |
| `wrongDegMax` | largest angle of a wrong drop in degrees |
| `placeS` | median seconds from picking up to placing |
| `placeMaxS` | longest seconds from picking up to placing |
| `emptyGrabs` | Grab pressed with no piece in reach |
| `idleMaxS` | longest time without placing a piece |
| `hints` | times the hint showed where a piece goes |

## Shape Race: each round

| Key | What it tells |
|---|---|
| `game` | which game |
| `timeS` | how long it ran, in seconds |
| `skipped` | it was skipped |
| `players` | how many people played |
| `winner` | the player who won |
| `winners` | the side that won |
| `draw` | nobody won |
| `frames` | pictures drawn, late ones and the slowest (`drawn`, `late`, `worstMs`) |
| `each` | one entry per player |
| `puzzle` | which puzzle |
| `done` | the puzzle was finished |
| `leftS` | seconds left |
| `placedBySide` | pieces placed by each side |

## Touches: each player, each game

Counted on the player's own screen, under the player's `touch` and the game's name.

| Key | What it tells |
|---|---|
| `touches` | fingers put down |
| `activeMs` | milliseconds of playing |
| `presses` | presses per button |
| `pressMs` | milliseconds held per button |
| `pressMaxMs` | longest hold per button |
| `empty` | taps on nothing, per cell of a coarse grid |
| `near` | taps just beside a button |
| `slide` | fingers that slid off a button |
| `rapid` | fast repeated taps |
| `sticks` | milliseconds the stick is used (`touchMs`) and at its edge (`fullMs`) |
