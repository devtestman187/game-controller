## The speed round (Dec 23) changes how the whale's water is worked out, never what is seen. The fixture holds the
## buffers, the whale and its key as they were at 24dcccedb, at moments of rest, a lap jump and the celebration.
## make_whale_water.gd records them again after a change to the picture that is meant.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const View := preload("res://scripts/race/race_party_view.gd")

const FIXTURE := "res://tests/fixtures/whale_water.json"
const STEP_S := 0.1
## The moments, by the number of pictures since the start; the lap is run before picture 25 and the finish before 45.
const MOMENTS: Dictionary[int, String] = {1: "rest", 23: "rest later", 31: "lap jump", 46: "celebration opening",
	54: "celebration turning", 70: "celebration wide", 82: "celebration closing", 90: "rest after"}
const LAP_AT := 25
const FINISH_AT := 45
## The fixture keeps four decimals; a ten thousandth of a tile is far under a pixel.
const CLOSE := 0.0002


## What the fountain shows at each moment: the shown drops' numbers, the rings', the whale's and the key's.
func moments() -> Dictionary:
	var options := Options.new()
	options.track_id = "loop_b"
	options.laps = 5
	var players: Array[RacePlayer] = [RacePlayer.new("s0", 0)]
	var view := View.new(true)
	await mount(view, Vector2i(1920, 1080))
	var session := RaceSession.new(options, 1, players)
	view.show_session(session)
	await settle()
	var fountain := view.find_child("Fountain", true, false) as Node3D
	var drops := (fountain.get_node("Drops") as MultiMeshInstance3D).multimesh
	var rings := (fountain.get_node("Rings") as MultiMeshInstance3D).multimesh
	var out := {}
	for i in range(1, MOMENTS.keys().back() + 1):
		if i == LAP_AT:
			session.sim.cars["s0"].laps_completed = 1
		if i == FINISH_AT:
			session.sim.cars["s0"].finished = true
		view.update(STEP_S)
		if not MOMENTS.has(i):
			continue
		# A drop's sixteen numbers: its place's twelve and its color's four.
		var held := drops.buffer.slice(0, drops.visible_instance_count * 16)
		out[MOMENTS[i]] = {"drops": _numbers(held), "rings": _numbers(rings.buffer),
			"whale": _place((fountain.get_node("Whale") as Node3D).transform),
			"key": _place((fountain.get_node("Whale/Key") as Node3D).transform)}
	return out


func _numbers(from: PackedFloat32Array) -> Array:
	var out := []
	for value in from:
		out.append(snappedf(value, 0.0001))
	return out


func _place(at: Transform3D) -> Array:
	var out := PackedFloat32Array()
	for row in 3:
		out.append_array([at.basis.x[row], at.basis.y[row], at.basis.z[row], at.origin[row]])
	return _numbers(out)


func test_the_whale_and_its_water_are_as_they_were() -> void:
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var got := await moments()
	eq(got.size(), want.size(), "moments")
	for moment: String in want:
		for part: String in want[moment]:
			var a: Array = got[moment][part]
			var b: Array = want[moment][part]
			eq(a.size(), b.size(), "%s, %s: numbers" % [moment, part])
			var wrong := 0
			for k in mini(a.size(), b.size()):
				wrong += 1 if absf(a[k] - b[k]) > CLOSE else 0
			eq(wrong, 0, "%s, %s: numbers that moved" % [moment, part])
