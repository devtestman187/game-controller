## The goal page's picture as plain times and heights, each a pure answer to the seconds since the page came, so that
## a late or skipped page is right at any time: three pale floors rise over each tower, the crown sinks onto one tower
## and lifts again, the floors fade and the toys glide down.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")

const FLOORS := 3
## A pale floor has one star's height: it promises no number of stars.
const HIGH := Sizes.PART * (HouseFloor.PARTS_BARE + HouseFloor.STARS_LEAST)
const RISE_AT := 0.6
const RISE_S := 0.7
const SINK_AT := 2.7
## The crown's way down, and its way up again; between them it rests on the tower.
const WAY_S := 0.5
const UP_AT := 3.5
const FADE_AT := 4.0
const FADE_S := 1.0
## "Play here" builds up to the crown: this many stars a floor, on one floor more than there are games.
const CROWN_STARS_A_FLOOR := 2


## How high that crown hangs, in a party of `games` games.
static func crown_height(games: int) -> float:
	var floors: Array[HouseFloor] = []
	for i in games + 1:
		floors.append(HouseFloor.of("", CROWN_STARS_A_FLOOR))
	return Sizes.height(floors)


## How far each floor has risen, 0 to 1, lowest first; they rise one after the other.
static func grown(t: float) -> Array[float]:
	var out: Array[float] = []
	for i in FLOORS:
		out.append(_way(t, RISE_AT + i * RISE_S, RISE_S))
	return out


## How far the toys stand over their roofs: on top of what has risen, then gliding down while the floors fade.
static func lift(t: float) -> float:
	var sum := 0.0
	for each in grown(t):
		sum += each
	return sum * HIGH * seen(t)


## How much of the pale floors is seen, 0 to 1.
static func seen(t: float) -> float:
	return 1.0 - _way(t, FADE_AT, FADE_S)


## The crown's way from its sky (0) onto a tower (1).
static func crown_down(t: float) -> float:
	return _way(t, SINK_AT, WAY_S) - _way(t, UP_AT, WAY_S)


# Eased from 0 at `from` to 1 after `long` seconds.
static func _way(t: float, from: float, long: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / long, 0.0, 1.0))
