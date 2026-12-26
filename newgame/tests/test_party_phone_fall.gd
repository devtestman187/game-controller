## A double entry's two golden floors falling into a phone's house, posed on a house built here. A house of an old floor
## and two golden floors of 2 stars: feet at 1.19, 1.19 + 3 * 0.656 = 3.158 and 3.158 + 4 * 0.656 = 5.782, the roof at
## 8.406. The fall is of group 1, so it starts at 1.6 s, each of the two floors takes 0.5 s of its 1 s. The lower golden floor
## is the node "Under" once the house has one.
extends "res://tests/case.gd"

const Fall := preload("res://scripts/party/screens/phone_fall.gd")
const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const NEAR := 0.01
const EYE := Vector3(0, 8, 20)


func _floors() -> Array[HouseFloor]:
	return [HouseFloor.of("", 1), HouseFloor.of("", 2, true), HouseFloor.of("", 2, true)]


func _house() -> House:
	var house := House.new()
	await mount(house, Vector2i(200, 200))
	house.build(_floors(), PlayerLook.new(1, "cap"), 1, true)
	return house


func _under(house: House) -> MeshInstance3D:
	var under := house.get_node_or_null("Under") as MeshInstance3D
	if under == null:
		under = MeshInstance3D.new()
		under.name = "Under"
		house.add_child(under)
	under.mesh = BoxMesh.new()
	under.position = Vector3(0, 3.158, 0)
	return under


func _at(node: Node3D, want: float, what: String) -> void:
	check(node.position.distance_to(Vector3(0, want, 0)) < NEAR, "%s: at %s, not %s" % [what, node.position, want])


func test_both_floors_come_one_after_the_other_under_a_roof_lifted_by_both() -> void:
	var house := await _house()
	var under := _under(house)
	var newest := house.get_node("Newest") as Node3D
	var roof := house.get_node("Roof") as Node3D
	var toy := Node3D.new()
	var fall := Fall.new(2, true, 1)
	fall.pose(house, toy, _floors(), EYE)
	_at(roof, 3.158, "the roof on the old floor")
	check(not under.visible and not newest.visible, "neither floor yet")
	# The roof lifts from 1.0 to 1.6 s, just before the first of the two comes.
	fall.advance(0.9)
	fall.pose(house, toy, _floors(), EYE)
	_at(roof, 3.158, "the roof still on the old floor at 0.9 s")
	fall.advance(0.9)
	fall.pose(house, toy, _floors(), EYE)
	_at(roof, 8.406, "the roof lifted by both")
	check(under.visible and not newest.visible, "the lower first, from 1.6 s")
	fall.advance(0.5)
	fall.pose(house, toy, _floors(), EYE)
	_at(under, 3.158, "the lower landed by 2.1 s")
	check(newest.visible and newest.position.y > 5.9, "the upper in the air at 2.3 s: %s" % newest.position)
	fall.advance(0.4)
	fall.pose(house, toy, _floors(), EYE)
	_at(newest, 5.782, "the upper landed")
	eq(fall.text(), "+2", "its stars")
	toy.free()


func test_a_house_without_the_second_node_brings_the_upper_floor_alone() -> void:
	var house := await _house()
	var old := house.get_node_or_null("Under")
	if old != null:
		old.free()
	var newest := house.get_node("Newest") as Node3D
	var toy := Node3D.new()
	var fall := Fall.new(2, true, 1)
	fall.pose(house, toy, _floors(), EYE)
	# The lower golden floor stands in the body: the roof sits on it.
	_at(house.get_node("Roof") as Node3D, 5.782, "the roof on the lower floor")
	check(not newest.visible, "hidden")
	toy.free()


# The lower floor's "+" comes when it has landed, 0.35 s into its turn from 1.6 s; the upper's 0.35 s after 2.1 s.
func test_each_golden_floors_plus_comes_with_its_own_floor() -> void:
	var fall := Fall.new(2, true, 1)
	fall.advance(1.9)
	eq(fall.sign_size(1), 0.0, "none at 1.9 s: the lower lands at 1.95 s")
	fall.advance(0.2)
	check(fall.sign_size(1) > 0.0, "the lower's by 2.1 s")
	eq(fall.sign_size(), 0.0, "not yet the upper's")
	fall.advance(0.6)
	check(fall.sign_size() > 0.0, "the upper's by 2.7 s")
