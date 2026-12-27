## The animal toys from every side: round ears and spikes, a mane that covers the back of the head, spikes in a row
## down the dino's back, wings behind the mane, ink lines from the side too, a larger tongue and neat hats. Sizes are
## in units of a head of radius 1, the face toward +Z.
extends "res://tests/case.gd"

const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Part := preload("res://scripts/toys/head_part.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const AnimalToy := preload("res://scripts/toys/animal_toy.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Alone := preload("res://tests/toy_alone.gd")

const PINK := Color("#f28b8b")
const LARGER_TONGUED: Array[String] = ["cat", "bunny", "dog", "lion", "dino"]


static func _points(mesh: ArrayMesh) -> PackedVector3Array:
	if mesh.get_surface_count() == 0:
		return PackedVector3Array()
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


static func _painted(mesh: ArrayMesh, color: Color) -> PackedVector3Array:
	var out := PackedVector3Array()
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var points := _points(mesh)
	for i in colors.size():
		if absf(colors[i].r - color.r) + absf(colors[i].g - color.g) + absf(colors[i].b - color.b) < 0.02:
			out.append(points[i])
	return out


static func _deep(animal: String) -> PackedVector3Array:
	return _painted(Alone.parts(Heads.of(animal), Color.RED), HeadMesh.color_of(Part.Paint.DEEP, Color.RED))


static func _skull_z(at: Vector2) -> float:
	return 0.95 * sqrt(maxf(0.0, 1.0 - at.x * at.x - pow(at.y / 0.95, 2.0)))


## How many different depths the points have, a hundredth apart or more.
static func _depths(points: PackedVector3Array) -> int:
	var seen: Dictionary[int, bool] = {}
	for p in points:
		seen[roundi(p.z * 100.0)] = true
	return seen.size()


## The depth from the frontmost to the hindmost of the points between two heights and two places across.
static func _thick(points: PackedVector3Array, area: Rect2) -> float:
	var low := INF
	var high := -INF
	for p in points:
		if area.has_point(Vector2(p.x, p.y)):
			low = minf(low, p.z)
			high = maxf(high, p.z)
	return high - low


## The hindmost depth of the triangles over a place seen from behind; INF with none there.
static func _hindmost(points: PackedVector3Array, at: Vector2) -> float:
	var out := INF
	for first in range(0, points.size(), 3):
		var a := points[first]
		var b := points[first + 1]
		var c := points[first + 2]
		if Geometry2D.point_is_inside_triangle(at, Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y)):
			out = minf(out, minf(a.z, minf(b.z, c.z)))
	return out


## A board is 0.32 deep and has its two faces only. A cone as thick as half its width at the foot (0.5) is 0.35 or
## more, and has many depths.
func test_the_cats_ears_are_round_cones() -> void:
	var ears := _deep("cat")
	var foot := _thick(ears, Rect2(0.3, 0.4, 0.7, 0.45))
	var tip := _thick(ears, Rect2(0.6, 1.2, 0.4, 0.3))
	check(foot >= 0.35, "ear %.2f deep at the foot" % foot)
	check(tip <= foot * 0.6, "the tip %.2f against %.2f: it narrows" % [tip, foot])
	check(_depths(ears) >= 6, "%d depths" % _depths(ears))


## The dino's middle spike is 19 * 1.25 points wide where it leaves the head, 0.5: round, it is 0.35 deep or more.
func test_the_dinos_spikes_are_round_cones() -> void:
	var spikes := _deep("dino")
	var foot := _thick(spikes, Rect2(-0.36, 1.0, 0.72, 0.15))
	check(foot >= 0.35, "middle spike %.2f deep" % foot)
	check(_depths(spikes) >= 8, "%d depths" % _depths(spikes))


