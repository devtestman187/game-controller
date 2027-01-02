## The rabbit's sign in loop_b's race for one, on a phone: whole and readable in Near, Far and Behind as the player's
## car comes up, with nothing in front of it and clear of every car. The big screen keeps its own spot.
extends "res://tests/case.gd"

const World := preload("res://scripts/race/race_world.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const Pieces := preload("res://scripts/race/race_pieces.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Town := preload("res://tests/test_race_town_loop_b.gd")
const Clear := preload("res://tests/test_race_props_clear.gd")

const PHONES: Array[Vector2i] = [Vector2i(956, 440), Vector2i(844, 390)]
const VIEW_NAMES: Array[String] = ["Near", "Far", "Behind"]
const STEP_S := 1.0 / 30.0
## A child of 6 reads it: the triangle and its "!" this high, for this long at least.
const TRIANGLE_LEAST_PX := 40.0
const MARK_LEAST_PX := 20.0
const SEEN_LEAST_S := 0.8
## The drive starts this far before the crossing, so that the views have eased into their places.
const RUN_UP_TILES := 6.0


func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	return RaceSession.new(options, 1)


# Lets the world place the sign as for crossing k's warning.
func _warn(world: World, session: RaceSession, k: int) -> void:
	session.sim.world.rabbit.come_back(-INF)
	session.sim.time_s = session.sim.world.rabbit.start_of(k) - 0.5 * Rules.RABBIT_WARN_S
	world.update(session)
	check(world.sign_post.visible, "no sign before crossing %d" % k)


# The player's car on the road's middle at that progress.
func _put(session: RaceSession, progress: float) -> void:
	var track := session.sim.track
	var p := fposmod(progress, track.length())
	var at: RallyVec = track.point_at(p)
	var along: RallyVec = track.tangent_at(p)
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	car.x = at.x
	car.y = at.y
	car.heading = atan2(along.y, along.x)
	car.lap.is_tracked = true
	car.lap.tracked = p


# The sign's world points: the red triangle's, or the dark "!"'s above the post.
func _part(post: MeshInstance3D, mark: bool) -> PackedVector3Array:
	var arrays := post.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var out := PackedVector3Array()
	for i in points.size():
		var c := colors[i]
		var red := c.r > 0.6 and c.g < 0.3 and c.b < 0.3
		var dark := c.get_luminance() < 0.3 and points[i].y > 2.05
		if (dark if mark else red):
			out.append(post.transform * points[i])
	return out


func _flat_box(camera: Camera3D, points: PackedVector3Array) -> Rect2:
	var box := Rect2(camera.unproject_position(points[0]), Vector2.ZERO)
	for p in points:
		box = box.expand(camera.unproject_position(p))
	return box


func _hidden(camera: Camera3D, points: PackedVector3Array, boxes: Array[Array]) -> bool:
	for p in points:
		for one in boxes:
			var into: Transform3D = one[0]
			var solid: AABB = one[1]
			if solid.intersects_segment(into * camera.position, into * p) != null:
				return true
	return false


# Whole in the picture, large enough, and nothing of the town or hedge in front.
func _reads(world: World, size: Vector2i, boxes: Array[Array]) -> bool:
	var triangle := _part(world.sign_post, false)
	for p in triangle:
		if world.camera.is_position_behind(p):
			return false
	var box := _flat_box(world.camera, triangle)
	var mark := _flat_box(world.camera, _part(world.sign_post, true))
	return (Rect2(Vector2.ZERO, Vector2(size)).encloses(box) and box.size.y >= TRIANGLE_LEAST_PX
		and mark.size.y >= MARK_LEAST_PX and not _hidden(world.camera, triangle, boxes))


# The longest the sign reads without a break while the car drives up to the crossing. Only the time the warning lasts
# before the rabbit sets off counts: a sign the car has passed by then warns nobody.
func _seen_s(size: Vector2i, view: int, boxes: Array[Array]) -> float:
	var session := _session()
	var world := World.new()
	await mount(world, size)
	world.set_camera_view(view as CameraAbove.View, CameraAbove.TILT_START_DEG)
	_warn(world, session, 0)
	# A time that went back starts the camera anew.
	session.sim.time_s = 0.0
	var crossing := session.sim.track.rabbit_progress
	var best := 0.0
	var now := 0.0
	var left := RUN_UP_TILES / Rules.CRUISE_TILES_PER_S
	while left > 0.0:
		_put(session, crossing - left * Rules.CRUISE_TILES_PER_S)
		world.update(session, STEP_S)
		now = now + STEP_S if left <= Rules.RABBIT_WARN_S and _reads(world, size, boxes) else 0.0
		best = maxf(best, now)
		session.sim.time_s += STEP_S
		left -= STEP_S
	unmount()
	return best


func test_the_sign_reads_in_every_phone_view_as_the_car_comes_up() -> void:
	var boxes: Array[Array] = Town.new()._boxes()
	check(boxes.size() >= 150, "only %d things and hedge pieces stand" % boxes.size())
	for size in PHONES:
		for view in VIEW_NAMES.size():
			var seen := await _seen_s(size, view, boxes)
			print("sign %s %s: %.2f s" % [VIEW_NAMES[view], size, seen])
			check(seen >= SEEN_LEAST_S, "%s %s: the sign reads for %.2f s" % [VIEW_NAMES[view], size, seen])


func test_no_car_place_touches_the_phones_sign() -> void:
	var clear := Clear.new()
	var cars: Array[Vector4] = clear._cars()
	check(cars.size() >= 800, "only %d car places" % cars.size())
	var session := _session()
	var world := World.new()
	await mount(world, PHONES[0])
	for k in 2:
		_warn(world, session, k)
		var post := world.sign_post
		var into := clear._into(cars, clear._round("RabbitSign", post.mesh, post.transform))
		check(into <= 0.0, "crossing %d: the sign reaches %.2f tiles into a car's place" % [k, into])


# The spot as it was before the phone got its own: 3 tiles before the crossing, 2 left of the road's middle. loop_b's
# board is 18 by 12 tiles of 3.2 units.
func test_the_big_screens_sign_keeps_its_spot() -> void:
	var session := _session()
	var track := session.sim.track
	var parent := Node3D.new()
	var pieces := Pieces.new(Kit.new(), track, parent)
	session.sim.world.rabbit.come_back(-INF)
	for k in 2:
		pieces.place(session.sim, "", session.sim.world.rabbit.start_of(k) - 0.5 * Rules.RABBIT_WARN_S)
		var at := track.point_beside(track.rabbit_progress - 3.0, -2.0)
		var want := Vector3((at.x - 9.0) * 3.2, 0.0, (at.y - 6.0) * 3.2)
		var got := pieces.sign_post.position
		check(got.distance_to(want) < 0.01, "crossing %d: the sign at %s, want %s" % [k, got, want])
	parent.free()
