## The drivers' poses and motion in the lone phone's race, where they are seen from behind.
extends "res://tests/case.gd"

const World := preload("res://scripts/race/race_world.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

## A landscape phone.
const PHONE := Vector2i(844, 390)
## The raised hand of the winner: 2.65 over the neck and 0.42 round, so the mesh's top is at 3.07.
const WIN_TOP := 3.07
## Every pose as (kind, side).
const POSES: Array[Vector2i] = [Vector2i(DriverState.Kind.PLAIN, 0), Vector2i(DriverState.Kind.TURN, -1),
	Vector2i(DriverState.Kind.TURN, 1), Vector2i(DriverState.Kind.BUMP, 0), Vector2i(DriverState.Kind.BUMPED, 0),
	Vector2i(DriverState.Kind.GAIN, 0), Vector2i(DriverState.Kind.WIN, 0)]
## How far each pose tips at most, as (roll, pitch) in degrees beside its (kind, side): a turn leans 6 into its bend,
## a bump nods 8 forward, a bumped driver wobbles 6 to both sides, and the others stay upright.
const TIPS: Dictionary[Vector2i, Array] = {
	Vector2i(DriverState.Kind.TURN, -1): [Vector2(-6, 0)], Vector2i(DriverState.Kind.TURN, 1): [Vector2(6, 0)],
	Vector2i(DriverState.Kind.BUMP, 0): [Vector2(0, 8)],
	Vector2i(DriverState.Kind.BUMPED, 0): [Vector2(-6, 0), Vector2(6, 0)]}
## Places on loop A, as (progress in tiles, half): the flat straight, and the first ramp just short of its lip.
const PLACES: Array[Vector2] = [Vector2(10.0, 0.5), Vector2(32.6, -0.5)]


func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_a"
	return RaceSession.new(options, 1)


func _world(session: RaceSession) -> World:
	var world := World.new()
	await mount(world, PHONE)
	world.update(session)
	return world


func _driver(world: World, id := "you") -> MeshInstance3D:
	return world.cars[id].get_node("Driver") as MeshInstance3D


func _finish_first(world: World, session: RaceSession) -> void:
	session.sim.cars["you"].finished = true
	# The places go by the tick a car finished on.
	session.sim.finish_ticks["you"] = 1
	world.update(session, 0.05)


func _wear(world: World, session: RaceSession, id: String, pose: Vector2i) -> void:
	var state: DriverState = world._poses.of(id)
	state.kind = pose.x as DriverState.Kind
	state.side = pose.y
	state.turn = 1.0 if state.kind == DriverState.Kind.TURN else 0.0
	state.since_s = 0.0
	world.update(session, 0.0)


func test_the_winner_raises_a_hand_in_the_lone_race() -> void:
	var session := _session()
	var world := await _world(session)
	_finish_first(world, session)
	var top := _driver(world).mesh.get_aabb().end.y
	check(absf(top - WIN_TOP) < 0.05, "the winner's top: got %.2f, want %.2f" % [top, WIN_TOP])


func test_a_computer_driver_wears_their_pose_too() -> void:
	var session := _session()
	var world := await _world(session)
	var plain := _driver(world, "cpu2").mesh
	_wear(world, session, "cpu2", Vector2i(DriverState.Kind.BUMPED, 0))
	check(_driver(world, "cpu2").mesh != plain, "cpu2 is still plain when bumped")


func test_a_new_race_on_the_same_world_starts_plain_and_upright() -> void:
	var session := _session()
	var world := await _world(session)
	var plain := _driver(world).mesh
	_finish_first(world, session)
	world.update(session, 0.2)
	check(_driver(world).mesh != plain, "no pose in the first race")
	world.update(_session(), 0.0)
	eq(_driver(world).mesh.get_instance_id(), plain.get_instance_id(), "the mesh in the new race")
	# 1.05 is where a driver sits: the winner's bounce is gone.
	check(absf(_driver(world).position.y - 1.05) < 0.001, "seat: got %.3f, want 1.050" % _driver(world).position.y)


func test_the_meshes_are_built_once() -> void:
	var session := _session()
	var world := await _world(session)
	var plain := _driver(world).mesh
	_finish_first(world, session)
	var first := _driver(world).mesh
	check(first != plain, "no pose in the first race")
	var again := _session()
	world.update(again, 0.05)
	_finish_first(world, again)
	eq(_driver(world).mesh.get_instance_id(), first.get_instance_id(), "the winner's mesh in a second race")


func test_a_bumping_driver_nods_toward_the_cars_front() -> void:
	var session := _session()
	var world := await _world(session)
	var state: DriverState = world._poses.of("you")
	state.kind = DriverState.Kind.BUMP
	state.since_s = 0.2
	world.update(session, 0.1)
	# Half way through the 0.6 s nod: 8 degrees, so the up axis leans sin 8 = 0.139 of its length toward -Z.
	var up := _driver(world).basis.y.normalized()
	check(absf(up.z + 0.139) < 0.01, "the up axis: got z %.3f, want -0.139" % up.z)


func test_a_pose_swaps_the_mesh_and_adds_nothing_to_draw() -> void:
	var session := _session()
	var world := await _world(session)
	var before := world.find_children("*", "GeometryInstance3D", true, false).size()
	var plain := _driver(world).mesh
	for pose in POSES:
		_wear(world, session, "you", pose)
		eq(_driver(world).mesh.get_surface_count(), 1, "surfaces of pose %s" % pose)
		check(pose.x == DriverState.Kind.PLAIN or _driver(world).mesh != plain, "pose %s is not worn" % pose)
		eq(world.find_children("*", "GeometryInstance3D", true, false).size(), before, "parts in pose %s" % pose)


func test_no_poses_arms_or_hands_cover_the_pointer_on_the_flat_or_a_ramp() -> void:
	var session := _session()
	var world := await _world(session)
	var plain := _driver(world).mesh
	for place in PLACES:
		_put(session, place)
		# Past the ramp's easing, so the car stands on the slope.
		for i in 2:
			session.sim.time_s += 0.5
			world.update(session)
		for pose in POSES:
			_wear(world, session, "you", pose)
			check(pose.x == DriverState.Kind.PLAIN or _driver(world).mesh != plain, "pose %s is not worn" % pose)
			# Upright too: every move starts and ends there.
			for tip: Vector2 in [Vector2.ZERO] + TIPS.get(pose, []):
				var motion: RefCounted = world._poses.motion_on(_driver(world))
				motion.set("roll_rad", deg_to_rad(tip.x))
				motion.set("pitch_rad", deg_to_rad(tip.y))
				world.update(session, 0.0)
				var covering := _covering(world, pose)
				eq(covering, 0, "arm triangles over the pointer, at %s pose %s tip %s" % [place, pose, tip])


func _put(session: RaceSession, place: Vector2) -> void:
	var car: RallyCar = session.sim.cars["you"]
	var at := session.sim.track.point_beside(place.x, place.y)
	var tangent := session.sim.track.tangent_at(place.x)
	car.x = at.x
	car.y = at.y
	car.heading = atan2(tangent.y, tangent.x)


func _on_screen(world: World, node: Node3D, points: PackedVector3Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(world.camera.unproject_position(node.global_transform * p))
	return out


# How far in front of the camera a point of `node` is.
func _depth(world: World, node: Node3D, point: Vector3) -> float:
	return -(world.camera.global_transform.affine_inverse() * (node.global_transform * point)).z


# The arm and hand triangles of the player's driver that are drawn over the pointer: they cross its outline on the
# screen and are nearer than its middle.
func _covering(world: World, pose: Vector2i) -> int:
	var marker := world.cars["you"].get_node("Marker") as MeshInstance3D
	var marked: PackedVector3Array = marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var outline := Geometry2D.convex_hull(_on_screen(world, marker, marked))
	var far := _depth(world, marker, marker.mesh.get_aabb().get_center())
	var driver := _driver(world)
	var arrays := driver.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var count := 0
	for first in range(0, points.size(), 3):
		var corners := points.slice(first, first + 3)
		if not _of_an_arm(corners[0], colors[first], pose):
			continue
		var near := _depth(world, driver, (corners[0] + corners[1] + corners[2]) / 3.0) < far
		if near and not Geometry2D.intersect_polygons(_on_screen(world, driver, corners), outline).is_empty():
			count += 1
	return count


# An arm is the car's color darkened by 0.3; a hand is white and within its radius of where the pose holds it.
func _of_an_arm(point: Vector3, color: Color, pose: Vector2i) -> bool:
	if pose.x == DriverState.Kind.PLAIN:
		return false
	# The player's car is blue, the first of the kit's colors.
	var arm: Color = PlayerColors.COLORS[0].darkened(0.3)
	if absf(color.r - arm.r) + absf(color.g - arm.g) + absf(color.b - arm.b) < 0.02:
		return true
	var side := pose.y if pose.y != 0 else 1
	for hand in DriverMesh._hands(pose.x as DriverState.Kind):
		if color.r > 0.95 and color.b > 0.95 and point.distance_to(hand * Vector3(side, 1, 1)) < 0.45:
			return true
	return false
