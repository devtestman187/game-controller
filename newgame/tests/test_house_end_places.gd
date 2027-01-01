## Where the end's nine fireworks open is worked out a little a picture, while the crown is on its way: all at once it
## held up the first picture of the end. A picture that already needs them gets all at once.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const HouseEndShow := preload("res://scripts/house/house_end_show.gd")
const HouseEnd := preload("res://scripts/house/house_end.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


func test_the_first_picture_places_no_more_than_one_burst() -> void:
	var show := await _end()
	show.play(0.0)
	check(_placed(show) <= 1, "placed %d" % _placed(show))


func test_all_nine_are_placed_well_before_the_crown_sits() -> void:
	var show := await _end()
	# 30 pictures are half a second; the crown sits after 1.8 s.
	for i in 30:
		show.play(i / 60.0)
	eq(_placed(show), 9, "placed")


func test_a_picture_after_the_crown_sits_has_them_all() -> void:
	var show := await _end()
	show.play(HouseEnd.SITS_S + 0.7)
	eq(_placed(show), 9, "placed")


func test_fireworks_without_a_place_are_not_seen() -> void:
	var show := await _end()
	# One toy does not stand yet, so no free sky can be worked out.
	var town := show.get_parent() as HouseTown
	var toy := town.toy_of(2)
	var holder := toy.get_parent()
	holder.remove_child(toy)
	show.play(HouseEnd.SITS_S + 0.7)
	eq((show.get_node("Fireworks") as Node3D).visible, false, "seen while a toy is missing")
	holder.add_child(toy)
	show.play(HouseEnd.SITS_S + 0.8)
	eq((show.get_node("Fireworks") as Node3D).visible, true, "seen once it stands")


# A burst is moved from the town's middle to its stage in front of the camera when it is placed.
func _placed(show: HouseEndShow) -> int:
	var fireworks := show.get_node_or_null("Fireworks")
	if fireworks == null:
		return -1
	return fireworks.get_children().filter(func(burst: Node) -> bool:
		return (burst as Node3D).transform != Transform3D.IDENTITY).size()


func _end() -> HouseEndShow:
	var town := HouseTown.new()
	await mount(town, Vector2i(1920, 1080))
	var lots: Array[ViewLot] = []
	for seat in 4:
		var lot := ViewLot.new()
		lot.seat = seat + 1
		lot.name = "Player %d" % (seat + 1)
		lot.look = PlayerLook.of_color(seat)
		lot.entries.append(Entry.of("", 3))
		lots.append(lot)
	town.show_town(lots, 0, 0)
	var show := HouseEndShow.new()
	town.add_child(show)
	show.setup(town, lots, [1] as Array[int])
	return show
