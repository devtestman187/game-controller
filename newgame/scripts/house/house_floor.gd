## One floor of a player's trophy house, as plain values: which prize stands in it, the stars it was won with, and
## whether it is the last game's golden one, which counts twice and is twice as high. The house's height comes from here
## alone: with one floor a game for everybody, the taller of two houses always has more stars.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")

const STARS_LEAST := 1
const STARS_MOST := 3
## A floor's height in parts: these and one for each star.
const PARTS_BARE := 2
## The last game counts twice: its golden floor stands for this many.
const GOLDEN_COUNTS := 2

## The puzzle whose statue stands here; "" for a Rally prize (cup and car, or the car alone).
var puzzle := ""
var stars := STARS_LEAST
var golden := false


static func of(won_puzzle: String, won_stars: int, is_golden := false) -> HouseFloor:
	var made := HouseFloor.new()
	made.puzzle = won_puzzle
	made.stars = clampi(won_stars, STARS_LEAST, STARS_MOST)
	made.golden = is_golden
	return made


## How many floors it counts as.
func counts() -> int:
	return GOLDEN_COUNTS if golden else 1


func parts() -> int:
	return (PARTS_BARE + stars) * counts()


static func parts_of(floors: Array[HouseFloor]) -> int:
	var sum := 0
	for each in floors:
		sum += each.parts()
	return sum


## Equal for floors that look the same in one player's house.
func key() -> String:
	return "%s:%d:%s" % [puzzle, stars, golden]
