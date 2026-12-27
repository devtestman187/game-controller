## The animal toys as the approved drawing has them: a wide rounded trunk from between the eyes, hats on the frog as
## large as on the bear, round outlines, the frog's bumps in the head's color, the bear's snout, and one whole toy
## within its triangles. Sizes are in units of a head of radius 1, which is 2 wide.
extends "res://tests/case.gd"

const Heads := preload("res://scripts/toys/heads.gd")
const Head := preload("res://scripts/toys/head.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Angel := preload("res://scripts/toys/angel.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Alone := preload("res://tests/toy_alone.gd")

const ANIMALS: Array[String] = ["bear", "elephant", "frog"]
const EIGHT: Array[String] = ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"]
## The brief: one whole toy with everything on; arms, gloves, feet and five drops or stars are its balls.
const TOY_TRIANGLES := 4500
const BALLS := 11


static func _points(mesh: ArrayMesh) -> PackedVector3Array:
	if mesh.get_surface_count() == 0:
		return PackedVector3Array()
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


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


static func _area(mesh: ArrayMesh) -> float:
	var points := _points(mesh)
	var out := 0.0
	for at in range(0, points.size(), 3):
		out += (points[at + 1] - points[at]).cross(points[at + 2] - points[at]).length() * 0.5
	return out


## The different places seen from the front among the points at this depth.
static func _rim(points: PackedVector3Array, depth: float) -> int:
	var seen: Dictionary[Vector2i, bool] = {}
	for p in points:
		if absf(p.z - depth) < 0.005:
			seen[Vector2i((Vector2(p.x, p.y) * 200.0).round())] = true
	return seen.size()


func test_the_trunk_is_a_quarter_of_the_head_wide_and_long() -> void:
	var head := Heads.of("elephant")
	var points := _painted(Alone.parts(head, Color.RED), Color.RED.lightened(HeadMesh.TRUNK_PALER))
	var left := INF
	var right := -INF
	var top := -INF
	var bottom := INF
	for p in points:
		top = maxf(top, p.y)
		bottom = minf(bottom, p.y)
		# Above the bend.
		if p.y > -0.1 and p.y < 0.05:
			left = minf(left, p.x)
			right = maxf(right, p.x)
	# A quarter of 2 is 0.5, the ink round it not counted.
	check(right - left >= 0.45 and right - left <= 0.56, "trunk %.2f wide" % (right - left))
	check(top >= 0.3 and top < head.eye.y, "from between the eyes: top %.2f, eyes %.2f" % [top, head.eye.y])
	check(bottom <= -0.5, "down to %.2f" % bottom)
	var tip := head.trunk[-1]
	check(tip.x >= 0.08 and tip.x <= 0.3, "the tip bends to one side: %.2f" % tip.x)


## A thick trunk whose middle is under the skin meets it at a slant, and its ink there is a thick V. Only its thin
## root may dive into the face.
func test_the_trunks_middle_never_goes_under_the_skin() -> void:
	var trunk := Heads.of("elephant").trunk
	for i in trunk.size():
		var ring := trunk[i]
		if ring.w < 0.15:
			continue
		var skin := 0.95 * sqrt(maxf(0.0, 1.0 - ring.x * ring.x - pow(ring.y / 0.95, 2.0)))
		check(ring.z >= skin, "ring %d: %.2f, skin %.2f" % [i, ring.z, skin])


## Seen from the front, at most a tenth of a mouth is behind the trunk.
func test_every_mouth_can_be_read_beside_the_trunk() -> void:
	var trunk := Heads.of("elephant").trunk
	for face in EIGHT:
		var points := _points(Alone.mouth("elephant", face))
		var hidden := 0
		for p in points:
			for i in trunk.size() - 1:
				var from := Vector2(trunk[i].x, trunk[i].y)
				var to := Vector2(trunk[i + 1].x, trunk[i + 1].y)
				var at := Vector2(p.x, p.y)
				var near := Geometry2D.get_closest_point_to_segment(at, from, to)
				var along := from.distance_to(near) / from.distance_to(to)
				if at.distance_to(near) < lerpf(trunk[i].w, trunk[i + 1].w, along):
					hidden += 1
					break
		check(points.size() > 0 and hidden * 10 <= points.size(), "%s: %d of %d hidden" % [face, hidden, points.size()])


## Against the hats as speed_cars makes them for today's bear head, at their own size.
func test_the_frogs_hats_are_as_large_as_todays() -> void:
	for hat: String in ["cap", "bow", "party"]:
		var plain := Inked.new()
		SpeedCars.add_hat(plain, Color.RED, CarParts.worn(hat))
		var today := _area(plain.mesh(Meshes.material()))
		var frog := _area(Alone.hat(Heads.of("frog"), Color.RED, hat))
		check(today > 1.0 and frog >= today * 0.95 and frog <= today * 1.05, "%s: %.2f, today %.2f" % [hat, frog, today])


func test_the_frogs_bumps_are_the_heads_color() -> void:
	var head := Heads.of("frog")
	var mesh := Alone.parts(head, Color.RED)
	var skin := _painted(mesh, Color.RED.lightened(HeadMesh.PALER))
	check(skin.size() > 0, "bumps in the head's color: %d" % skin.size())
	eq(_painted(mesh, Color.RED).size(), 0, "none in the full color")
	eq(_painted(mesh, Color.RED.darkened(HeadMesh.DEEPER)).size(), 0, "none darker")


func test_ears_and_bumps_are_round_from_the_front() -> void:
	for animal in ANIMALS:
		var head := Heads.of(animal)
		var mesh := Alone.parts(head, Color.RED)
		for part in head.parts:
			var paint := HeadMesh.color_of(part.paint, Color.RED)
			var own := PackedVector3Array()
			for p in _painted(mesh, paint):
				if part.reach(p) < 1.01:
					own.append(p)
			check(_rim(own, part.center.z) >= 16, "%s: %d corners round" % [animal, _rim(own, part.center.z)])


func test_the_halo_and_the_wings_are_round() -> void:
	var ring := Inked.new()
	Angel.halo(ring, 1.5, 0.0)
	var flat := Basis(Vector3.RIGHT, deg_to_rad(-Angel.HALO_TIP_DEG))
	var turns: Dictionary[int, bool] = {}
	for p in _points(ring.mesh(Meshes.material())):
		var level := flat * (p - Vector3(0, 1.5, 0))
		# A little on, so that no corner falls between two whole degrees.
		turns[posmod(roundi(rad_to_deg(atan2(level.z, level.x)) + 0.2), 360)] = true
	var body := ToyMeshes.body(PlayerLook.new(1, ""), "bear", "angel", false)
	check(turns.size() >= 20, "halo: %d corners round" % turns.size())
	# The largest egg of the right wing is 2.9 out, 3.9 up and 1 back, 1.15 by 0.9.
	var rim := PackedVector3Array()
	for p in _painted(body, Color.WHITE):
		if absf(Vector2((p.x - 2.9) / 1.15, (p.y - 3.9) / 0.9).length() - 1.0) < 0.01:
			rim.append(p)
	check(_rim(rim, -1.0) >= 14, "wing: %d corners round" % _rim(rim, -1.0))


func test_the_bear_has_inner_ears_a_pale_snout_and_an_ink_nose() -> void:
	var mesh := Alone.parts(Heads.of("bear"), Color.RED)
	var inner := 0
	for p in _painted(mesh, Color.RED.lightened(HeadMesh.PALER)):
		inner += 1 if p.y > 0.4 and absf(p.x) > 0.5 else 0
	check(inner > 20, "inner ears: %d" % inner)
	var snout := _painted(mesh, Color.RED.lightened(HeadMesh.PALEST))
	check(snout.size() > 20, "snout: %d" % snout.size())
	var nose := 0
	for p in _painted(mesh, Kit.INK):
		nose += 1 if absf(p.x) < 0.2 and p.y < 0.0 and p.z > 0.9 else 0
	check(nose > 10, "nose: %d" % nose)
	# The mouth lies on the snout, not under it.
	var buried := 0
	for face in EIGHT:
		for p in _points(Alone.mouth("bear", face)):
			buried += 1 if ((p - Vector3(0, -0.37, 0.8)) / Vector3(0.44, 0.33, 0.19)).length() < 1.0 else 0
	eq(buried, 0, "mouth corners inside the snout")


func test_a_whole_toy_with_everything_on_is_at_most_4500_triangles() -> void:
	for animal in Heads.NAMES:
		var worst := 0
		for face in EIGHT:
			worst = maxi(worst, _points(Faces.mesh(animal, face)).size() / 3)
		var look := PlayerLook.new(1, "party")
		var all := _points(ToyMeshes.body(look, animal, "angel", false)).size() / 3 + worst \
			+ _points(Meshes.ground(look, false)).size() / 3 + BALLS * _points(Meshes.ball()).size() / 3
		check(all <= TOY_TRIANGLES and all > 2000, "%s: %d triangles" % [animal, all])