## Down the back of the head, three spikes, each further down: they stand off the skull behind it.
func test_the_dinos_spikes_go_on_down_its_back() -> void:
	eq(Heads.of("dino").parts.size(), 8, "five in front and three behind")
	var spikes := _deep("dino")
	# Heights: the upper back, the middle and the lower, as parts of a circle of radius 1.
	for high: float in [0.75, 0.25, -0.35]:
		var out := 0.0
		for p in spikes:
			if absf(p.x) < 0.2 and absf(p.y - high) < 0.25 and p.z < 0.0:
				out = maxf(out, Vector2(p.y / 0.95, p.z / 0.95).length())
		check(out >= 1.15, "at %.2f a spike reaches %.2f" % [high, out])


## The mane is behind the whole back of the head, and reaches further back than forward of its own middle.
func test_the_back_of_the_lions_head_is_mane() -> void:
	var mane := _deep("lion")
	var bare := 0
	for at: Vector2 in [Vector2.ZERO, Vector2(0.4, 0.3), Vector2(-0.4, 0.3), Vector2(0, 0.6), Vector2(0, -0.5),
			Vector2(0.7, 0), Vector2(-0.7, 0), Vector2(0.5, -0.5), Vector2(-0.5, -0.5)]:
		# A little aside, so that no place falls exactly on a corner.
		var beside := at + Vector2(0.013, 0.007)
		bare += 1 if _hindmost(mane, beside) > -_skull_z(beside) - 0.05 else 0
	eq(bare, 0, "places of the skull seen from behind")
	var back := INF
	var front := -INF
	for p in mane:
		back = minf(back, p.z)
		front = maxf(front, p.z)
	check(back <= -1.1 and front >= -0.3 and front <= -0.1, "from %.2f to %.2f" % [back, front])


## Seen from behind, no corner of a wing lies deeper in the mane than its hindmost skin.
func test_the_wings_do_not_cut_through_the_lions_mane() -> void:
	var mane := _deep("lion")
	var body := ToyMeshes.body(PlayerLook.new(1, ""), "lion", "angel", false)
	var into_head := Meshes.head_place().affine_inverse()
	var wing := 0
	var cut := 0
	for p in _painted(body, Color.WHITE):
		var at := into_head * p
		if p.y > 6.0 or p.z > 0.0:
			continue
		wing += 1
		var skin := _hindmost(mane, Vector2(at.x, at.y))
		cut += 1 if skin < INF and at.z > skin else 0
	check(wing > 100, "wing corners: %d" % wing)
	eq(cut, 0, "corners in the mane")


## The dog's ears lie on the skull: their outline as seen from the front is over the skin, where the ink shows.
func test_the_dogs_ears_lie_on_the_head_so_that_the_ink_shows() -> void:
	var ears := _deep("dog")
	for side: float in [-1.0, 1.0]:
		var flat := PackedVector2Array()
		for p in ears:
			if p.x * side > 0.0:
				flat.append(Vector2(p.x, p.y))
		var hull := Geometry2D.convex_hull(flat)
		var sunk := 0
		var rim := 0
		for p in ears:
			if p.x * side <= 0.0:
				continue
			for corner in hull:
				if corner.distance_to(Vector2(p.x, p.y)) < 0.0005:
					rim += 1
					sunk += 1 if p.z < _skull_z(corner) + 0.02 else 0
					break
		check(rim > 8, "side %d: %d corners on the outline" % [int(side), rim])
		eq(sunk, 0, "side %d: corners of the outline under the skin" % int(side))


## Seen from the side, the trunk's line runs before its front: ink further forward than the trunk's skin at each of
## its thick rings.
func test_the_trunk_has_an_ink_line_from_the_side() -> void:
	var head := Heads.of("elephant")
	var mesh := Alone.parts(head, Color.RED)
	var ink := _painted(mesh, Inked.EDGE_INK)
	var skin := _painted(mesh, Color.RED.lightened(HeadMesh.TRUNK_PALER))
	for i: int in [1, 2, 3]:
		var ring := head.trunk[i]
		# The frontmost of each near the ring's height.
		var front := -INF
		var line := -INF
		for p in skin:
			front = maxf(front, p.z) if absf(p.y - ring.y) < 0.15 else front
		for p in ink:
			line = maxf(line, p.z) if absf(p.y - ring.y) < 0.15 and absf(p.x - ring.x) < ring.w else line
		check(line >= front + 0.03, "ring %d: ink to %.2f, the trunk to %.2f" % [i, line, front])


