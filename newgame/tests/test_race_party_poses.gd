## What the drivers show on the big screen: the reaction's pose, from meshes built before the race, inside the reach the
## framing relies on and on the screen, without hiding a neighbor's face.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const NoHitLook := preload("res://tests/no_hit_look.gd")

const STEP_S := 1.0 / 60.0
const MINUTE_STEPS := 3600
## Points and faces are looked at every so many pictures: a car has moved little in between.
const LOOK_EVERY := 4
## A forced pose is changed this often, so that each car wears each pose many times in a minute.
const POSE_PICTURES := 30
## Every pose as (kind, side).
const POSES: Array[Vector2i] = [Vector2i(DriverState.Kind.PLAIN, 0), Vector2i(DriverState.Kind.TURN, -1),
	Vector2i(DriverState.Kind.TURN, 1), Vector2i(DriverState.Kind.GAIN, 0), Vector2i(DriverState.Kind.BUMP, 0),
	Vector2i(DriverState.Kind.BUMPED, 0), Vector2i(DriverState.Kind.WIN, 0)]
## When each pose's motion is furthest from rest, by kind: the nod and bounces half way, the wobble at both swings.
const FURTHEST_S: Dictionary[int, Array] = {
	DriverState.Kind.PLAIN: [0.0], DriverState.Kind.TURN: [1.0], DriverState.Kind.GAIN: [0.225],
	DriverState.Kind.BUMP: [0.3], DriverState.Kind.BUMPED: [0.3, 0.5], DriverState.Kind.WIN: [0.3]}
## The head is a ball in the driver's mesh: its middle over the neck and its half width, in the driver's units.
const HEAD_MIDDLE := Vector3(0, 1.25, 0)
const HEAD_HALF := 0.95
## A hand is 0.84 across and a head 1.9: an arm lying over a neighbor's face may hide this share of it.
const HIDDEN_MOST := 0.84 / 1.9
## The arms: shoulder (mirrored for the driver's right), arm and hand radius.
const SHOULDER := Vector3(0.5, 0.45, 0.0)
const ARM_RADIUS := 0.24
const HAND_RADIUS := 0.42
## Face samples along each way across the head's disc.
const SAMPLES := 11


func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	options.laps = 5
	var seats: Array[RacePlayer] = []
	for i in 4:
		seats.append(RacePlayer.new("p%d" % i, i))
	var session := RaceSession.new(options, 1, seats)
	for seat in seats:
		session.set_away(seat.id, true)
	return session


func _view(session: RaceSession, size: Vector2i) -> View:
	var view := View.new()
	await mount(view, size)
	view.show_session(session)
	return view


func _driver(view: View, id: String) -> MeshInstance3D:
	return view.cars[id].get_node("Driver") as MeshInstance3D


func _force(view: View, id: String, pose: Vector2i) -> void:
	var state: DriverState = view._poses.of(id)
	state.kind = pose.x as DriverState.Kind
	state.side = pose.y
	view._poses.dress()


# Every mesh a driver can wear, by car id in POSES' order.
func _wardrobe(view: View) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for id: String in view.cars:
		var meshes: Array[ArrayMesh] = []
		for pose in POSES:
			meshes.append(view._poses.mesh_of(id, pose.x as DriverState.Kind, pose.y))
		out[id] = meshes
	return out


func test_a_real_race_dresses_each_driver_in_the_reactions_pose_and_builds_nothing() -> void:
	var session := _session()
	var view := await _view(session, Vector2i(1920, 1080))
	var wardrobe := _wardrobe(view)
	var shown: Dictionary[DriverState.Kind, bool] = {}
	var wrong := 0
	var built := 0
	var rest := _driver(view, "p0").basis
	var tipped := 0
	for step in MINUTE_STEPS:
		session.run_for(STEP_S)
		view.update(STEP_S)
		tipped += 0 if _driver(view, "p0").basis.is_equal_approx(rest) else 1
		for id: String in view.cars:
			var state: DriverState = view._poses.of(id)
			var mesh := _driver(view, id).mesh as ArrayMesh
			shown[state.kind] = true
			wrong += 0 if mesh == view._poses.mesh_of(id, state.kind, state.side) else 1
			built += 0 if wardrobe[id].has(mesh) else 1
	check(tipped > 0, "a minute of racing never tips the driver")
	eq(wrong, 0, "drivers not in their reaction's pose")
	eq(built, 0, "meshes that were not there before the race")
	for kind: DriverState.Kind in [DriverState.Kind.TURN, DriverState.Kind.BUMP, DriverState.Kind.BUMPED]:
		check(shown.has(kind), "a minute of racing shows %s" % DriverState.Kind.find_key(kind))


