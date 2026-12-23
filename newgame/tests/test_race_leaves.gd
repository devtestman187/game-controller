## The leaves a wall hit knocks out of loop_b's hedge and the driver's bumped reaction with them. A hit is told by hand
## or driven into, and the race's clock is moved by hand.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const World := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RaceMap := preload("res://scripts/race/race_map.gd")
const Reaction := preload("res://scripts/race/race_reaction.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")

const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)
const NUMBERS := 16
## Leaves of one burst: enough to read as a shower of them, as in the picture.
const BURST := 22
## The hedge stands this far left of the road's middle (the town's drawing).
const HEDGE_OUT := 1.29
## A spot of the left straight, whose hedge is on its left (the edges' car tests use the same).
const STRAIGHT := Vector2(1.55, 6.0)


func _session(seats := 4, track := "loop_b") -> RaceSession:
	var options := Options.new()
	options.track_id = track
	var players: Array[RacePlayer] = []
	for i in seats:
		players.append(RacePlayer.new("p%d" % i, i))
	return RaceSession.new(options, 1, players)


## The race for one, whose car is the player's own.
func _alone() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	return RaceSession.new(options, 1)


func _view() -> View:
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(_session())
	_pictures(view, 1)
	return view


func _pictures(view: View, count: int) -> void:
	for i in count:
		view._session.sim.time_s += STEP_S
		view.update(STEP_S)


## Tells the look that this car has just met the hedge at the left straight, as rally_car_edges.gd would.
func _hit(session: RaceSession, id: String) -> void:
	var track := session.sim.track
	var at: RallyVec = track.point_beside(track.nearest_progress(STRAIGHT.x, STRAIGHT.y), -1.0)
	var edges := session.sim.cars[id].edges
	edges.wall_hits += 1
	edges.wall_hit_side = -1.0
	edges.wall_hit_x = at.x
	edges.wall_hit_y = at.y


func _many(view: View) -> MultiMeshInstance3D:
	return view._dirt.leaves.many


func _out(many: MultiMeshInstance3D) -> int:
	return many.multimesh.visible_instance_count if many.visible else 0


func _origin(many: MultiMeshInstance3D, index: int) -> Vector3:
	var buffer := many.multimesh.buffer
	var from := index * NUMBERS
	return Vector3(buffer[from + 3], buffer[from + 7], buffer[from + 11])


func _nodes(at: Node) -> int:
	var out := 1
	for child in at.get_children():
		out += _nodes(child)
	return out


func test_there_are_no_leaves_without_a_hit() -> void:
	var view := await _view()
	_pictures(view, 30)
	check(not _many(view).visible, "leaves drawn with no hit")
	eq(_out(_many(view)), 0, "leaves")


func test_a_hit_bursts_at_the_hedge_once() -> void:
	var view := await _view()
	_hit(view._session, "p0")
	view.update(0.0)
	var many := _many(view)
	eq(_out(many), BURST, "leaves at the hit")
	var track := view._session.sim.track
	var at: RallyVec = track.point_beside(track.nearest_progress(STRAIGHT.x, STRAIGHT.y), -HEDGE_OUT)
	var hedge := RaceMap.to_world(track, at.x, at.y)
	for k in _out(many):
		var leaf := _origin(many, k)
		var off := Vector2(leaf.x, leaf.z).distance_to(Vector2(hedge.x, hedge.z))
		check(off < 0.3, "leaf %d is %s from the hedge" % [k, off])
		check(leaf.y > 0.3 and leaf.y < 1.2, "leaf %d at height %s" % [k, leaf.y])
	# Against the wall still: the count of hits stands, so no more leaves.
	_pictures(view, 10)
	eq(_out(many), BURST, "leaves while staying against it")
	_hit(view._session, "p0")
	_pictures(view, 1)
	eq(_out(many), 2 * BURST, "after a second hit")


func test_four_cars_can_burst_at_once() -> void:
	var view := await _view()
	for id: String in ["p0", "p1", "p2", "p3"]:
		_hit(view._session, id)
	_pictures(view, 1)
	eq(_out(_many(view)), 4 * BURST, "leaves of four hits")


