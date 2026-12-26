## The drivers' heads on the big screen: they look where the car goes, chin a little up, stay inside the reach the
## framing relies on, and no hat hangs over the eyes like a brow.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

## The sketch's chin angle (town.gd, CHIN_UP).
const CHIN_UP_RAD := 0.35
## Seat 3 is teal, the "green" player, whose hat is the cap.
const CAP_SEAT := 3
const TEAL := Color("#1acfbe")
const STEP_S := 1.0 / 60.0
const MINUTE_STEPS := 3600
## In the driver's units from the head's middle. The open eye of a face is at height 0.1 to 0.16 and at most 0.25 high,
## so its top is under 0.42; a cap stays over that and behind the face's front.
const CAP_LOWEST := 0.42
const CAP_FRONT := 0.99
const HEAD_MIDDLE := Vector3(0, 1.25, 0)
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")


func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	options.laps = 5
	var seats: Array[RacePlayer] = []
	for i in 4:
		seats.append(RacePlayer.new("p%d" % i, i))
	return RaceSession.new(options, 1, seats)


func _view(session: RaceSession, size: Vector2i) -> View:
	var view := View.new()
	await mount(view, size)
	view.show_session(session)
	return view


func _driver(view: View, id: String) -> MeshInstance3D:
	return view.cars[id].get_node("Driver") as MeshInstance3D


func _vertices(mesh: Mesh) -> PackedVector3Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func test_each_head_looks_where_its_car_goes_with_the_chin_up() -> void:
	for heading: float in [0.0, PI / 2.0, PI, -PI / 2.0, 0.7]:
		var session := _session()
		var view := await _view(session, Vector2i(1920, 1080))
		var car: RallyCar = session.sim.cars["p0"]
		car.heading = heading
		# Still in the countdown: the car stays where it is and the picture takes its heading.
		for i in 6:
			session.run_for(STEP_S)
			view.update(STEP_S)
		# The rules' x and y are the world's x and z.
		var want := Vector3(cos(heading) * cos(CHIN_UP_RAD), sin(CHIN_UP_RAD), sin(heading) * cos(CHIN_UP_RAD))
		var got := _driver(view, "p0").global_basis.orthonormalized().z
		check(got.distance_to(want) < 0.01, "heading %.2f: the face looks along %s, want %s" % [heading, got, want])
		unmount()


func test_a_driven_minute_keeps_every_head_and_hat_in_reach_and_on_the_screen() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(956, 440)]:
		var session := _session()
		for i in 4:
			session.set_away("p%d" % i, true)
		var view := await _view(session, size)
		var points: Dictionary[String, PackedVector3Array] = {}
		for id: String in view.cars:
			var unique: Dictionary[Vector3, bool] = {}
			for p in _vertices(_driver(view, id).mesh):
				unique[p] = true
			points[id] = PackedVector3Array(unique.keys())
		var screen := Rect2(Vector2.ZERO, Vector2(size))
		var beyond := 0
		var outside := 0
		var seen := 0
		for step in MINUTE_STEPS:
			session.run_for(STEP_S)
			view.update(STEP_S)
			for id: String in view.cars:
				var body := view.cars[id]
				var whole := body.transform * _driver(view, id).transform
				var reach := view._reach[id].x + 0.001
				for p: Vector3 in whole * points[id]:
					seen += 1
					if p.distance_to(body.position) > reach:
						beyond += 1
					if not screen.has_point(view.camera.unproject_position(p)):
						outside += 1
		check(seen > MINUTE_STEPS * 4 * 100, "only %d points looked at" % seen)
		eq(beyond, 0, "%s: head or hat points past the car's reach" % size)
		eq(outside, 0, "%s: head or hat points off the screen" % size)
		unmount()


# The ranking's flat face: from above the eyes (top at 68 of 128) up by 12, only bare skin may show across them.
func test_the_flat_cap_leaves_the_forehead_bare_above_the_eyes() -> void:
	var looks := View.looks_of(_session())
	var picture := Face.paint(TEAL, looks[CAP_SEAT].hat).get_image()
	var skin := TEAL.lightened(0.45)
	var covered := 0
	for y in range(56, 68):
		for x in range(44, 85):
			var c := picture.get_pixel(x, y)
			if absf(c.r - skin.r) + absf(c.g - skin.g) + absf(c.b - skin.b) > 0.05:
				covered += 1
	eq(covered, 0, "pixels other than skin in the band over the eyes")


func test_the_worn_cap_stays_above_and_behind_the_eyes() -> void:
	# The same driver with and without the cap: the ears are of the cap's color too.
	var drivers := DriverMesh.new(Kit.new(), [] as Array[CarLook])
	var bare := {}
	for p: Vector3 in drivers.mesh_in(CarLook.new("a", CAP_SEAT, "none"), 0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		bare[p] = true
	var arrays := drivers.mesh_in(CarLook.new("a", CAP_SEAT, "cap_side"), 0).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var cap := TEAL.darkened(0.2)
	var lowest := INF
	var front := -INF
	for i in points.size():
		var c := colors[i]
		if not bare.has(points[i]) and absf(c.r - cap.r) + absf(c.g - cap.g) + absf(c.b - cap.b) < 0.02:
			var at := points[i] - HEAD_MIDDLE
			lowest = minf(lowest, at.y)
			front = maxf(front, at.z)
	check(lowest < INF, "no cap in the cap's color")
	check(lowest >= CAP_LOWEST, "the cap comes down to %.2f, want %.2f or higher" % [lowest, CAP_LOWEST])
	check(front <= CAP_FRONT, "the cap reaches forward to %.2f, want %.2f at most" % [front, CAP_FRONT])
