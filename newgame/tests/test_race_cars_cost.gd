## What placing the cars costs the TV (the speed round, Dec 23): each MultiMesh's buffer is written once a picture, after
## the cars have been parted.
extends "res://tests/case.gd"

const Same := preload("res://tests/test_race_cars_same.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")

const STEP_S := 1.0 / 60.0
## Where the test puts a car aside: far enough that no number of it can stay as it was.
const ASIDE := Vector3(1, 0, 0)


func _buffers(view: PartyView) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for name: String in ["Wheels", "Keys", "Shadows", "Discs"]:
		var node := view.find_child(name, true, false) as MultiMeshInstance3D
		if node != null:
			out.append(node.multimesh.buffer)
	return out


func test_a_picture_looks_no_driver_up_by_name() -> void:
	var session := Same._race(4)
	var twin := Same._race(4)
	var view := PartyView.new()
	var renamed := PartyView.new()
	await mount(view, Vector2i(1920, 1080))
	await mount(renamed, Vector2i(1920, 1080))
	view.show_session(session)
	renamed.show_session(twin)
	for id: String in renamed.cars:
		renamed.cars[id].get_node("Driver").name = "Renamed"
	# Past the countdown and into the bunched start, where the cars are parted by where their heads are.
	var apart := 0
	for i in 6 * 60:
		session.run_for(STEP_S)
		twin.run_for(STEP_S)
		view.update(STEP_S)
		renamed.update(STEP_S)
		for id: String in view.cars:
			apart += 0 if view.cars[id].transform == renamed.cars[id].transform else 1
	eq(apart, 0, "cars drawn elsewhere once their drivers have other names")


func test_no_outline_holds_a_point_twice() -> void:
	var view := PartyView.new()
	await mount(view, Vector2i(1920, 1080))
	view.show_session(Same._race(1))
	var twice := 0
	for id: String in view.cars:
		for points: PackedVector3Array in [view._screen.outlines[id][0], view._screen.outlines[id][1],
				view._poses.shown_outline(id), view._poses.head_outline(id)]:
			var once: Dictionary[Vector3, bool] = {}
			for point in points:
				once[point] = true
			twice += points.size() - once.size()
	eq(twice, 0, "points that are in their outline already")


func test_placing_and_shifting_the_cars_write_nothing_until_asked() -> void:
	# One player, so that there are both kinds of ground.
	var session := Same._race(1)
	var view := PartyView.new()
	await mount(view, Vector2i(1920, 1080))
	view.show_session(session)
	var before := _buffers(view)
	eq(before.size(), 4, "draws: wheels, keys, shadows and discs")
	# Past the countdown, so that the cars have moved.
	for i in 6 * 60:
		session.run_for(STEP_S)
	view._cars.place(session)
	for id: String in view.cars:
		view._cars.shift(id, ASIDE)
	var placed := _buffers(view)
	for k in before.size():
		check(placed[k] == before[k], "draw %d was written before it was asked" % k)
	view._cars.write()
	var written := _buffers(view)
	for k in before.size():
		check(written[k] != before[k], "draw %d was not written" % k)