func test_the_leaves_fly_fall_and_are_gone() -> void:
	var view := await _view()
	_hit(view._session, "p0")
	view.update(0.0)
	var many := _many(view)
	var from := _origin(many, 0)
	_pictures(view, 15)
	var later := _origin(many, 0)
	check(later.distance_to(from) > 0.3, "a leaf did not move: %s to %s" % [from, later])
	_pictures(view, 60)
	eq(_out(many), 0, "leaves 1.25 s on")
	check(not many.visible, "still drawn")


func test_a_pause_freezes_the_leaves() -> void:
	var view := await _view()
	_hit(view._session, "p0")
	_pictures(view, 10)
	var many := _many(view)
	eq(_out(many), BURST, "nothing out to freeze")
	var before := many.multimesh.buffer
	for i in 300:
		view.update(STEP_S)
	eq(_out(many), BURST, "out after 5 s of pause")
	check(many.multimesh.buffer == before, "leaves moved in a pause")


func test_a_new_race_starts_clean_and_makes_no_nodes() -> void:
	var view := await _view()
	var before := _nodes(view)
	var room := _many(view).multimesh.instance_count
	for i in 20:
		for id: String in ["p0", "p1", "p2", "p3"]:
			_hit(view._session, id)
		_pictures(view, 1)
	eq(_nodes(view), before, "nodes")
	eq(_many(view).multimesh.instance_count, room, "the pool")
	check(_out(_many(view)) > 0 and _out(_many(view)) <= room, "%d out of %d" % [_out(_many(view)), room])
	view.show_session(_session())
	eq(_out(_many(view)), 0, "at once")
	_pictures(view, 1)
	eq(_out(_many(view)), 0, "a picture later")


func test_the_leaves_are_green() -> void:
	var view := await _view()
	var colors: PackedColorArray = _many(view).multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	check(colors.size() > 0, "no colors")
	for c in colors:
		check(c.g > c.r and c.g > c.b, "the color %s" % c.to_html())


func test_the_race_for_one_bursts_too() -> void:
	var world := World.new()
	await mount(world, SIZE)
	var session := _alone()
	world.update(session)
	_hit(session, RaceSession.PLAYER_ID)
	session.sim.time_s += STEP_S
	world.update(session, STEP_S)
	eq(_out(world._dirt.leaves.many), BURST, "leaves")
	world.update(_alone())
	eq(_out(world._dirt.leaves.many), 0, "after a restart")


# The car is put a little inside the hedge's side of the straight and aimed at it, then the race runs.
func test_a_driven_wall_hit_bursts_and_bumps_the_driver() -> void:
	var view := await _view()
	var session := view._session
	for i in 360:
		session.run_for(STEP_S)
	var track := session.sim.track
	var progress := track.nearest_progress(STRAIGHT.x, STRAIGHT.y)
	var at: RallyVec = track.point_beside(progress, -0.8)
	var along: RallyVec = track.tangent_at(progress)
	var car: RallyCar = session.sim.cars["p0"]
	car.x = at.x
	car.y = at.y
	car.heading = atan2(along.y, along.x) - PI / 3.0
	view.update(STEP_S)
	var hits := car.edges.wall_hits
	for i in 90:
		session.run_for(STEP_S)
		view.update(STEP_S)
		if car.edges.wall_hits > hits:
			break
	eq(car.edges.wall_hits, hits + 1, "drove into the hedge")
	check(_out(_many(view)) >= BURST, "%d leaves" % _out(_many(view)))
	eq(view.reaction_of("p0").kind, DriverState.Kind.BUMPED, "the driver")


func test_only_loop_bs_walls_bump_the_driver() -> void:
	for row: Array in [["loop_b", DriverState.Kind.BUMPED], ["loop_a", DriverState.Kind.PLAIN]]:
		var session := _session(1, row[0])
		var reaction := Reaction.new(session.sim)
		reaction.update(STEP_S, [RallySimEvent.new("p0", RallyCar.Event.WALL_BUMP)], session.places())
		eq(reaction.of("p0").kind, row[1], "%s" % row[0])