## The tongue's width and height as it is seen, without the cheeks.
static func _tongue(animal: String) -> Vector2:
	var low := Vector2.INF
	var high := -Vector2.INF
	for p in _painted(Faces.mesh(animal, "tongue"), PINK):
		if absf(p.x) < 0.3 and p.y < -0.4:
			low = low.min(Vector2(p.x, p.y))
			high = high.max(Vector2(p.x, p.y))
	return high - low


## About half as large again as the bear's, which has the same mouth: a quarter or more wider and higher, and not
## twice the size.
func test_five_animals_tongues_are_half_as_large_again() -> void:
	var bear := _tongue("bear")
	for animal in LARGER_TONGUED:
		var tongue := _tongue(animal)
		var larger := tongue.x * tongue.y / (bear.x * bear.y)
		check(larger >= 1.45 and larger <= 2.0, "%s: %.2f times the bear's" % [animal, larger])


func test_a_toy_of_every_animal_is_4_draws() -> void:
	for animal in Heads.NAMES:
		var toy := AnimalToy.new()
		toy.animal = animal
		toy.face_name = "angel"
		tree.root.add_child(toy)
		toy.configure(PlayerLook.new(1, "party"))
		var draws := 0
		for node in toy.find_children("*", "GeometryInstance3D", true, false):
			if node is MeshInstance3D:
				var shown := (node as MeshInstance3D).mesh
				draws += shown.get_surface_count() if shown != null else 0
			elif node is MultiMeshInstance3D:
				draws += (node as MultiMeshInstance3D).multimesh.mesh.get_surface_count()
		eq(draws, 4, animal)
		toy.free()


static func _hat(hat: String) -> ArrayMesh:
	var m := Inked.new()
	SpeedCars.add_hat(m, Color.RED, CarParts.worn(hat))
	return m.mesh(Meshes.material())


## The ink line is a second skin pushed out along the normals: where one place has normals that point far apart, the
## line breaks or is ragged.
func test_cap_bow_and_tuft_are_soft_so_that_their_ink_is_even() -> void:
	for hat: String in ["cap", "bow", "tuft"]:
		var arrays := _hat(hat).surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var first: Dictionary[Vector3i, Vector3] = {}
		var sharp := 0
		for i in points.size():
			var key := Vector3i((points[i] * 1000.0).round())
			if not first.has(key):
				first[key] = normals[i]
			sharp += 1 if first[key].dot(normals[i]) < cos(deg_to_rad(40.0)) else 0
		check(points.size() > 0 and sharp == 0, "%s: %d sharp corners" % [hat, sharp])


## The dome reaches 1.03 out; the peak goes well past it forward and to one side, and is round at its end.
func test_the_caps_peak_points_forward_and_to_one_side() -> void:
	var peak := PackedVector3Array()
	for p in _points(_hat("cap")):
		if Vector2(p.x / 1.03, p.z / 0.98).length() > 1.1:
			peak.append(p - SpeedCars.HEAD_AT)
	var middle := Vector3.ZERO
	for p in peak:
		middle += p / peak.size()
	check(middle.z > 0.6 and middle.x > 0.3 and middle.x < middle.z * 1.2, "peak round %s" % str(middle))
	var ways: Dictionary[int, bool] = {}
	for p in peak:
		ways[roundi(rad_to_deg(atan2(p.x, p.z)) / 4.0)] = true
	check(ways.size() >= 10, "%d ways out to its end" % ways.size())
