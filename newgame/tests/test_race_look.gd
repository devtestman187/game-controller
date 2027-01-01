## How the race looks: the ramp is a wedge that the cars drive up, and the pointer over the player's car stays close
## to its head.
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(1280, 800)]
## The wedge as designed: 1.6 units high at the lip and 3 units long. At the lip the outer wall leans out 0.7 units
## over the curb, and the wall on the road's middle is beveled 0.55 units in, so that no part of it stands on the half
## where the rules lift no car.
const HIGH := 1.6
const LONG := 3.0
const BEVEL := 0.55
## Loop A's ramps as the rules have them: lip progress in tiles, and the half (1 is right of the heading).
const LIPS: Array[Vector2] = [Vector2(32.8, -1.0), Vector2(2.9, 1.0)]
## Before this look: 20964 triangles in 27 drawn parts. The slice may add 600 and 4. The four animal drivers, with their
## ears, snouts and faces, add about 1000 more (test_toy_in_games holds each to 4500).
const MOST_TRIANGLES := 22500
const MOST_PARTS := 31


## Every test here is about loop_a's ramps and the look's costs there, so the world and the races are loop_a's.
func _world(size := Vector2i(956, 440)) -> RaceWorld:
	var world := RaceWorld.new()
	await mount(world, size)
	world.update(_session(1))
	return world


func _session(race_seed: int) -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_a"
	return RaceSession.new(options, race_seed)


func _track() -> RallyTrack:
	return RallyTrack.by_id("loop_a")


func _at(progress: float, lateral: float, height: float) -> Vector3:
	var p := _track().point_beside(progress, lateral)
	return Vector3((p.x - 7.0) * 3.2, height, (p.y - 7.0) * 3.2)


