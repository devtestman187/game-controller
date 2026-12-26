## The picked animal, face and hat in Shape Race's working toy and Rally's driver: the face rests as picked and takes
## a moment's face for effort and cheering, what is worn stays on through it, and there is room for it.
extends "res://tests/case.gd"

const Toy := preload("res://scripts/shape/worker_toy.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Moment := preload("res://scripts/shape/worker_faces.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Angel := preload("res://scripts/toys/angel.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Cars := preload("res://scripts/race/race_cars.gd")

const GOLD := Color("#ffd34d")
const LENS := Color("#2f2a4d")
## The driver's head: its middle over the neck, radius 1.
const NECK_TO_HEAD := Vector3(0, 1.25, 0)
## The top of the car's cabin is 1.35 over its foot; the driver's neck is at 1.05 and the driver is 0.95 large, and a
## winner dips 0.15. So from (1.35 + 0.15 - 1.05) / 0.95 = 0.47 over the neck nothing behind touches the car.
const CLEAR_OF_CAR := 0.47


static func _points(mesh: ArrayMesh) -> PackedVector3Array:
	if mesh == null or mesh.get_surface_count() == 0:
		return PackedVector3Array()
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


static func _painted(mesh: ArrayMesh, color: Color) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mesh == null or mesh.get_surface_count() == 0:
		return out
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var points := _points(mesh)
	for i in colors.size():
		if absf(colors[i].r - color.r) + absf(colors[i].g - color.g) + absf(colors[i].b - color.b) < 0.02:
			out.append(points[i])
	return out


static func _top(points: PackedVector3Array) -> float:
	var out := -INF
	for p in points:
		out = maxf(out, p.y)
	return out


func _driver(animal: String, face: String, hat: String, slot: int, color := 0) -> ArrayMesh:
	var look := CarLook.of("a", PlayerLook.new(color, hat, animal, face))
	return DriverMesh.new(Kit.new(), [] as Array[CarLook]).mesh_in(look, slot)


func _posed_toy(look: PlayerLook) -> Toy:
	var toy := Toy.new()
	toy.room = Rect2(0, 0, 160, 90)
	toy.configure(look)
	var hand := Hand.new()
	hand.pointer = Vector2(80, 50)
	toy.pose(hand, PackedVector2Array(), 0.0)
	return toy


func test_shape_races_toy_is_the_picked_animal_with_the_picked_face() -> void:
	var look := PlayerLook.new(2, "party", "frog", "star")
	var toy := _posed_toy(look)
	check(toy.body.mesh == ToyMeshes.body(look, "frog", "star", false), "the frog's body with the party hat")
	# The first picture blinks or rests: with a face that is not the smile, both are the picked one.
	check(toy.face.mesh == Faces.mesh("frog", "star"), "the star face at rest")
	toy.cheer()
	toy.pose(Hand.new(), PackedVector2Array(), 0.1)
	check(toy.face.mesh == Faces.moment("frog", "star", Moment.Face.CHEERING), "cheering")
	check(toy.face.mesh != Faces.mesh("frog", "star"), "another face while cheering")
	check(_painted(toy.face.mesh, GOLD).size() > 0, "the star eyes stay on")
	toy.free()


func test_a_walking_toy_keeps_its_picked_face_and_effort_takes_it_over() -> void:
	var rest := Faces.mesh("cat", "wink")
	check(Faces.moment("cat", "wink", Moment.Face.CURIOUS) == rest, "walking is neither effort nor cheering")
	for face: int in [Moment.Face.FOCUSED, Moment.Face.STRAINING, Moment.Face.TURNING, Moment.Face.OOPS,
			Moment.Face.DELIGHTED, Moment.Face.CHEERING]:
		check(Faces.moment("cat", "wink", face) != rest, "moment %d is its own" % face)
		check(_painted(Faces.moment("cat", "cool", face), LENS).size() > 0, "glasses on through %d" % face)
		check(_painted(Faces.moment("cat", "star", face), GOLD).size() > 0, "star eyes on through %d" % face)


func test_rallys_driver_is_the_picked_animal_with_the_picked_face() -> void:
	# The bunny's ears reach 1.3 + 0.65 = 1.95 head radii over the head's middle; no hat with them.
	var bunny := _driver("bunny", "cool", "none", DriverState.Kind.PLAIN)
	var top := _top(_points(bunny))
	check(top > NECK_TO_HEAD.y + 1.9 and top < NECK_TO_HEAD.y + 2.1, "the bunny's ears reach %.2f" % top)
	check(_painted(bunny, LENS).size() > 0, "sunglasses")
	for kind: DriverState.Kind in [DriverState.Kind.GAIN, DriverState.Kind.BUMP, DriverState.Kind.BUMPED,
			DriverState.Kind.WIN]:
		check(_painted(_driver("bunny", "cool", "none", kind), LENS).size() > 0, "glasses on in pose %d" % kind)
	var angel := _driver("bear", "angel", "none", DriverState.Kind.PLAIN)
	check(_painted(angel, GOLD).size() > 0, "the halo")
	check(_painted(_driver("bear", "smile", "none", DriverState.Kind.PLAIN), GOLD).is_empty(), "no halo else")


func test_a_driver_with_no_hat_wears_none() -> void:
	# The cat's ears stop under 1.4 radii over the head; the antenna that stood in for its hat reached 1.85.
	var top := _top(_points(_driver("cat", "smile", "none", DriverState.Kind.PLAIN, 1)))
	check(top < NECK_TO_HEAD.y + 1.5, "the cat reaches %.2f" % top)


func test_the_drivers_cap_is_worn() -> void:
	var bare := _points(_driver("bear", "smile", "none", DriverState.Kind.PLAIN)).size()
	for hat: String in ["cap", "cap_side"]:
		check(_points(_driver("bear", "smile", hat, DriverState.Kind.PLAIN)).size() > bare, hat + " is on")


func test_computer_cars_get_their_colors_animal() -> void:
	var ids: Array[String] = ["a", "b", "c", "d", "e"]
	var looks := Cars.looks_for(ids, [])
	# The players take no color, so the five computer cars get the first five, in order.
	var drivers := DriverMesh.new(Kit.new(), looks)
	# Color 4 is the frog: its eyes are white lenses in bumps over the head; the bear (color 0) has nothing white there.
	var white_high := func(id: String) -> int:
		var found := 0
		for p in _painted(drivers.mesh_of(id, DriverState.Kind.PLAIN, 0), Kit.WHITE):
			found += 1 if p.y > NECK_TO_HEAD.y + 0.6 else 0
		return found
	check(white_high.call("e") > 0, "car five is a frog")
	eq(white_high.call("a"), 0, "car one is not")


func test_the_drivers_wings_are_clear_of_the_car() -> void:
	for animal: String in Heads.NAMES:
		var wings := PackedVector3Array()
		for p in _painted(_driver(animal, "angel", "none", DriverState.Kind.PLAIN), Kit.WHITE):
			if p.z < -0.1 and absf(p.x) > 0.3 and p.y < NECK_TO_HEAD.y:
				wings.append(p)
		check(wings.size() > 0, animal + " has wings")
		var low := INF
		for p in wings:
			low = minf(low, p.y)
		check(low >= CLEAR_OF_CAR, "%s wings come down to %.2f" % [animal, low])


func test_the_pointer_over_a_car_stands_over_its_ears() -> void:
	for animal: String in ["bear", "bunny"]:
		var parent := Node3D.new()
		var looks: Array[CarLook] = [CarLook.of("a", PlayerLook.new(0, "party", animal, "angel"), true)]
		var cars := Cars.new(Kit.new(), 1.0, parent, looks)
		var car: Node3D = cars.bodies["a"]
		var driver := car.get_node("Driver") as MeshInstance3D
		var marker := car.get_node("Marker") as MeshInstance3D
		# What is under the pointer, within half a car unit of its middle; an ink line may touch its point.
		var head := 0.0
		for p in _points(driver.mesh):
			var at := driver.transform * p
			if Vector2(at.x, at.z - marker.position.z).length() < 0.45:
				head = maxf(head, at.y)
		var point := (marker.transform * marker.mesh.get_aabb()).position.y
		check(point >= head - 0.1,"%s: the pointer's point %.2f under the head's top %.2f" % [animal, point, head])
		parent.free()


func test_a_driver_has_at_most_4500_triangles() -> void:
	for animal: String in Heads.NAMES:
		var count := _points(_driver(animal, "angel", "party", DriverState.Kind.WIN)).size() / 3
		check(count > 800 and count <= 4500, "%s: %d triangles" % [animal, count])


# Where a ray along z through (x, y) meets these triangles: the lowest and the highest z, or INF and -INF.
static func _through(points: PackedVector3Array, x: float, y: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for first in range(0, points.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, y, -100), Vector3.BACK, points[first],
			points[first + 1], points[first + 2])
		if hit != null:
			var at: Vector3 = hit
			out = Vector2(minf(out.x, at.z), maxf(out.y, at.z))
	return out


# The least room between the mane's back and the wings' front, seen along the body; under 0 they cut.
static func _room(mane: PackedVector3Array, wings: PackedVector3Array, step: float) -> float:
	var box := AABB(wings[0], Vector3.ZERO)
	for p in wings:
		box = box.expand(p)
	var out := INF
	var x := box.position.x + step / 2.0
	while x < box.end.x:
		var y := box.position.y + step / 2.0
		while y < box.end.y:
			var wing := _through(wings, x, y)
			var hair := _through(mane, x, y)
			if wing.y > -INF and hair.x < INF:
				out = minf(out, hair.x - wing.y)
			y += step
		x += step
	return out


static func _lion(at: Transform3D) -> PackedVector3Array:
	var m := Inked.new()
	HeadMesh.add(m, Heads.of("lion"), Color.RED)
	HeadMesh.add_details(m, Heads.of("lion"), Color.RED)
	m.move(0, at)
	return _points(m.mesh(Meshes.material()))


## On the toy the wings come out under the mane, close to the torso (test_toy_round: no corner in the mane); on the
## driver, whose torso is small and under the head, they lie just behind the mane.
func test_the_lions_wings_are_close_behind_its_mane() -> void:
	var m := Inked.new()
	var head := Heads.of("lion")
	Angel.wings(m, head.wings_back, head.wings_drop)
	# 1 is on the torso's skin; the two ink lines, 0.22 each on a torso about 2 in radius, meet by about 1.35.
	var near := INF
	for p in _points(m.mesh(Meshes.material())):
		near = minf(near, ((p - Meshes.TORSO_AT) / Meshes.TORSO).length())
	check(near <= 1.35, "the toy's wings are %.2f torso radii off" % near)
	var room := 0.0
	var wings := PackedVector3Array()
	var all := _points(_driver("lion", "angel", "none", DriverState.Kind.PLAIN))
	var colors: PackedColorArray = _driver("lion", "angel", "none",
		DriverState.Kind.PLAIN).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for first in range(0, all.size(), 3):
		if colors[first].is_equal_approx(Kit.WHITE) and all[first].z < -0.3 and all[first].y < NECK_TO_HEAD.y:
			wings.append_array([all[first], all[first + 1], all[first + 2]])
	check(wings.size() > 0, "the driver's wings")
	if wings.is_empty():
		return
	room = _room(_lion(Transform3D(Basis.IDENTITY, NECK_TO_HEAD)), wings, 0.08)
	check(room >= 0.0 and room <= 0.2, "the driver's room behind the mane: %.2f" % room)


func test_shape_races_toy_covers_its_ears_and_halo() -> void:
	for row: Array in [["bunny", "angel", "party"], ["elephant", "smile", "none"], ["lion", "angel", "none"]]:
		var look := PlayerLook.new(1, row[2], row[0], row[1])
		var toy := _posed_toy(look)
		var box: Rect2 = toy.covers()[0].grow(0.05)
		var worst := Vector2.ZERO
		for p in _points(toy.body.mesh):
			var at := toy.body.transform * p
			var seen := Vector2(at.x, at.z)
			if not box.has_point(seen):
				worst = worst.max((seen - box.get_center()).abs() - box.size / 2.0)
		check(worst == Vector2.ZERO, "%s reaches %s past what it says it covers" % [row[0], worst])
		toy.free()


func test_all_a_toy_needs_is_built_ahead_in_steps() -> void:
	var look := PlayerLook.new(6, "party", "lion", "angel")
	ToyMeshes.forget()
	Faces.forget()
	for step in ToyMeshes.ready_steps(look):
		step.run.call()
	eq(ToyMeshes.ready_steps(look).size(), 0, "nothing left to build")
	var built := Faces.kept()
	for face in Moment.Face.size():
		Faces.moment("lion", "angel", face)
	Faces.away("lion")
	eq(Faces.kept(), built, "no face built in a picture")
