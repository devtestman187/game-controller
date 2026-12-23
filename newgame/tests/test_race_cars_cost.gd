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
