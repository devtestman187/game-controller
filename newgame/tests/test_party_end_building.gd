## The big screen's end with a town that will not keep still: phones change while it is still being built. The town
## stands all the same, and the crown and the title come their usual time after it is seen. The page runs by itself
## here, on the engine's pictures, as on a screen.
extends "res://tests/end_case.gd"

const Looks := preload("res://scripts/party/party_looks.gd")
const HouseCrown := preload("res://scripts/house/house_crown.gd")

## The crown sits 0.6 + 1.2 s after the town is seen; a picture or two more may pass before the title is read.
const USUAL_S := 1.8
const EARLY_S := 1.6
const LATE_S := 2.2
## Far more pictures than the town and the crown's way take.
const MOST_PICTURES := 3000
const CHANGING_S := 2.0


## Lets pictures pass, with `change` before each, until the title is there. The seconds of those pictures from the one in
## which the town was first seen; -1 when the title never came.
func _seconds_to_the_title(change := Callable()) -> float:
	var seen_s := 0.0
	var seen := false
	var passed := 0.0
	for i in MOST_PICTURES:
		if change.is_valid() and passed < CHANGING_S:
			change.call(i)
		page.host.picture(1)
		await tree.process_frame
		var delta := tree.root.get_process_delta_time()
		passed += delta
		seen = seen or (page.ending.shows_town and page.town.view.signs.modulate.a > 0.0)
		if seen:
			seen_s += delta
		if _words("Title") != "":
			return seen_s
	return -1.0


func _crown_on_seat_2() -> void:
	var crown := _built("Surroundings/Crown")
	var toy := _built("Lot1/Toy")
	if crown == null or toy == null:
		check(false, "a crown and seat 2's toy")
		return
	var head := (toy.get_parent() as Node3D).position + toy.position + Vector3(0, HouseCrown.HEAD_HIGH, 0)
	# The crown's foot, as test_party_end_crown.gd works it out from the node.
	var foot := crown.position + Vector3(0, -0.2 * 3.2 * crown.scale.x, 0)
	check(crown.visible and foot.distance_to(head) < 0.01, "the crown sits on seat 2's head, at %s over %s" % [foot, head])


func test_a_player_going_away_while_the_town_builds_still_gets_the_title() -> void:
	if not await _to_end([2, 7, 3], TV, 2):
		return
	check(page.town.is_building(), "the town is still being built")
	_party().set_here(1, false)
	var seconds := await _seconds_to_the_title()
	check(seconds >= EARLY_S and seconds <= LATE_S,
		"the title %.2f s after the town is seen, usually %.1f" % [seconds, USUAL_S])
	eq(_words("Title"), "Ava wins the party!", "title")
	check(page.town.is_standing(), "the town stands")
	var made: Array = _built("Lot0").get_meta("toy_for")
	eq(made.slice(2, 3), [false], "as it was asked last, seat 1 away")
	_crown_on_seat_2()


func test_a_new_color_at_every_picture_does_not_hold_the_title_back() -> void:
	if not await _to_end([2, 7, 3], TV, 2):
		return
	check(page.town.is_building(), "the town is still being built")
	# Two colors nobody else wears, turn and turn about.
	var recolor := func(i: int) -> void:
		var one := _party().player(1)
		var picked := one.look.copy()
		picked.color = 6 + i % 2
		check(Looks.wish(_party().players, one, picked), "a wish is taken")
	var seconds := await _seconds_to_the_title(recolor)
	check(seconds >= EARLY_S and seconds <= LATE_S,
		"the title %.2f s after the town is seen, usually %.1f" % [seconds, USUAL_S])
	eq(_words("Title"), "Ava wins the party!", "title")
	_crown_on_seat_2()
