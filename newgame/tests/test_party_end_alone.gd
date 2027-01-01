## Alone at the end of a party: the crown hangs at the height of two stars a floor, one floor more than there are games.
## A tower that reaches it gets it; a lower one is called great and the crown stays in the sky.
extends "res://tests/end_case.gd"

const HouseEnd := preload("res://scripts/house/house_end.gd")
const HouseCrown := preload("res://scripts/house/house_crown.gd")
const Layout := preload("res://scripts/house/house_layout.gd")

const LANDED_S := 3.0


# A floor of 3 stars is 5 parts, so `floors` of them are a tower of 5 * floors.
func _open(floors: int) -> bool:
	if not await _to_end([3], TV, floors):
		return false
	page.ending.set_process(false)
	await _stand()
	page.ending.advance(LANDED_S)
	return true


func _foot() -> float:
	var crown := _built("Surroundings/Crown")
	return crown.position.y - 0.2 * 3.2 * crown.scale.x if crown.visible else -1.0


func _sky_y() -> float:
	# The crown's height, a tower's toy and the gap over it.
	return HouseEnd.crown_high(_party().length) + Layout.TOY_HIGH + HouseCrown.GAP


func test_the_crown_hangs_two_stars_a_floor_one_floor_more_than_the_games() -> void:
	# 3 games: 4 floors of 4 parts of 0.656 over the foundation's 1.19, under the roof's 0.656.
	check(absf(HouseEnd.crown_high(3) - 12.342) < 0.001, "height %f" % HouseEnd.crown_high(3))
	eq([HouseEnd.reaches(16, 3), HouseEnd.reaches(15, 3)], [true, false], "at it and just under")


func test_a_tower_under_the_crown_is_great_and_the_crown_stays() -> void:
	if not await _open(1):
		return
	eq(_words("Title"), "Great tower!", "words")
	check(absf(_foot() - _sky_y()) < 0.01, "the crown in the sky: %f want %f" % [_foot(), _sky_y()])
	var camera: Camera3D = page.town.view.camera
	var seen := camera.unproject_position(_built("Surroundings/Crown").global_position + Vector3(0, 1.5, 0))
	check(seen.y > 0.0 and seen.y < 1080.0, "on the screen: %s" % seen)
	check(page.town.view.find_child("Fireworks", true, false) == null, "no fireworks")


func test_a_tower_that_reaches_the_crown_gets_it() -> void:
	# Enough floors for any length: 5 parts each, one floor more than the games.
	# Nine floors of 5 parts are over 4 * 6 for a party of 5 games.
	if not await _open(9):
		return
	eq(_words("Title"), "WWWWWWWWWW wins the party!", "words")
	var toy := _built("Lot0/Toy")
	var head := (toy.get_parent() as Node3D).position.y + toy.position.y + HouseCrown.HEAD_HIGH
	check(absf(_foot() - head) < 0.01, "on the head: %f want %f" % [_foot(), head])