func test_a_winner_wears_the_win_and_a_new_race_starts_plain() -> void:
	var view := await _view(_session(), Vector2i(1920, 1080))
	_force(view, "p0", Vector2i(DriverState.Kind.WIN, 0))
	var plain: ArrayMesh = view._poses.mesh_of("p0", DriverState.Kind.PLAIN, 0)
	check(_driver(view, "p0").mesh != plain, "the forced winner wears the plain mesh")
	view.show_session(_session())
	for id: String in view.cars:
		eq(view._poses.of(id).kind, DriverState.Kind.PLAIN, "%s's reaction in a new race" % id)
		check(_driver(view, id).mesh == view._poses.mesh_of(id, DriverState.Kind.PLAIN, 0), "%s plain" % id)


func test_the_box_on_the_screen_follows_the_pose_shown() -> void:
	var session := _session()
	var view := await _view(session, Vector2i(1920, 1080))
	# Headed up the screen, the driver's flung hands stick out sideways, past the car's own width.
	(session.sim.cars["p0"] as RallyCar).heading = -PI / 2.0
	# Still in the countdown: the car stays where it is and the picture takes its heading.
	for picture in 6:
		session.run_for(STEP_S)
		view.update(STEP_S)
	# Without the car and its shadow, so that the box is the driver's (and the car's own place under them).
	view._screen.outlines["p0"][0] = PackedVector3Array()
	view._screen.outlines["p0"][1] = PackedVector3Array()
	var hands: Array[Vector2] = []
	for hand: Vector3 in _hands(Vector2i(DriverState.Kind.BUMPED, 0)):
		# The outer side of each hand, 0.3 of its 0.42 out from its middle: well past a plain head's side.
		var outer := hand + Vector3(signf(hand.x) * 0.3, 0, 0)
		hands.append(view.camera.unproject_position(_driver(view, "p0").global_transform * outer))
	var held: Dictionary[int, int] = {}
	for kind: int in [DriverState.Kind.PLAIN, DriverState.Kind.BUMPED]:
		_force(view, "p0", Vector2i(kind, 0))
		view._screen.box_cars()
		held[kind] = int(view.car_boxes[0].has_point(hands[0])) + int(view.car_boxes[0].has_point(hands[1]))
		if kind == DriverState.Kind.PLAIN:
			check(not view.car_boxes[0].has_point(hands[0]), "the driver's right hand lies inside a plain driver's box")
	eq(held[DriverState.Kind.BUMPED], 2, "hands inside the box of a bumped driver")


# Puts the driver where `since_s` into the pose's motion has them, by the way a picture does.
func _move(view: View, id: String, since_s: float) -> void:
	var state: DriverState = view._poses.of(id)
	state.since_s = since_s
	state.turn = 1.0
	view._poses.move(1.0)
	view._turn_face(view.cars[id])


func test_the_driver_leans_and_nods_on_the_screens_car() -> void:
	var view := await _view(_session(), Vector2i(1920, 1080))
	_force(view, "p0", Vector2i(DriverState.Kind.PLAIN, 0))
	_move(view, "p0", 0.0)
	var rest := _driver(view, "p0").transform * HEAD_MIDDLE
	# The car drives toward -Z and its right is +X.
	_force(view, "p0", Vector2i(DriverState.Kind.TURN, 1))
	_move(view, "p0", 1.0)
	var leant := _driver(view, "p0").transform * HEAD_MIDDLE
	check(leant.x > rest.x + 0.1, "head in a right bend at x %.3f, at rest %.3f" % [leant.x, rest.x])
	_force(view, "p0", Vector2i(DriverState.Kind.BUMP, 0))
	_move(view, "p0", 0.3)
	var nodded := _driver(view, "p0").transform * HEAD_MIDDLE
	check(nodded.z < rest.z - 0.1, "head in a nod at z %.3f, at rest %.3f" % [nodded.z, rest.z])
	_force(view, "p0", Vector2i(DriverState.Kind.WIN, 0))
	var seat := _driver(view, "p0").position.y
	_move(view, "p0", 0.3)
	var sunk := _driver(view, "p0").position.y
	check(sunk < seat - 0.1, "a bouncing winner at y %.3f, seated %.3f" % [sunk, seat])


