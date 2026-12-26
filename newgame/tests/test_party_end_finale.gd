## The finale over the standing town: the crown comes in from above the picture and covers no toy, and every firework
## is in free sky.
extends "res://tests/end_case.gd"

const HouseSky := preload("res://scripts/house/house_sky.gd")

const STEP_S := 0.05
## Past the wait (0.6 s) and the way down (1.2 s).
const SITS_S := 1.8
## The toy's feet to the crown it wins, for the box no burst may be behind.
const LANDED_S := 2.0


func _open(points: Array[int], screen: Array = TV) -> bool:
	if not await _to_end(points, screen, 2):
		return false
	page.ending.set_process(false)
	await _stand()
	page.ending.advance(0.0)
	return true


# What a mesh covers on the screen, from the corners of its box.
func _seen(mesh: MeshInstance3D) -> Rect2:
	var camera: Camera3D = page.town.view.camera
	var box := mesh.get_aabb()
	var out := Rect2(camera.unproject_position(mesh.global_transform * box.get_endpoint(0)), Vector2.ZERO)
	for i in range(1, 8):
		out = out.expand(camera.unproject_position(mesh.global_transform * box.get_endpoint(i)))
	return out


func _toy_box(seat: int) -> Rect2:
	var out := Rect2()
	for node: Node in _built("Lot%d/Toy" % seat).find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.is_visible_in_tree() and mesh.mesh != null and mesh.name != "Crown":
			out = _seen(mesh) if not out.has_area() else out.merge(_seen(mesh))
	return out


func _crowns() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node: Node in _built("Surroundings").get_children():
		if node.name.begins_with("Crown") and (node as Node3D).visible:
			out.append(node.get_node("Crown") as MeshInstance3D)
	return out


# Runs the crown's way and checks each moment against every toy but the one the crown is for.
func _way_down(winners: Array[int], seats: int) -> void:
	var t := 0.0
	while t <= LANDED_S:
		var crowns := _crowns()
		eq(crowns.size(), winners.size(), "a crown each at %.2f s" % t)
		if crowns.size() != winners.size():
			return
		for n in crowns.size():
			var box := _seen(crowns[n])
			if t <= 0.6:
				check(box.end.y <= 0.0, "waiting above the picture at %.2f s: %s" % [t, box])
			for seat in seats:
				if seat != winners[n]:
					check(not box.intersects(_toy_box(seat)), "crown %d over toy %d at %.2f s" % [n, seat, t])
			for other in range(n + 1, crowns.size()):
				check(not box.intersects(_seen(crowns[other])), "crowns %d and %d apart at %.2f s" % [n, other, t])
		page.ending.advance(STEP_S)
		t += STEP_S


func test_the_crown_comes_from_above_and_covers_no_toy() -> void:
	if await _open([2, 7, 3]):
		_way_down([1], 3)


func test_a_ties_crowns_come_side_by_side() -> void:
	if await _open([6, 6, 1, 6]):
		_way_down([0, 1, 3], 4)


# The burst's middle and how far its ball reaches, on the screen.
func _disk(burst: MultiMeshInstance3D) -> Vector3:
	var camera: Camera3D = page.town.view.camera
	var paint := burst.material_override as ShaderMaterial
	var places: PackedVector4Array = paint.get_shader_parameter("place")
	var place := places[0]
	var middle := camera.unproject_position(burst.global_transform * Vector3(place.x, place.y, 0))
	var edge := camera.unproject_position(burst.global_transform * Vector3(place.x + place.w, place.y, 0))
	return Vector3(middle.x, middle.y, middle.distance_to(edge))


func _check_bursts(points: Array[int], screen: Array) -> void:
	if not await _open(points, screen):
		return
	page.ending.advance(SITS_S + 1.0)
	var size: Vector2i = screen[0]
	var bursts := page.town.view.find_child("Fireworks", true, false).get_children()
	eq(bursts.size(), 9, "bursts")
	var kept: Array[Rect2] = [_named("TitleCard").get_global_rect(), page.ending.new_party.get_global_rect(),
		page.ending.again.get_global_rect()]
	for seat in points.size():
		kept.append(_toy_box(seat))
	for node: Node in bursts:
		var disk := _disk(node as MultiMeshInstance3D)
		var at := Vector2(disk.x, disk.y)
		# About a quarter of the height wide.
		check(disk.z * 2.0 >= size.y * 0.2 and disk.z * 2.0 <= size.y * 0.3, "%s wide %f" % [node.name, disk.z * 2.0])
		check(at.x >= disk.z and at.x <= size.x - disk.z and at.y >= disk.z, "%s on the screen" % node.name)
		for box in kept:
			check(at.distance_to(at.clamp(box.position, box.end)) >= disk.z - 1.0, "%s behind %s" % [node.name, box])


func test_fireworks_are_in_free_sky_on_the_tv() -> void:
	await _check_bursts([2, 7, 3], TV)


func test_fireworks_are_in_free_sky_on_a_phone_for_four() -> void:
	await _check_bursts([6, 9, 9, 3], PHONE)
