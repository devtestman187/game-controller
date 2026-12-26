## The big screen does not tell who won before the floors have come: the winner's toy, built laughing, wears the calm
## face of the others until its arms go up. Times by hand (house_moment.gd): a roof lifts 0.6 s, each group of equal
## stars takes 1 s, then one or two winners are glided to for 1 s before the cheer. One winner beside a 1-star house:
## 0.6 + 2 + 1 = 3.6 s. Three winners beside one are not glided to: 0.6 + 2 = 2.6 s.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const Show := preload("res://scripts/house/house_moment_show.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Kit := preload("res://scripts/speed_kit.gd")


static func _lots(newest: Array, hat := "cap") -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in newest.size():
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.name = "Mia"
		lot.look = PlayerLook.new(i, hat)
		var text: String = newest[i]
		lot.entries.append(Entry.of_text(text))
		lot.cheers = text == "-3"
		out.append(lot)
	return out


func _town(lots: Array[ViewLot]) -> HouseTown:
	var town := HouseTown.new()
	await mount(town, Vector2i(1280, 800))
	town.show_town(lots, 0, 0)
	await settle()
	return town


static func _body(town: HouseTown, house: int) -> Mesh:
	return (town.toy_of(house).get_node("Body") as MeshInstance3D).mesh


## The body the others wear: the smiling one of this look at rest.
static func _calm(lot: ViewLot) -> Mesh:
	var toy := Toy.new(Kit.new()).make(lot.look)
	var out := (toy.get_node("Body") as MeshInstance3D).mesh
	toy.free()
	return out


func test_the_winner_wears_the_calm_face_until_the_arms_go_up() -> void:
	var lots := _lots(["-3", "-1"])
	var town := await _town(lots)
	var laughing := _body(town, 0)
	var calm := _calm(lots[0])
	check(laughing != calm, "the winner is built laughing")
	var show := Show.new(town, lots)
	for time_s: float in [0.0, 1.5, 3.5]:
		show.pose(time_s)
		eq(_body(town, 0) == calm, true, "calm at %s s" % time_s)
	for time_s: float in [3.7, 5.0, 8.0]:
		show.pose(time_s)
		eq(_body(town, 0) == laughing, true, "laughing at %s s" % time_s)
	show.pose(1.0)
	eq(_body(town, 0) == calm, true, "calm again for an earlier time")
	show.finish()
	eq(_body(town, 0) == laughing, true, "as built after it")


func test_every_winner_waits_and_at_the_first_picture_nobody_smiles_wider() -> void:
	var lots := _lots(["-3", "-3", "-3", "-1"])
	var town := await _town(lots)
	var show := Show.new(town, lots)
	for time_s: float in [0.0, 2.5]:
		show.pose(time_s)
		for i in 4:
			eq(_body(town, i) == _calm(lots[i]), true, "house %d calm at %s s" % [i, time_s])
	show.pose(2.7)
	for i in 3:
		eq(_body(town, i) == _calm(lots[i]), false, "winner %d laughs at the cheer" % i)
	eq(_body(town, 3) == _calm(lots[3]), true, "the other does not")
	show.finish()


func test_with_nobody_winning_every_face_stays() -> void:
	var lots := _lots(["-2", "-1"])
	var town := await _town(lots)
	var built := [_body(town, 0), _body(town, 1)]
	var show := Show.new(town, lots)
	for time_s: float in [0.0, 4.0, 8.0]:
		show.pose(time_s)
		eq([_body(town, 0), _body(town, 1)], built, "at %s s" % time_s)
	show.finish()


func test_a_moment_ended_out_of_the_tree_leaves_the_toy_as_built() -> void:
	var lots := _lots(["-3", "-1"])
	var town := await _town(lots)
	var laughing := _body(town, 0)
	var show := Show.new(town, lots)
	show.pose(1.0)
	town.get_parent().remove_child(town)
	show.finish()
	eq(_body(town, 0) == laughing, true, "laughing again")
	town.free()


# A hat no other test of this file wears, so that nothing has made these meshes before.
func test_the_calm_body_is_made_by_the_towns_steps_in_a_step_of_its_own() -> void:
	var lots := _lots(["-3"], "tuft")
	lots[0].look = PlayerLook.new(5, "tuft")
	var town := HouseTown.new()
	await mount(town, Vector2i(1280, 800))
	var steps := town.steps(lots, 0, 0)
	eq(steps.filter(func(step: RefCounted) -> bool: return step.get("kind") == "toy body").size(), 2,
		"the laughing body and the calm one")
	for step in steps:
		step.run.call()
	eq(Toy.new(Kit.new()).ready_steps(lots[0].look, false, false).size(), 0, "nothing left to make for the calm one")