# Each car's points in all poses, each once.
func _all_points(view: View) -> Dictionary[String, PackedVector3Array]:
	var out: Dictionary[String, PackedVector3Array] = {}
	for id: String in view.cars:
		var unique: Dictionary[Vector3, bool] = {}
		for pose in POSES:
			var mesh: ArrayMesh = view._poses.mesh_of(id, pose.x as DriverState.Kind, pose.y)
			for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				unique[p] = true
		out[id] = PackedVector3Array(unique.keys())
	return out


# Each car's driver without arms: head, hat and body, as the plain mesh has them, each point once.
func _bare_points(view: View) -> Dictionary[String, PackedVector3Array]:
	var out: Dictionary[String, PackedVector3Array] = {}
	for id: String in view.cars:
		var unique: Dictionary[Vector3, bool] = {}
		var mesh: ArrayMesh = view._poses.mesh_of(id, DriverState.Kind.PLAIN, 0)
		for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			unique[p] = true
		out[id] = PackedVector3Array(unique.keys())
	return out


# How many points of the driver's head, hat and body are off the screen; in a turn with the head turned 30 degrees. The
# arms are covered by the share of pictures with a hand off the screen (test_race_party_wide.gd).
func _off_screen(view: View, id: String, pose: Vector2i, points: PackedVector3Array) -> int:
	var screen := view.get_viewport().get_visible_rect()
	var yaws: Array[float] = [0.0]
	if pose.x == DriverState.Kind.TURN:
		yaws.assign([-30.0, 30.0])
	var out := 0
	for yaw in yaws:
		var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)))
		for p: Vector3 in view.cars[id].transform * _driver(view, id).transform * turned * points:
			out += 0 if screen.has_point(view.camera.unproject_position(p)) else 1
	return out


# The share of `b`'s head, as a disc on the screen, that lies behind the arms and hands `a` has out.
func _hidden(view: View, a: String, pose: Vector2i, b: String) -> float:
	var camera := view.camera
	var theirs := _driver(view, b).global_transform
	var middle := theirs * HEAD_MIDDLE
	var head := HEAD_HALF * theirs.basis.get_scale().x
	var at := camera.unproject_position(middle)
	var radius := camera.unproject_position(middle + camera.global_basis.x * head).distance_to(at)
	var mine := _driver(view, a).global_transform
	var unit := mine.basis.get_scale().x
	var arms: Array[Array] = []
	for hand: Vector3 in _hands(pose):
		var from := mine * (SHOULDER * Vector3(signf(hand.x), 1, 1))
		var to := mine * hand
		var per_unit := radius / head * unit
		# Each arm as its two ends on the screen, their depths, and the arm's and hand's radius there.
		arms.append([camera.unproject_position(from), camera.unproject_position(to), _depth(view, from),
			_depth(view, to), ARM_RADIUS * per_unit, HAND_RADIUS * per_unit])
	var behind := _depth(view, middle)
	var samples := 0
	var hidden := 0
	for i in SAMPLES:
		for j in SAMPLES:
			var off := Vector2(i, j) / (SAMPLES - 1) * 2.0 - Vector2.ONE
			if off.length() > 1.0:
				continue
			samples += 1
			var surface := behind - head * sqrt(1.0 - off.length_squared())
			var p := at + off * radius
			for arm in arms:
				if _covers(arm, p, surface, unit):
					hidden += 1
					break
	return float(hidden) / samples


func _covers(arm: Array, p: Vector2, surface: float, unit: float) -> bool:
	var from: Vector2 = arm[0]
	var to: Vector2 = arm[1]
	if p.distance_to(to) <= arm[5] and arm[3] - HAND_RADIUS * unit < surface:
		return true
	var near := Geometry2D.get_closest_point_to_segment(p, from, to)
	var along := from.distance_to(near) / maxf(from.distance_to(to), 0.001)
	return p.distance_to(near) <= arm[4] and lerpf(arm[2], arm[3], along) - ARM_RADIUS * unit < surface


