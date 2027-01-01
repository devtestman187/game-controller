## The big screen's picture does less work and shows the same: heads that are apart are not pushed round after round,
## and a car far from every screen edge gets its room without its outline. The old way, all rounds and every outline,
## runs beside it over a driven minute.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const ScreenRoom := preload("res://scripts/race/race_screen_room.gd")
const Spread := preload("res://scripts/race/race_spread.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Ramps := preload("res://scripts/race/race_ramps.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const OldSpread := preload("res://tests/old_spread.gd")

const SIZE := Vector2i(1920, 1080)
const STEP_S := 1.0 / 60.0
const CLOSE := 0.001
## A minute of race after a countdown of a few seconds.
const PICTURES := 60 * 60 + 5 * 60


## The spread as it was: all the rounds, whatever the heads do.
class AllRounds extends Spread:
	func _push(at: Array[Vector2], within: Array[Rect2]) -> void:
		for cycle in ROUNDS:
			for i in at.size():
				at[i] = at[i].clamp(within[i].position, within[i].end)
			for i in at.size():
				for j in range(i + 1, at.size()):
					var between := at[j] - at[i]
					var far := between.length()
					if far >= APART:
						continue
					var push := between.normalized() * (APART - far) / 2.0
					at[i] -= push
					at[j] += push


## The view as it was: every car's room from its whole outline.
class Outlined extends ScreenRoom:
	func room_of(id: String, most: float) -> Rect2:
		return _outlined_room(id, most)


func test_heads_that_are_apart_take_one_round() -> void:
	var spread := Spread.new()
	spread.offsets({"a": Vector2(0, 0), "b": Vector2(3, 0)}, INF)
	eq(spread.rounds_run, 1, "rounds for heads 3 widths apart")


func test_heads_at_one_point_are_still_pushed_apart() -> void:
	var spread := Spread.new()
	var out := spread.offsets({"a": Vector2(0, 0), "b": Vector2(0, 0)}, INF)
	check(spread.rounds_run > 1, "rounds: %d" % spread.rounds_run)
	check((out["a"] - out["b"]).length() > 0.9, "heads %.3f apart" % (out["a"] - out["b"]).length())


func test_a_car_in_the_middle_is_clear_and_one_off_the_screen_is_not() -> void:
	var track: RallyTrack = RallyTrack.by_id(RaceSession.TRACK_ID)
	var eye := Frame.camera_at(track, Vector2(SIZE)).affine_inverse()
	var screen := Frame.edges(Vector2(SIZE))
	eq(Frame.clear(eye, screen, Map.to_world(track, 5.8, 6.8), 4.0, 3.0), true, "a car inside the loop")
	eq(Frame.clear(eye, screen, Map.to_world(track, 40.0, 6.8), 4.0, 3.0), false, "a car far to the right")
	eq(Frame.clear(eye, screen, Map.to_world(track, 5.8, 40.0), 4.0, 3.0), false, "a car far below")
	eq(Frame.clear(eye, screen, Map.to_world(track, 5.8, -30.0), 4.0, 3.0), false, "a car far above")


# Wherever a car is called clear, the room worked out from points all over its reach is the whole room.
func test_a_clear_car_has_all_the_room() -> void:
	var track: RallyTrack = RallyTrack.by_id(RaceSession.TRACK_ID)
	var eye := Frame.camera_at(track, Vector2(SIZE)).affine_inverse()
	var screen := Frame.edges(Vector2(SIZE))
	var reach := 4.0
	var most := 3.0
	var clear := 0
	var short := 0
	for x in range(-80, 200):
		for y in range(-80, 200):
			var at := Map.to_world(track, x * 0.1, y * 0.1)
			if not Frame.clear(eye, screen, at, reach, most):
				continue
			clear += 1
			var points := PackedVector3Array()
			for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
				points.append(at + way * reach)
			if Frame.room(eye, screen, points, most) != Rect2(-most, -most, 2.0 * most, 2.0 * most):
				short += 1
	check(clear > 1000, "places called clear: %d" % clear)
	eq(short, 0, "clear places with less than all the room")


## The loop, counting how often the side of the road is searched for.
class Counted extends RallyTrack:
	var searches := 0

	func lateral_offset(x: float, y: float) -> float:
		searches += 1
		return super(x, y)


static func _counted() -> Counted:
	var out := Counted.new(RaceSession.TRACK_ID, Data.loop_a_waypoints(), Data.loop_a_items(), Data.loop_a_corners(),
		Data.LOOP_A_RABBIT_PROGRESS_TILES)
	out.ramps = Data.loop_a_ramps()
	return out


func test_a_car_short_of_every_ramp_is_not_searched_for_its_side() -> void:
	var track := _counted()
	# A tile and a half past a lip: behind that ramp, and the next one is further than a ramp's length (under a tile).
	var spot := track.point_at(track.ramps[0].lip_progress + 1.5)
	eq(Ramps.stance(track, Vector2(spot.x, spot.y), 0.0, 1.0), Vector2.ZERO, "stance")
	eq(track.searches, 0, "searches for the side")


func test_every_place_on_the_road_stands_as_it_did() -> void:
	var track := _counted()
	var worst := 0.0
	var tipped := 0
	for i in 600:
		for lateral: float in [-0.6, -0.2, 0.2, 0.6]:
			var spot := track.point_beside(track.length() * i / 600.0, lateral)
			var at := Vector2(spot.x, spot.y)
			var tangent := track.tangent_at(track.length() * i / 600.0)
			for turn: float in [0.0, 0.7, PI]:
				var yaw := atan2(tangent.y, tangent.x) + turn
				var want := _stance_as_it_was(track, at, yaw, 1.6)
				tipped += 1 if want != Vector2.ZERO else 0
				worst = maxf(worst, Ramps.stance(track, at, yaw, 1.6).distance_to(want))
	check(tipped > 100, "places on a ramp: %d" % tipped)
	check(worst <= CLOSE, "worst difference %.5f" % worst)


static func _stance_as_it_was(track: RallyTrack, at: Vector2, yaw: float, half_base: float) -> Vector2:
	var progress := track.nearest_progress(at.x, at.y)
	for ramp in track.ramps:
		var to_lip := fposmod(ramp.lip_progress - progress, track.length())
		if to_lip > track.length() / 2.0 or track.lateral_offset(at.x, at.y) * ramp.side <= 0.0:
			continue
		var tangent := track.tangent_at(progress)
		var reach := half_base * cos(angle_difference(atan2(tangent.y, tangent.x), yaw))
		var middle := Ramps.LONG_UNITS - to_lip * Map.UNITS_PER_TILE
		var front := Ramps.HEIGHT * maxf(middle + reach, 0.0) / Ramps.LONG_UNITS
		var rear := Ramps.HEIGHT * maxf(middle - reach, 0.0) / Ramps.LONG_UNITS
		if front > 0.0 or rear > 0.0:
			return Vector2((front + rear) / 2.0, atan2(front - rear, 2.0 * half_base))
	return Vector2.ZERO


func test_a_driven_minute_is_drawn_as_it_was() -> void:
	var session := _race()
	var view := PartyView.new()
	var old := PartyView.new()
	old._screen = Outlined.new(PartyView.CAR_SCALE, PartyView.DRIVER_SCALE)
	await mount(view, SIZE)
	await mount(old, SIZE)
	old._screen.spread = AllRounds.new()
	# The test is about the outline saving: the pushing ends as it did before, and test_race_party_settle bounds the
	# early end of today's.
	view._screen.spread = OldSpread.new()
	view.show_session(session)
	# A view takes its session's events, so the second view needs its own, alike, to get the bumps too.
	var twin := _race()
	old.show_session(twin)
	var worst := 0.0
	var poses_apart := 0
	for i in PICTURES:
		session.run_for(STEP_S)
		twin.run_for(STEP_S)
		view.update(STEP_S)
		old.update(STEP_S)
		worst = maxf(worst, _apart(_drawn(view), _drawn(old)))
		poses_apart += 0 if _posed(view) == _posed(old) else 1
	check(session.sim.time_s > 60.0 and not session.race_over(), "race time %.1f s" % session.sim.time_s)
	eq(twin.sim.time_s, session.sim.time_s, "the second race's time")
	check(worst <= CLOSE, "worst difference %.5f" % worst)
	eq(poses_apart, 0, "pictures with a driver in another pose")


# Which pose's mesh each driver wears. Each view builds its own meshes, so they are told apart by pose.
func _posed(view: PartyView) -> Array[int]:
	var out: Array[int] = []
	for id: String in view.cars:
		var mesh := (view.cars[id].get_node("Driver") as MeshInstance3D).mesh
		var worn := -1
		for i in Poses.POSES.size():
			var pose := Poses.POSES[i]
			if view._poses.mesh_of(id, pose.x as DriverState.Kind, pose.y) == mesh:
				worn = i
		out.append(worn)
	return out


func _race() -> RaceSession:
	var options := Options.new()
	options.laps = 100
	var seats: Array[RacePlayer] = []
	for i in RaceSession.MAX_PLAYERS:
		seats.append(RacePlayer.new("p%d" % i, i))
	var session := RaceSession.new(options, 1, seats)
	for seat in seats:
		session.set_away(seat.id, true)
	return session


# Every transform the cars are drawn with.
func _drawn(view: PartyView) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for id: String in view.cars:
		var body := view.cars[id]
		out.append(body.transform)
		out.append((body.get_node("Driver") as Node3D).transform)
		out.append(view._grounds.place_of(id))
	for i in view._cars.wheels.multimesh.instance_count:
		out.append(view._cars.wheels.multimesh.get_instance_transform(i))
	for i in view._cars._keys.multimesh.instance_count:
		out.append(view._cars._keys.multimesh.get_instance_transform(i))
	return out


static func _apart(a: Array[Transform3D], b: Array[Transform3D]) -> float:
	var worst := 0.0
	for i in a.size():
		worst = maxf(worst, a[i].origin.distance_to(b[i].origin))
		for axis in 3:
			worst = maxf(worst, a[i].basis[axis].distance_to(b[i].basis[axis]))
	return worst
