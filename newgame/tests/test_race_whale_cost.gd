## What the whale's fountain costs the TV (the speed round, Dec 23): few triangles, each MultiMesh's whole buffer
## written once a picture, and no drop worked out that nobody sees.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const Whale := preload("res://scripts/race/race_whale.gd")

## The speed round's limit for the whole fountain, its shadow pass counted.
const MOST_TRIANGLES := 9000
const STEP_S := 0.1
## A celebration is 4 s: these pictures see all of it and a little past it.
const CELEBRATION_PICTURES := 45
## The spout at rest: 4 of foam, 6 of the jet and 4 arcs of 14.
const REST_DROPS := 66
## A MultiMesh's buffer: three rows of four numbers for a place, then four for its color where it has one.
const PLACE_NUMBERS := 12
const COLOR_NUMBERS := 4


func _view() -> View:
	var options := Options.new()
	options.track_id = "loop_b"
	options.laps = 5
	var players: Array[RacePlayer] = [RacePlayer.new("s0", 0)]
	var view := View.new(true)
	await mount(view, Vector2i(1920, 1080))
	view.show_session(RaceSession.new(options, 1, players))
	await settle()
	return view


func _fountain(view: View) -> Whale:
	return view.find_child("Fountain", true, false) as Whale


func _finish(view: View) -> void:
	view._session.sim.cars["s0"].finished = true


# The triangles of the fountain as it is shown now, a caster's counted again for the shadows.
func _triangles(fountain: Whale) -> int:
	var out := 0
	for node in fountain.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh
		var count := 1
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		else:
			var many := (node as MultiMeshInstance3D).multimesh
			mesh = many.mesh
			count = many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
		var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var casts := (node as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out += points.size() / 3 * count * (2 if casts else 1)
	return out


func test_the_fountain_takes_at_most_9000_triangles_at_rest_and_celebrating() -> void:
	var view := await _view()
	var fountain := _fountain(view)
	var most := _triangles(fountain)
	check(most <= MOST_TRIANGLES, "%d triangles at rest, at most %d" % [most, MOST_TRIANGLES])
	_finish(view)
	for i in CELEBRATION_PICTURES:
		view.update(STEP_S)
		most = maxi(most, _triangles(fountain))
	check(most <= MOST_TRIANGLES, "%d triangles celebrating, at most %d" % [most, MOST_TRIANGLES])


# The source is read: how often the engine is called can't be seen from outside.
func test_the_whales_water_is_written_as_whole_buffers() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/race/race_whale.gd")
	for call: String in ["set_instance_transform", "set_instance_color"]:
		eq(source.count(call), 0, "calls of %s" % call)
	eq(source.count(".buffer = "), 2, "buffers written: the drops' and the rings'")


# The source is read here too: a transform and a color kept drop by drop, then copied, took the TV's time twice.
func test_a_drop_is_worked_out_straight_into_the_buffers_rows() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/race/race_whale.gd")
	for stored: String in ["drop_places[", "drop_colors[", "drop_colors.fill", "ring_places["]:
		eq(source.count(stored), 0, "uses of %s" % stored)


# A place's numbers as the engine lays them out.
func _row(at: Transform3D) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for row in 3:
		out.append_array([at.basis.x[row], at.basis.y[row], at.basis.z[row], at.origin[row]])
	return out


# The drops and rings as the engine holds them are the ones worked out, in every picture of a celebration.
func test_the_buffers_hold_the_drops_their_colors_and_the_rings() -> void:
	var view := await _view()
	var fountain := _fountain(view)
	var drops := (fountain.get_node("Drops") as MultiMeshInstance3D).multimesh
	var rings := (fountain.get_node("Rings") as MultiMeshInstance3D).multimesh
	_finish(view)
	var wrong := 0
	for i in CELEBRATION_PICTURES:
		view.update(STEP_S)
		var held := drops.buffer
		for k in fountain.drop_places.size():
			var from := k * (PLACE_NUMBERS + COLOR_NUMBERS)
			var color := fountain.drop_colors[k]
			var want := _row(fountain.drop_places[k])
			want.append_array([color.r, color.g, color.b, color.a])
			wrong += 0 if held.slice(from, from + want.size()) == want else 1
		for k in fountain.ring_places.size():
			var from := k * PLACE_NUMBERS
			wrong += 0 if rings.buffer.slice(from, from + PLACE_NUMBERS) == _row(fountain.ring_places[k]) else 1
	eq(wrong, 0, "places in the buffers that differ")


func test_confetti_is_not_worked_out_while_it_is_too_small_to_see() -> void:
	var view := await _view()
	var fountain := _fountain(view)
	_finish(view)
	# The celebration's first picture: the spout has not begun to open, so the confetti has no size.
	view.update(STEP_S)
	eq(fountain.drop_places.size(), REST_DROPS, "drops in the celebration's first picture")
	view.update(STEP_S)
	check(fountain.drop_places.size() > REST_DROPS, "no confetti as the spout opens")