func _depth(view: View, point: Vector3) -> float:
	return -(view.camera.global_transform.affine_inverse() * point).z


# Where the hands are: the approved sketch's poses; the plain driver has no arms out.
func _hands(pose: Vector2i) -> Array[Vector3]:
	match pose.x:
		DriverState.Kind.TURN:
			return [Vector3(-1.47 * pose.y, 0.34, 0.86), Vector3(1.17 * pose.y, 1.34, 0.67)]
		DriverState.Kind.BUMP:
			return [Vector3(-0.85, 0.7, 1.55), Vector3(0.85, 0.7, 1.55)]
		DriverState.Kind.BUMPED:
			return [Vector3(-1.73, 1.22, 0.0), Vector3(1.95, 0.33, 0.0)]
		DriverState.Kind.GAIN:
			return [Vector3(-1.65, 2.0, 0.1), Vector3(1.65, 2.0, 0.1)]
		DriverState.Kind.WIN:
			return [Vector3(-1.8, 2.65, 0.1), Vector3(1.8, 2.65, 0.1)]
		_:
			return []


func test_a_driven_minute_keeps_every_pose_in_reach_on_the_screen_and_off_the_neighbors_face() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(956, 440)]:
		var session := _session()
		var view := await _view(session, size)
		# The hit look is off: a driven race's bumps would lean cars here (no_hit_look.gd); the hit has its own test.
		view._poses._hits = NoHitLook.new()
		var points := _all_points(view)
		var bare := _bare_points(view)
		var ids: Array[String] = view.cars.keys()
		var beyond := 0
		var outside := 0
		var most := 0.0
		for step in MINUTE_STEPS:
			session.run_for(STEP_S)
			view.update(STEP_S)
			if step % LOOK_EVERY != 0:
				continue
			for i in ids.size():
				var id := ids[i]
				var pose := POSES[(int(step / float(POSE_PICTURES)) + i) % POSES.size()]
				_force(view, id, pose)
				var furthest: Array = FURTHEST_S[pose.x]
				_move(view, id, furthest[int(step / float(LOOK_EVERY)) % furthest.size()])
				var body := view.cars[id]
				var reach := view._screen.reach[id].x + 0.001
				for p: Vector3 in body.transform * _driver(view, id).transform * points[id]:
					if p.distance_to(body.position) > reach:
						beyond += 1
				outside += _off_screen(view, id, pose, bare[id])
				for other in ids:
					if other != id:
						most = maxf(most, _hidden(view, id, pose, other))
		eq(beyond, 0, "%s: points of a pose past the car's reach" % size)
		eq(outside, 0, "%s: points of a head, hat or body off the screen" % size)
		check(most <= HIDDEN_MOST, "%s: %.2f of a face hidden, want %.2f at most" % [size, most, HIDDEN_MOST])
		print("poses %s: most of a neighbor's face hidden %.3f" % [size, most])
		unmount()


# The tightest the spread ever draws heads: all four cars at one point, in every pose.
func test_four_cars_at_one_point_hide_little_of_each_others_faces() -> void:
	var session := _session()
	var view := await _view(session, Vector2i(1920, 1080))
	var most := 0.0
	for spot: float in [0.0, 5.0, 9.0, 14.0, 18.0, 23.0, 27.0]:
		var at := session.sim.track.point_beside(spot, 0.0)
		var along := session.sim.track.tangent_at(spot)
		for car: RallyCar in session.sim.cars.values():
			car.x = at.x
			car.y = at.y
			car.heading = atan2(along.y, along.x)
		for picture in 120:
			view.update(STEP_S)
		for pose in POSES:
			for since_s: float in FURTHEST_S[pose.x]:
				for id: String in view.cars:
					_force(view, id, pose)
					_move(view, id, since_s)
				for id: String in view.cars:
					for other: String in view.cars:
						if other != id:
							most = maxf(most, _hidden(view, id, pose, other))
	check(most > 0.0, "no arm reaches a neighbor at all: the measure sees nothing")
	check(most <= HIDDEN_MOST, "%.2f of a face hidden, want %.2f at most" % [most, HIDDEN_MOST])
	print("poses at one point: most of a neighbor's face hidden %.3f" % most)
