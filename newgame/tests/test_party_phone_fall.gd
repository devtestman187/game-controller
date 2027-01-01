## The last game's tall golden floor falling into a phone's house, posed on a house built here. A house of an old floor
## and the golden floor of 2 stars: feet at 1.19 and 1.19 + 3 * 0.656 = 3.158, the roof at 3.158 + 8 * 0.656 = 8.406.
## The fall is of group 1, so it starts at 1.6 s, and the floor travels 0.7 of its 1 s turn.
extends "res://tests/case.gd"

const Fall := preload("res://scripts/party/screens/phone_fall.gd")
const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const NEAR := 0.01
const EYE := Vector3(0, 8, 20)


func _floors() -> Array[HouseFloor]:
	return [HouseFloor.of("", 1), HouseFloor.of("", 2, true)]


func _house() -> House:
	var house := House.new()
	await mount(house, Vector2i(200, 200))
	house.build(_floors(), PlayerLook.new(1, "cap"), 1, true)
	return house


func _at(node: Node3D, want: float, what: String) -> void:
	check(node.position.distance_to(Vector3(0, want, 0)) < NEAR, "%s: at %s, not %s" % [what, node.position, want])


func test_one_tall_floor_comes_under_a_roof_lifted_by_both_its_heights() -> void:
	var house := await _house()
	var newest := house.get_node("Newest") as Node3D
	var roof := house.get_node("Roof") as Node3D
	var toy := Node3D.new()
	var fall := Fall.new(2, true, 1)
	fall.pose(house, toy, _floors(), EYE)
	_at(roof, 3.158, "the roof on the old floor")
	check(not newest.visible, "no floor yet")
	# The roof lifts from 1.0 to 1.6 s, just before the floor comes.
	fall.advance(1.8)
	fall.pose(house, toy, _floors(), EYE)
	_at(roof, 8.406, "the roof lifted")
	check(newest.visible and newest.position.y > 3.2, "in the air at 1.8 s: %s" % newest.position)
	# Two floors took half a turn each; the one takes all 0.7 s of the turn: still flying at 2.1 s.
	fall.advance(0.3)
	fall.pose(house, toy, _floors(), EYE)
	check(newest.position.distance_to(Vector3(0, 3.158, 0)) > NEAR, "still coming at 2.1 s")
	fall.advance(0.3)
	fall.pose(house, toy, _floors(), EYE)
	_at(newest, 3.158, "landed by 2.4 s")
	eq(fall.text(), "+4", "its 2 stars, counted twice")
	toy.free()


## The floor rests while the "+" shows: it is measured once, and again only for another camera or a house built anew.
func test_the_landed_floor_is_measured_once() -> void:
	var house := await _house()
	var toy := Node3D.new()
	var camera := Camera3D.new()
	house.add_child(camera)
	camera.position = EYE
	var plus := Fall.new_sign()
	var fall := Fall.new(2, true, 1)
	fall.finish()
	fall.pose(house, toy, _floors(), EYE)
	var area := Rect2(0, 0, 200, 200)
	for i in 5:
		fall.place_sign(plus, camera, _floors(), area)
	eq(fall.measures, 1, "five pictures")
	camera.position.z += 5.0
	fall.place_sign(plus, camera, _floors(), area)
	eq(fall.measures, 2, "the camera moved")
	fall.measure_anew()
	fall.place_sign(plus, camera, _floors(), area)
	eq(fall.measures, 3, "a house built anew")
	toy.free()
	plus.free()


# The "+" comes when the floor has landed, 0.7 s into its turn from 1.6 s.
func test_its_one_plus_comes_when_it_has_landed() -> void:
	var fall := Fall.new(2, true, 1)
	fall.advance(2.25)
	eq(fall.sign_size(), 0.0, "none at 2.25 s: it lands at 2.3 s")
	fall.advance(0.2)
	check(fall.sign_size() > 0.0, "there by 2.45 s")
