## What a game hands back to the party. Players are named by player number; 0 is a computer car.
extends RefCounted

enum Game { RALLY, SHAPE_RACE }
## NONE: each for themself. SIDES: teams against each other. TOGETHER: everybody is one team.
enum Teams { NONE, SIDES, TOGETHER }

## The winner of a game between sides that nobody won.
const DRAW := -1

var kind := Game.RALLY
var teams := Teams.NONE
## First to last (a Rally); the one player (Shape Race alone). Includes computer cars and players who were away.
var places: Array[int] = []
## The players who were away when judged: at their own finish, or at the game's end if they had not finished.
var away: Array[int] = []
## Shape Race alone or one team together: the puzzle was finished in time.
var finished := false
## The puzzle of a Shape Race, by its id.
var puzzle := ""
## The players of each side; one team together is one side.
var sides: Array[PackedInt32Array] = []
## An index into sides, or DRAW.
var winner := DRAW
var skipped := false
