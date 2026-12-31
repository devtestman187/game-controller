## The trophy house's height: the taller house always has more stars, whatever the prizes, when everybody has one floor
## a game and the last game gives two.
extends "res://tests/case.gd"

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const LENGTHS: Array[int] = [3, 5, 7]
const PAIRS := 3000


func test_the_taller_house_has_more_stars_and_equal_stars_stand_level() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for games in LENGTHS:
		for i in PAIRS:
			var one := _house(games, rng)
			var other := _house(games, rng)
			var by_stars := signi(_stars(one) - _stars(other))
			var apart := Sizes.height(one) - Sizes.height(other)
			var by_height := 0 if is_zero_approx(apart) else signi(int(signf(apart)))
			if by_stars != by_height:
				check(false, "%d games: stars %d and %d, heights %s apart" % [games, _stars(one), _stars(other), apart])
				return
	check(true, "in order")


func test_a_star_more_is_a_part_more() -> void:
	eq(HouseFloor.of("", 1).parts(), 3, "one star")
	eq(HouseFloor.of("castle", 2).parts(), 4, "two stars")
	eq(HouseFloor.of("", 3, true).parts(), 10, "three stars, golden: as high as two")
	eq(HouseFloor.of("", 9).stars, 3, "no more than three")
	eq(HouseFloor.of("", 0).stars, 1, "never an empty floor")


func _house(games: int, rng: RandomNumberGenerator) -> Array[HouseFloor]:
	var floors: Array[HouseFloor] = []
	for game in games:
		var last := game == games - 1
		var won := rng.randi_range(1, 3)
		floors.append(HouseFloor.of("castle" if rng.randf() < 0.5 else "", won, last))
	return floors


func _stars(floors: Array[HouseFloor]) -> int:
	var sum := 0
	for each in floors:
		sum += each.stars * (2 if each.golden else 1)
	return sum