func _ramp_points(world: RaceWorld) -> PackedVector3Array:
	return (world.ramps.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func _has(points: PackedVector3Array, want: Vector3) -> bool:
	for p in points:
		# Under the 0.075 of the flat shadow, so that a shadow's corner never stands in for a wall's.
		if p.distance_to(want) < 0.05:
			return true
	return false


func _put(session: RaceSession, progress: float, lateral: float) -> RallyCar:
	var car: RallyCar = session.sim.cars["you"]
	var p := _track().point_beside(progress, lateral)
	var tangent := _track().tangent_at(progress)
	car.x = p.x
	car.y = p.y
	car.heading = atan2(tangent.y, tangent.x)
	return car


func test_the_wedge_rises_well_above_the_road() -> void:
	var top := 0.0
	for p in _ramp_points(await _world()):
		top = maxf(top, p.y)
	# The lip's white edge lies a little above the slope.
	check(top >= HIGH and top <= HIGH + 0.1, "highest point %.2f, want %.1f" % [top, HIGH])


func test_the_wedge_starts_and_ends_where_the_rules_ramp_does() -> void:
	var points := _ramp_points(await _world())
	for ramp in LIPS:
		for across: float in [0.0, 1.0]:
			# 3 units are 0.9375 tiles before the lip.
			var foot := _at(ramp.x - 0.9375, ramp.y * across, 0.05)
			check(_has(points, foot), "ramp %.1f: no foot corner %s" % [ramp.x, foot])
		for lateral: float in [ramp.y * BEVEL / 3.2, ramp.y * (1.0 - BEVEL / 3.2)]:
			var lip := _at(ramp.x, lateral, HIGH)
			check(_has(points, lip), "ramp %.1f: no lip corner %s" % [ramp.x, lip])


func test_both_side_walls_slope_so_that_they_show_from_above() -> void:
	var points := _ramp_points(await _world())
	for ramp in LIPS:
		# Down to the road's edge (1 tile) and to its middle, from the beveled edges.
		for lateral: float in [ramp.y, 0.0]:
			var want := _at(ramp.x, lateral, 0.0)
			check(_has(points, want), "ramp %.1f: no wall foot %s" % [ramp.x, want])


func test_no_wall_stands_on_the_half_where_the_rules_lift_no_car() -> void:
	var track := _track()
	var wrong := 0
	for p in _ramp_points(await _world()):
		# The flat shadow lies higher than this and may reach across; the walls' feet stand on the ground.
		if p.y > 0.06:
			continue
		var x := p.x / 3.2 + 7.0
		var y := p.z / 3.2 + 7.0
		var side := -1.0 if fposmod(track.nearest_progress(x, y), track.length()) > 20.0 else 1.0
		if track.lateral_offset(x, y) * side < -0.05:
			wrong += 1
	eq(wrong, 0, "points on the ground on the other half")


func test_the_wheels_follow_the_slope_up_to_the_lip() -> void:
	var world := await _world()
	var session := _session(1)
	var lip := _at(32.8, 0.0, 0.0)
	# The left straight runs toward -z, so a point is LONG - (z - lip.z) units up the ramp. The car's middle stands
	# before the ramp with only its front wheels on it, at the foot, half way and close to the lip.
	for progress: float in [31.6, 31.8625, 32.3, 32.6]:
		_put(session, progress, -0.5)
		world.update(session)
		var body: Node3D = world.cars["you"]
		# The player with no look picked is blue, a bear: their truck's six wheels are at x 0.97 each side and these z,
		# from the vehicles' table. The middle axle hangs at the foot, which is looked at with the wheels themselves
		# (test_vehicles_race.gd).
		for wheel: Vector2 in [Vector2(-0.97, -1.38), Vector2(0.97, -1.38), Vector2(-0.97, 1.5), Vector2(0.97, 1.5)]:
			var touch := body.transform * Vector3(wheel.x, 0, wheel.y)
			var want := HIGH * maxf(0.0, LONG - (touch.z - lip.z)) / LONG
			check(absf(touch.y - want) < 0.06, "at %.2f wheel %s is %.2f high, the road %.2f" % [progress, wheel,
				touch.y, want])


# Shows the player's car `after_s` of race time later, at a progress and offset of the loop.
func _show_at(world: RaceWorld, session: RaceSession, after_s: float, progress: float, lateral: float) -> float:
	session.sim.time_s += after_s
	_put(session, progress, lateral)
	world.update(session)
	return world.cars["you"].position.y


func test_a_car_that_comes_onto_a_ramp_from_its_side_rises_over_150_ms() -> void:
	var world := await _world()
	var session := _session(1)
	# Beside ramp 1, then across the middle of the road onto it, 0.2 tiles short of the lip: the slope there is 1.26.
	eq(_show_at(world, session, 0.0, 32.6, 0.05), 0.0, "beside the ramp")
	var at_once := _show_at(world, session, 1.0 / 60.0, 32.6, -0.05)
	check(at_once < 0.3, "at once %.2f high" % at_once)
	var half_way := _show_at(world, session, 0.06, 32.6, -0.05)
	check(half_way > 0.4 and half_way < 0.9, "after about half the time %.2f high" % half_way)
	# 0.06 + 0.1 s since it was first seen there.
	var there := _show_at(world, session, 0.1, 32.6, -0.05)
	check(absf(there - 1.26) < 0.02, "after 0.15 s %.2f high" % there)
	# The shadow rides with the car, 0.11 over what it lies on.
	check(absf(world.shadows["you"].position.y - 1.37) < 0.05, "shadow at %.2f" % world.shadows["you"].position.y)


func test_a_car_that_drives_up_a_ramp_from_its_foot_is_on_the_slope_at_once() -> void:
	var world := await _world()
	var session := _session(1)
	_show_at(world, session, 0.0, 31.4, -0.5)
	# Steps of 0.2 tiles in 1/60 s are faster than any car. 1.26 is the slope 0.2 tiles short of the lip.
	var high := 0.0
	for progress: float in [31.6, 31.8, 32.0, 32.2, 32.4, 32.6]:
		high = _show_at(world, session, 1.0 / 60.0, progress, -0.5)
	check(absf(high - 1.26) < 0.05, "driving up %.2f high" % high)


func test_a_new_race_on_the_same_world_starts_without_an_old_ease() -> void:
	var world := await _world()
	var session := _session(1)
	session.sim.time_s = 5.0
	_show_at(world, session, 0.0, 32.6, 0.05)
	_show_at(world, session, 1.0 / 60.0, 32.6, -0.05)
	var next := _session(2)
	var high := _show_at(world, next, 0.0, 32.6, -0.5)
	check(absf(high - 1.26) < 0.05, "a new race %.2f high" % high)


func test_a_cars_shadow_lies_on_the_slope_and_not_under_it() -> void:
	var world := await _world()
	var session := _session(1)
	_put(session, 32.6, -0.5)
	world.update(session)
	# 0.2 tiles short of the lip: 1.6 * (1 - 0.2 / 0.9375) = 1.26, and the shadow floats 0.11 over what it lies on.
	var got := world.shadows["you"].position.y
	check(absf(got - 1.37) < 0.05, "shadow at %.2f" % got)


func test_the_pointer_is_small_and_close_over_the_players_head() -> void:
	var world := await _world()
	var body: Node3D = world.cars["you"]
	var marker := body.get_node("Marker") as MeshInstance3D
	var shape := marker.mesh.get_aabb()
	# The crown of the head, between the ears, is 0.95 * (1.25 + 0.95) = 2.09 over the neck at 1.05, so 3.14.
	var gap := marker.position.y + shape.position.y - 3.14
	check(gap >= 0.05 and gap <= 0.3, "tip %.2f over the head" % gap)
	check(shape.size.x <= 0.8 and shape.size.y <= 0.8, "pointer %s too big" % shape.size)
	# Over the head, which sits 0.25 behind the car's middle.
	check(absf(marker.position.x) < 0.05 and absf(marker.position.z - 0.25) < 0.05, "at %s" % marker.position)


func test_the_pointer_stays_by_the_head_and_in_the_picture_on_the_road_and_in_the_air() -> void:
	for screen in SCREENS:
		var world := await _world(screen)
		for moment: Vector2 in [Vector2(0.6, 0.0), Vector2(32.5, 0.0), Vector2(33.2, 1.0)]:
			var session := _session(1)
			var car := _put(session, moment.x, -0.5)
			if moment.y > 0.0:
				car.take_off(1.0, 0.5)
			world.update(session)
			var body: Node3D = world.cars["you"]
			var marker := body.get_node("Marker") as MeshInstance3D
			var shape := marker.mesh.get_aabb()
			var tip := marker.global_transform * Vector3(0, shape.position.y, 0)
			var top := marker.global_transform * Vector3(0, shape.end.y, 0)
			var head := body.global_transform * Vector3(0, 3.47, 0.25)
			var apart := world.camera.unproject_position(tip).distance_to(world.camera.unproject_position(head))
			check(apart < screen.y * 0.04, "%s at %.1f: %.0f px from the head" % [screen, moment.x, apart])
			var on_screen := world.camera.unproject_position(top)
			check(Rect2(Vector2.ZERO, screen).has_point(on_screen), "%s at %.1f: top at %s" % [screen, moment.x,
				on_screen])
		unmount()


func test_the_pointer_stands_upright_when_the_car_tips() -> void:
	var world := await _world()
	# On the slope, and just after takeoff, the car's nose is up.
	for flown: float in [0.0, 0.1]:
		var session := _session(1)
		var car := _put(session, 32.5, -0.5)
		if flown > 0.0:
			car.take_off(1.0, flown)
		world.update(session)
		var body: Node3D = world.cars["you"]
		check(body.basis.y.normalized().y < 0.99, "the car does not tip at all")
		var up := (body.get_node("Marker") as Node3D).global_transform.basis.y.normalized()
		check(up.y > 0.999, "flown %.1f: the pointer leans, up is %s" % [flown, up])


func _count(node: Node, total: Array[int]) -> void:
	var mesh: Mesh = null
	var times := 1
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	if node is MultiMeshInstance3D:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
		times = (node as MultiMeshInstance3D).multimesh.instance_count
	if mesh != null:
		total[1] += mesh.get_surface_count()
		for s in mesh.get_surface_count():
			var points: PackedVector3Array = (mesh as ArrayMesh).surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			total[0] += points.size() / 3 * times
	for child in node.get_children():
		_count(child, total)


func test_the_look_costs_at_most_600_triangles_and_4_draws_more() -> void:
	var world := await _world()
	var total: Array[int] = [0, 0]
	_count(world, total)
	check(total[0] <= MOST_TRIANGLES, "%d triangles" % total[0])
	check(total[1] <= MOST_PARTS, "%d drawn parts" % total[1])
	eq(world.ramps.mesh.get_surface_count(), 1, "both ramps in one surface")
