## The faces on the animal heads: eight to pick, the mouth in the middle and under the elephant's trunk, the frog's
## eyes in its bumps, today's faces for a moment, the sunglasses and the angel's halo and wings through them. Sizes
## are in units of a head of radius 1, which is 2 wide.
extends "res://tests/case.gd"

const Faces := preload("res://scripts/toys/faces.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const AnimalToy := preload("res://scripts/toys/animal_toy.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const EIGHT: Array[String] = ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"]
const ANIMALS: Array[String] = ["elephant", "frog"]
const HATS: Array[String] = ["", "antenna", "bow", "cap", "tuft", "party"]
## The brief: the mouth's middle within 2% of the head, which is 2 wide.
const OFF := 0.04
## Today's faces of a moment: nine of them.
const MOMENTS := 9
const OOPS := 6
const CALM := 0
const GLASSES := Color("#2f2a4d")
const GOLD := Color("#ffd34d")
const STEP_MS := 8.0


static func _points(mesh: ArrayMesh) -> PackedVector3Array:
	if mesh.get_surface_count() == 0:
		return PackedVector3Array()
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


## The corners painted this color.
static func _painted(mesh: ArrayMesh, color: Color) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mesh.get_surface_count() == 0:
		return out
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var points := _points(mesh)
	for i in colors.size():
		if absf(colors[i].r - color.r) + absf(colors[i].g - color.g) + absf(colors[i].b - color.b) < 0.02:
			out.append(points[i])
	return out


static func _box(points: PackedVector3Array) -> AABB:
	if points.is_empty():
		return AABB()
	var out := AABB(points[0], Vector3.ZERO)
	for p in points:
		out = out.expand(p)
	return out


func test_eight_faces_all_different_and_kept() -> void:
	eq(Faces.NAMES, EIGHT, "the faces")
	for animal in ANIMALS:
		var seen: Array[PackedVector3Array] = []
		for face in EIGHT:
			var mesh := Faces.mesh(animal, face)
			var points := _points(mesh)
			check(points.size() > 60 and not seen.has(points), "%s %s is its own: %d" % [animal, face, points.size()])
			check(Faces.mesh(animal, face) == mesh, "%s %s is kept" % [animal, face])
			seen.append(points)


func test_an_unknown_face_is_the_smile_and_an_unknown_animal_the_bear() -> void:
	for animal in ANIMALS:
		var smile := Faces.mesh(animal, "smile")
		check(_points(smile).size() > 0 and Faces.mesh(animal, "grumpy") == smile, animal + " grumpy is the smile")
	var bear := Faces.mesh("bear", "teeth")
	check(_points(bear).size() > 0 and Faces.mesh("giraffe", "teeth") == bear, "giraffe is the bear")


func test_every_mouth_is_in_the_middle() -> void:
	for animal in ANIMALS:
		for face in EIGHT:
			var box := _box(_points(Faces.mouth(animal, face)))
			check(box.size.x > 0.2 and absf(box.get_center().x) <= OFF,
				"%s %s: middle %.3f, wide %.2f" % [animal, face, box.get_center().x, box.size.x])
		for moment in MOMENTS:
			var box := _box(_points(Faces.moment_mouth(animal, moment)))
			check(box.size.x > 0.15 and absf(box.get_center().x) <= OFF,
				"%s moment %d: middle %.3f" % [animal, moment, box.get_center().x])


func test_the_elephants_mouth_is_under_its_trunk() -> void:
	var tip := Heads.of("elephant").trunk[-1] if not Heads.of("elephant").trunk.is_empty() else Vector4.ZERO
	var under := tip.y - tip.w + 0.06
	for face in EIGHT:
		var box := _box(_points(Faces.mouth("elephant", face)))
		check(box.size.x > 0.0 and box.end.y <= under, "%s: top %.2f, trunk %.2f" % [face, box.end.y, under])


func test_no_face_is_buried_in_the_trunk() -> void:
	var trunk := Heads.of("elephant").trunk
	for face in EIGHT:
		var points := _points(Faces.mesh("elephant", face))
		var buried := 0
		for p in points:
			for ring in trunk:
				if p.distance_to(Vector3(ring.x, ring.y, ring.z)) < ring.w:
					buried += 1
					break
		check(points.size() > 0 and buried == 0, "%s: %d corners in the trunk" % [face, buried])


func test_the_frogs_eyes_are_drawn_on_its_bumps() -> void:
	# The bumps are 0.58 to each side and 0.8 up, their lenses reaching 0.64 forward.
	for face: String in ["smile", "teeth", "angel", "star"]:
		var on_bump := 0
		for p in _points(Faces.mesh("frog", face)):
			if Vector2(absf(p.x) - 0.58, p.y - 0.8).length() < 0.15 and p.z > 0.64:
				on_bump += 1
		check(on_bump > 10, "%s: %d corners on the bumps" % [face, on_bump])


func test_a_moment_takes_over_and_the_sunglasses_stay() -> void:
	for animal in ANIMALS:
		for face in EIGHT:
			var chosen := Faces.mesh(animal, face)
			check(_points(chosen).size() > 0 and Faces.moment(animal, face, CALM) == chosen,
				"%s %s at rest" % [animal, face])
			var oops := Faces.moment(animal, face, OOPS)
			check(_points(oops).size() > 0 and oops != chosen, "%s %s surprised" % [animal, face])
			eq(_painted(oops, GLASSES).size() > 0, face == "cool", "%s %s glasses in the surprise" % [animal, face])
		check(_painted(Faces.mesh(animal, "cool"), GLASSES).size() > 0, animal + " cool has glasses")


func test_the_angel_has_wings_and_a_halo_over_every_hat() -> void:
	for animal in ANIMALS:
		for hat in HATS:
			var look := PlayerLook.new(1, hat)
			var body := ToyMeshes.body(look, animal, "angel", false)
			var halo := _box(_painted(body, GOLD))
			check(halo.size.x > 2.0, "%s %s: a halo %.1f wide" % [animal, hat, halo.size.x])
			var hat_top := -INF
			for p in _points(HeadMesh.hat(Heads.of(animal), look.ink(), hat)):
				hat_top = maxf(hat_top, (Meshes.head_place() * p).y)
			check(halo.position.y > hat_top, "%s %s: halo %.1f over hat %.1f" % [animal, hat, halo.position.y, hat_top])
		var plain := ToyMeshes.body(PlayerLook.new(1, ""), animal, "smile", false)
		var angel := ToyMeshes.body(PlayerLook.new(1, ""), animal, "angel", false)
		eq(_painted(plain, GOLD).size(), 0, animal + " smile has no halo")
		# Wings: white behind the torso's middle, out past its 2.3 of half width.
		var white := 0
		for p in _painted(angel, Color.WHITE):
			if absf(p.x) > 2.6 and p.y < 5.5 and p.z < 0.0:
				white += 1
		check(white > 50, "%s: wings %d" % [animal, white])


func test_an_animal_toy_is_four_draws_and_keeps_its_faces_and_wings() -> void:
	var toy := AnimalToy.new()
	toy.animal = "frog"
	toy.face_name = "angel"
	await mount(toy, Vector2i(844, 390))
	var look := PlayerLook.new(1, "cap")
	toy.configure(look)
	var hand := Hand.new()
	toy.pose(hand, PackedVector2Array(), 0.016)
	var draws := toy.find_children("*", "GeometryInstance3D", true, false).size()
	eq(draws, 4, "draws")
	check(toy.body.mesh == ToyMeshes.body(look, "frog", "angel", false), "the frog angel's body")
	check(toy.face.mesh == Faces.mesh("frog", "angel"), "the angel's face")
	toy.moments.face = OOPS
	toy._draw()  # A moment set by hand: pose() would decide its own.
	check(toy.face.mesh == Faces.moment("frog", "angel", OOPS), "surprised")
	check(toy.body.mesh == ToyMeshes.body(look, "frog", "angel", false), "still with halo and wings")


func test_each_face_and_angel_body_is_built_in_at_most_8_ms() -> void:
	var worst := 0.0
	for animal in ANIMALS:
		for face in EIGHT:
			var best := INF
			for run in 3:
				Faces.forget()
				var started := Time.get_ticks_usec()
				Faces.mesh(animal, face)
				best = minf(best, (Time.get_ticks_usec() - started) / 1000.0)
			worst = maxf(worst, best)
			check(_points(Faces.mesh(animal, face)).size() > 0, "%s %s is built" % [animal, face])
		var body_best := INF
		for run in 3:
			ToyMeshes.forget()
			var started := Time.get_ticks_usec()
			ToyMeshes.body(PlayerLook.new(1, "party"), animal, "angel", false)
			body_best = minf(body_best, (Time.get_ticks_usec() - started) / 1000.0)
		worst = maxf(worst, body_best)
	check(worst <= STEP_MS, "worst step %.1f ms" % worst)
