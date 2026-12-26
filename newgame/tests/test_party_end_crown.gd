## The end of a party: the crown comes down from the sky onto the toy of the winner, one crown each in a tie, the words
## from its landing on, and a hat that would be under it goes.
extends "res://tests/end_case.gd"

const HouseEnd := preload("res://scripts/house/house_end.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const HouseRoof := preload("res://scripts/house/house_roof.gd")

## Past the wait (0.6 s) and the way down (1.2 s).
const LANDED_S := 2.0


func _crowns() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node: Node in _built("Surroundings").get_children():
		if node.name.begins_with("Crown") and (node as Node3D).visible:
			out.append(node as Node3D)
	return out


## Where the crown's foot is.
func _foot(crown: Node3D) -> Vector3:
	return crown.position + Vector3(0, -0.2 * 3.2 * crown.scale.x, 0)


func _head_of(index: int) -> Vector3:
	var toy := _built("Lot%d/Toy" % index)
	return (toy.get_parent() as Node3D).position + toy.position + Vector3(0, Surround.HEAD_HIGH, 0)


func _open(points: Array[int]) -> bool:
	if not await _to_end(points):
		return false
	page.ending.set_process(false)
	_give_houses(points.size(), 2)
	await _picture()
	await _stand()
	return true


func test_the_crown_takes_1_2_s_down_after_a_moment() -> void:
	# 0.6 s of waiting, then 1.2 s of way: the middle is at 1.2 s.
	eq([HouseEnd.down(0.0), HouseEnd.down(0.6), HouseEnd.down(1.2), HouseEnd.down(1.8), HouseEnd.down(9.0)],
		[0.0, 0.0, 0.5, 1.0, 1.0], "way")
	eq([HouseEnd.sits(1.7), HouseEnd.sits(1.8)], [false, true], "sits")


func test_the_crown_waits_in_the_sky_and_sits_on_the_winners_toy() -> void:
	if not await _open([2, 7, 3]):
		return
	page.ending.advance(0.1)
	var crowns := _crowns()
	eq(crowns.size(), 1, "one crown")
	if crowns.size() != 1:
		return
	check(_foot(crowns[0]).y > _head_of(1).y + 0.2, "high over the toys first")
	eq(_words("Title"), "", "no words before it sits")
	page.ending.advance(LANDED_S)
	check(_foot(_crowns()[0]).distance_to(_head_of(1)) < 0.01, "on seat 2's head")
	eq(_words("Title"), "Ava wins the party!", "the words with the landing")


func test_a_tie_gets_a_crown_for_each() -> void:
	if not await _open([6, 6, 1, 6]):
		return
	page.ending.advance(LANDED_S)
	var feet: Array[Vector3] = []
	for crown in _crowns():
		feet.append(_foot(crown))
	eq(feet.size(), 3, "three crowns")
	for i: int in [0, 1, 3]:
		check(feet.any(func(at: Vector3) -> bool: return at.distance_to(_head_of(i)) < 0.01), "one on seat %d" % (i + 1))
	eq(_words("Title"), "It's a tie!", "title")


## The highest point of the waiting crown on the screen: the camera looks down, so it is the ball of a point at the
## back, 0.93 over the middle and 0.87 behind it, at 3.2 times the size.
func _crown_top_px() -> float:
	var crown := _crowns()[0]
	var tip := crown.position + Vector3(0, 0.93, -0.87) * 3.2 * crown.scale.x
	return page.town.view.camera.unproject_position(tip).y


func test_the_waiting_crown_is_whole_on_the_screen() -> void:
	# Few towers are drawn large and leave the least sky over them.
	for floors: int in [2, 4, 8]:
		if await _to_end([6, 13], TV, floors):
			page.ending.set_process(false)
			await _stand()
			page.ending.advance(0.1)
			check(_crown_top_px() >= 0.0, "top of the crown at %f px with %d floors" % [_crown_top_px(), floors])
		page.get_parent().remove_child(page)
		page.free()
		unmount()


func test_evening_falls_behind_the_houses_for_the_fireworks_only() -> void:
	if not await _open([2, 7, 3]):
		return
	page.ending.advance(1.0)
	check(_dusk() <= 0.0, "day while the crown comes down: %f" % _dusk())
	page.ending.advance(2.0)
	check(_dusk() > 0.4, "dusk under the fireworks: %f" % _dusk())
	page.ending.advance(5.0)
	check(_dusk() <= 0.0, "day again: %f" % _dusk())


# How much of the sky the evening covers; 0 where there is none.
func _dusk() -> float:
	var sheet := page.town.view.find_child("Dusk", true, false) as MeshInstance3D
	if sheet == null or not sheet.visible:
		return 0.0
	return (sheet.material_override as StandardMaterial3D).albedo_color.a


func test_the_hat_goes_and_the_winner_cheers_when_the_crown_sits() -> void:
	if not await _open([2, 7, 3]):
		return
	_party().player(2).look.hat = "antenna"
	await _picture()
	await _stand()
	var toy := _built("Lot1/Toy")
	var body := toy.get_node("Body") as MeshInstance3D
	var arm := toy.get_node("ArmLeft") as MeshInstance3D
	page.ending.advance(0.1)
	var hatted := body.mesh.get_aabb().end.y
	var hanging := arm.transform
	page.ending.advance(LANDED_S)
	check(_built("Lot1/Toy") == toy, "the same toy, not built anew")
	check(body.mesh.get_aabb().end.y < hatted - 0.05, "the antenna is gone")
	check(not arm.transform.is_equal_approx(hanging), "arms up")
	var other := _built("Lot0/Toy/ArmLeft") as MeshInstance3D
	check(other.transform.is_equal_approx(hanging), "the others do not cheer")


func test_an_away_winner_still_gets_the_crown() -> void:
	if not await _open([2, 7, 3]):
		return
	_party().set_here(2, false)
	await _picture()
	await _stand()
	page.ending.advance(LANDED_S)
	check(_crowns().size() == 1 and _foot(_crowns()[0]).distance_to(_head_of(1)) < 0.01, "on the away toy")
	eq(_words("Title"), "Ava wins the party!", "title")


func test_leaving_the_end_gives_the_toys_their_hats_back() -> void:
	if not await _open([2, 7, 3]):
		return
	_party().player(2).look.hat = "antenna"
	await _picture()
	await _stand()
	page.ending.advance(0.1)
	var body := _built("Lot1/Toy/Body") as MeshInstance3D
	var hatted := body.mesh
	page.ending.advance(LANDED_S)
	check(body.mesh != hatted, "bare first")
	page.ending.again.pressed.emit()
	await _picture()
	check(page.ending == null, "the end is left")
	await _stand()
	body = _built("Lot1/Toy/Body") as MeshInstance3D
	check(body.mesh == hatted or body.mesh.get_aabb().end.y >= hatted.get_aabb().end.y - 0.01, "dressed again")
	var crowns := _built("Surroundings").get_children().filter(
		func(n: Node) -> bool: return str(n.name).begins_with("Crown"))
	eq(crowns.size(), 1, "one crown node left")


# The first corner of the flag's cloth, which is the last thing of the roof.
func _cloth(index: int) -> Color:
	# A house without floors has its roof in its body.
	var mesh := (_built("Lot%d/House/Roof" % index) as MeshInstance3D).mesh
	if mesh == null:
		mesh = (_built("Lot%d/House/Body" % index) as MeshInstance3D).mesh
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	return colors[colors.size() - HouseRoof.CLOTH_CORNERS]


func _gold(color: Color) -> bool:
	return Vector3(color.r, color.g, color.b).distance_to(Vector3(HouseRoof.GOLD.r, HouseRoof.GOLD.g,
		HouseRoof.GOLD.b)) < 0.02


func test_only_the_winners_house_flies_a_golden_flag() -> void:
	if not await _open([2, 7, 3]):
		return
	eq([_gold(_cloth(0)), _gold(_cloth(1)), _gold(_cloth(2))], [false, true, false], "seat 2's flag")


func _fireworks() -> MultiMeshInstance3D:
	return page.town.view.find_child("Fireworks", true, false) as MultiMeshInstance3D


func test_fireworks_in_the_winners_color_start_when_the_crown_sits_and_end() -> void:
	if not await _open([2, 7, 3]):
		return
	page.ending.advance(1.0)
	check(_fireworks() == null or not _fireworks().visible, "none on the way down")
	# Sits at 1.8 s; the first burst opens 0.62 s after the first rocket.
	page.ending.advance(1.8)
	var shown := _fireworks()
	check(shown != null and shown.visible, "after the landing")
	if shown == null:
		return
	var paint: PackedVector3Array = (shown.material_override as ShaderMaterial).get_shader_parameter("paint_a")
	var ink := _party().player(2).look.ink()
	eq(paint[0], Vector3(ink.r, ink.g, ink.b), "in seat 2's color")
	# All is out within 6 s of the landing.
	page.ending.advance(5.1)
	check(not shown.visible, "over")
