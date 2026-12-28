## A house keeps only the pieces it stands on: its foundation, its floors at their heights, and its roof and flag
## kinds. Pieces of floors it no longer has are dropped, so that party after party does not add up; pieces that stand
## are never made again. Counted by the pieces filed and by `pieces_made` (one for each foundation, floor or roof).
extends "res://tests/case.gd"

const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


func _floors(puzzle: String, count: int) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	for i in count:
		out.append(HouseFloor.of(puzzle, 1))
	return out


func _house() -> House:
	var house := House.new()
	await mount(house, Vector2i(200, 200))
	return house


# The filing itself is what grows, and nothing the game calls says how much of it there is.
func _filed(house: House) -> int:
	var parts: Dictionary = house.get("_parts")
	return parts.size()


func test_party_after_party_keeps_only_what_stands() -> void:
	var house := await _house()
	var look := PlayerLook.new(1, "cap")
	for round in 3:
		house.build(_floors("", 3), look, 1, true)
		# Foundation, three floors and the roof; the flag is part of the roof here.
		eq(_filed(house), 5, "three floors, round %d" % round)
		house.build(_floors("dragon", 2), look, 1, true)
		eq(_filed(house), 4, "two other floors, round %d" % round)
		house.build(_floors("", 0), look, 1, true)
		eq(_filed(house), 2, "emptied: foundation and roof, round %d" % round)


func test_what_stands_is_never_made_again() -> void:
	var house := await _house()
	var look := PlayerLook.new(1, "cap")
	house.build(_floors("", 3), look, 1, true)
	var before := house.pieces_made
	house.build(_floors("", 3), look, 1, false)
	eq(house.pieces_made - before, 0, "the same floors settled into the body")
	house.flag_apart = true
	house.build(_floors("", 3), look, 1, true)
	eq(house.pieces_made - before, 1, "only the roof without its flag")
	house.flag_apart = false
	house.gold_flag = true
	house.build(_floors("", 3), look, 1, true)
	eq(house.pieces_made - before, 2, "only the golden roof")
	var more := _floors("", 4)
	house.build(more, look, 1, true)
	eq(house.pieces_made - before, 3, "only the new floor")
