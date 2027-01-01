## The hit look on the big screen (race_party_view.gd) and in the race's 3D world (race_world.gd): a car that was hit leans
## and is pressed flat at once, its wheels stay on the road, and it is back to normal a quarter second later. The bump is
## put in by hand: two cars meeting on the track is the rules' business, and this test is about the look. The twin
## session gets no bump.
extends "res://tests/case.gd"

const Same := preload("res://tests/test_race_cars_same.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceOptions := preload("res://scripts/race/race_options.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")

const STEP_S := 1.0 / 60.0
## The look's peak is 0.05 s after the hit, and the look is gone at 0.25 s (race_hit_look.gd), both in picture time.
const PEAK_S := 0.05
const LOOK_S := 0.25
## The picture is one step behind the race when it follows whole steps (race_blend.gd time_s), so the race runs one
## step more than the picture's time to reach a given look age.
const LAG_S := STEP_S
const PEAK_RUN_S := PEAK_S + LAG_S
## The body's height axis at full press: 1 - 0.25 = 0.75 of its own.
const PEAK_HEIGHT := 0.75
const HEIGHT_TOL := 0.01
## Where the two cars are put side by side: along the track, and across it on each side of the middle, in tiles.
const PROGRESS := 0.2
const LEFT_TILES := -0.5
const RIGHT_TILES := 0.5
const PARTY_SIZE := Vector2i(1920, 1080)
const WORLD_SIZE := Vector2i(956, 440)
## The race world's player is the car with the pointer, so it is the one that is hit in the camera test.
const PLAYER := "you"
const BUMPER := "cpu1"
## A point up the body: the lean shears it sideways in proportion to its height, so any height above the road shows it.
const HIGH := Vector3(0.0, 1.0, 0.0)
## For a real bump the cars must overlap: 0.45 tile apart across the track is less than a car's 0.553 width (two half
## widths of 0.2765 tile, rules CAR_CONTACT_HALF_WIDE_TILES), so the rules see contact.
const BUMP_FROM_TILES := -0.45
## The bumper's speed toward the hit car, in tiles a second: well over the rules' closing minimum of 0.4.
const BUMP_SPEED_TILES_PER_S := 2.0


func _world_session() -> RaceSession:
	var options := RaceOptions.new()
	options.track_id = "loop_a"
	return RaceSession.new(options, 1)


func _park(session: RaceSession, id: String, lateral: float) -> void:
	var track := session.sim.track
	var car: RallyCar = session.sim.cars[id]
	var at := track.point_beside(PROGRESS, lateral)
	var ahead := track.tangent_at(PROGRESS)
	car.x = at.x
	car.y = at.y
	car.heading = atan2(ahead.y, ahead.x)


## Lets `seconds` of race time pass. A session takes at most 0.1 s a run_for call (race_session.gd MAX_CATCH_UP_S), so
## the time goes in runs of 0.05 s.
func _run(session: RaceSession, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		var part := minf(left, 0.05)
		session.run_for(part)
		left -= part


func _pair(session: RaceSession, bumper: String, hit: String) -> void:
	_park(session, bumper, LEFT_TILES)
	_park(session, hit, RIGHT_TILES)


func _bump(session: RaceSession, bumper: String, hit: String) -> void:
	var event := RallySimEvent.new(bumper, RallyCar.Event.BUMP)
	event.other_id = hit
	session._untaken.append(event)


func _body(shown: Node3D, id: String) -> Node3D:
	return shown.find_child(id, true, false) as Node3D


func _buffer(shown: Node3D, name: String) -> PackedFloat32Array:
	return (shown.find_child(name, true, false) as MultiMeshInstance3D).multimesh.buffer


## At the peak: the wheels and the origin are the twin's, the height axis is pressed, and the wind-up key follows.
func _check_peak(shown: Node3D, twin_shown: Node3D, hit: String) -> void:
	var body := _body(shown, hit)
	var twin_body := _body(twin_shown, hit)
	check(_buffer(shown, "Wheels") == _buffer(twin_shown, "Wheels"), "b: the hit car's wheels stay on the road")
	check(body.transform.origin.is_equal_approx(twin_body.transform.origin), "b: the body's origin is the twin's")
	var height := body.transform.basis.y.y / twin_body.transform.basis.y.y
	check(absf(height - PEAK_HEIGHT) < HEIGHT_TOL, "b: height axis 0.75 of the twin's, got %f" % height)
	check(_buffer(shown, "Keys") != _buffer(twin_shown, "Keys"), "c: the wind-up key follows the pressed body")


func test_party_view_a_hit_car_leans_and_presses_at_once_and_the_bumper_does_not() -> void:
	var session := Same._race(4)
	var twin := Same._race(4)
	var view := PartyView.new()
	var twin_view := PartyView.new()
	await mount(view, PARTY_SIZE)
	await mount(twin_view, PARTY_SIZE)
	var ids := session.car_ids()
	_pair(session, ids[0], ids[1])
	_pair(twin, ids[0], ids[1])
	view.show_session(session)
	twin_view.show_session(twin)
	_bump(session, ids[0], ids[1])
	view.update(STEP_S)
	twin_view.update(STEP_S)
	check(not _body(view, ids[1]).transform.basis.is_equal_approx(_body(twin_view, ids[1]).transform.basis),
		"a: the hit car is turned at the first picture")
	check(_body(view, ids[0]).transform.is_equal_approx(_body(twin_view, ids[0]).transform),
		"a: the bumper is not turned")
	_run(session, PEAK_RUN_S)
	_run(twin, PEAK_RUN_S)
	view.update(STEP_S)
	twin_view.update(STEP_S)
	_check_peak(view, twin_view, ids[1])
	var peak := _body(view, ids[1]).transform.basis
	view.update(STEP_S)
	check(_body(view, ids[1]).transform.basis.is_equal_approx(peak), "e: a pause leaves the look unchanged")
	_run(session, LOOK_S - PEAK_S)
	_run(twin, LOOK_S - PEAK_S)
	view.update(STEP_S)
	twin_view.update(STEP_S)
	check(_body(view, ids[1]).transform.is_equal_approx(_body(twin_view, ids[1]).transform),
		"d: 0.25 s after the hit the body is the twin's again")


func test_party_view_a_new_race_has_no_look_left() -> void:
	var session := Same._race(4)
	var twin := Same._race(4)
	var view := PartyView.new()
	var twin_view := PartyView.new()
	await mount(view, PARTY_SIZE)
	await mount(twin_view, PARTY_SIZE)
	var ids := session.car_ids()
	_pair(session, ids[0], ids[1])
	_pair(twin, ids[0], ids[1])
	view.show_session(session)
	twin_view.show_session(twin)
	_bump(session, ids[0], ids[1])
	view.update(STEP_S)
	view.show_session(Same._race(4))
	twin_view.show_session(Same._race(4))
	view.update(STEP_S)
	twin_view.update(STEP_S)
	for id: String in ids:
		check(_body(view, id).transform.is_equal_approx(_body(twin_view, id).transform),
			"f: %s in the new race is as in one with no hit" % id)


func test_world_a_hit_car_leans_and_presses_at_once_and_the_bumper_does_not() -> void:
	var session := _world_session()
	var twin := _world_session()
	var world := RaceWorld.new()
	var twin_world := RaceWorld.new()
	await mount(world, WORLD_SIZE)
	await mount(twin_world, WORLD_SIZE)
	_pair(session, BUMPER, PLAYER)
	_pair(twin, BUMPER, PLAYER)
	_bump(session, BUMPER, PLAYER)
	world.update(session, STEP_S)
	twin_world.update(twin, STEP_S)
	check(not _body(world, PLAYER).transform.basis.is_equal_approx(_body(twin_world, PLAYER).transform.basis),
		"a: the hit car is turned at the first picture")
	check(_body(world, BUMPER).transform.is_equal_approx(_body(twin_world, BUMPER).transform),
		"a: the bumper is not turned")
	_run(session, PEAK_RUN_S)
	_run(twin, PEAK_RUN_S)
	world.update(session, STEP_S)
	twin_world.update(twin, STEP_S)
	_check_peak(world, twin_world, PLAYER)
	var peak := _body(world, PLAYER).transform.basis
	world.update(session, STEP_S)
	check(_body(world, PLAYER).transform.basis.is_equal_approx(peak), "e: a pause leaves the look unchanged")
	_run(session, LOOK_S - PEAK_S)
	_run(twin, LOOK_S - PEAK_S)
	world.update(session, STEP_S)
	twin_world.update(twin, STEP_S)
	check(_body(world, PLAYER).transform.is_equal_approx(_body(twin_world, PLAYER).transform),
		"d: 0.25 s after the hit the body is the twin's again")


func test_world_a_new_race_has_no_look_left() -> void:
	var session := _world_session()
	var twin := _world_session()
	var world := RaceWorld.new()
	var twin_world := RaceWorld.new()
	await mount(world, WORLD_SIZE)
	await mount(twin_world, WORLD_SIZE)
	_pair(session, BUMPER, PLAYER)
	_pair(twin, BUMPER, PLAYER)
	_bump(session, BUMPER, PLAYER)
	world.update(session, STEP_S)
	twin_world.update(twin, STEP_S)
	var next := _world_session()
	world.update(next, STEP_S)
	twin_world.update(_world_session(), STEP_S)
	for id: String in ["cpu1", "cpu2", "cpu3", PLAYER]:
		check(_body(world, id).transform.is_equal_approx(_body(twin_world, id).transform),
			"f: %s in the new race is as in one with no hit" % id)


func test_world_near_view_keeps_the_pointer_upright_on_a_hit_car() -> void:
	var session := _world_session()
	var twin := _world_session()
	var world := RaceWorld.new()
	var twin_world := RaceWorld.new()
	await mount(world, WORLD_SIZE)
	await mount(twin_world, WORLD_SIZE)
	world.set_camera_view(CameraAbove.View.NEAR, 50.0)
	twin_world.set_camera_view(CameraAbove.View.NEAR, 50.0)
	_pair(session, BUMPER, PLAYER)
	_pair(twin, BUMPER, PLAYER)
	_bump(session, BUMPER, PLAYER)
	world.update(session, STEP_S)
	twin_world.update(twin, STEP_S)
	_run(session, PEAK_RUN_S)
	_run(twin, PEAK_RUN_S)
	world.update(session, STEP_S)
	twin_world.update(twin, STEP_S)
	check(not _body(world, PLAYER).transform.basis.is_equal_approx(_body(twin_world, PLAYER).transform.basis),
		"g: the hit car is pressed at the peak")
	var marker := _body(world, PLAYER).get_node("Marker") as Node3D
	check(marker.global_transform.basis.orthonormalized().is_equal_approx(
		world.camera.transform.basis.orthonormalized()), "g: the pointer stands upright to the camera on a hit car")


## A bump the rules make, with no event put in by hand: the hit car's top leans away from the bumper. The lean is read
## as the top's move from the twin's, in the race's own frame, so where the bump pushed the cars apart does not count.
func test_world_a_real_bump_leans_the_car_hit_away_from_the_bumper() -> void:
	var session := _world_session()
	var twin := _world_session()
	var world := RaceWorld.new()
	var twin_world := RaceWorld.new()
	await mount(world, WORLD_SIZE)
	await mount(twin_world, WORLD_SIZE)
	world.update(session, STEP_S)
	twin_world.update(twin, STEP_S)
	_park(twin, PLAYER, 0.0)
	_park(twin, BUMPER, BUMP_FROM_TILES)
	var events := _drive_into(session, BUMPER, PLAYER)
	check(_has_bump(events, BUMPER, PLAYER), "h: the rules make a bump from the bumper into the hit car")
	world.update(session, STEP_S)
	twin_world.update(twin, STEP_S)
	var hit := _body(world, PLAYER)
	var lean := hit.transform.basis * HIGH - _body(twin_world, PLAYER).transform.basis * HIGH
	var away := hit.transform.origin - _body(world, BUMPER).transform.origin
	check(lean.dot(away) > 0.0, "h: the top of the hit car leans away from the bumper, got %f" % lean.dot(away))


## Puts the hit car beside the bumper, across the track and overlapping it, and turns the bumper at the hit car at a
## steady speed: the rules make the bump on the next step, and its events are returned as the step made them.
func _drive_into(session: RaceSession, bumper: String, hit: String) -> Array[RallySimEvent]:
	# The rules make no bump in the countdown (rally_sim.gd step), so the race starts first.
	while session.sim.phase == RallySim.Phase.COUNTDOWN:
		session.run_for(STEP_S)
	_park(session, hit, 0.0)
	_park(session, bumper, BUMP_FROM_TILES)
	var car: RallyCar = session.sim.cars[bumper]
	var target: RallyCar = session.sim.cars[hit]
	car.heading = atan2(target.y - car.y, target.x - car.x)
	car.speed = BUMP_SPEED_TILES_PER_S
	return session.run_for(STEP_S)


func _has_bump(events: Array[RallySimEvent], bumper: String, hit: String) -> bool:
	for event: RallySimEvent in events:
		if event.kind == RallyCar.Event.BUMP and event.id == bumper and event.other_id == hit:
			return true
	return false
