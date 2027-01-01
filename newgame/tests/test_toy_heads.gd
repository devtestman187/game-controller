## The animal heads: the elephant and the frog with their parts and places, every hat clear of their eyes, ears and
## trunk and resting on them, few triangles, quick to build. Sizes are in units of a head of radius 1.
extends "res://tests/case.gd"

const Heads := preload("res://scripts/toys/heads.gd")
const Head := preload("res://scripts/toys/head.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Alone := preload("res://tests/toy_alone.gd")

const BUILT: Array[String] = ["bear", "elephant", "frog"]
const HATS: Array[String] = ["antenna", "bow", "cap", "tuft", "party"]
## The brief's limits.
const HEAD_TRIANGLES := 900
## Half the width of the widest eye of any face (13 of the picture's 46 points of head radius).
const EYE_REACH := 0.26


static func _points(mesh: ArrayMesh) -> PackedVector3Array:
	if mesh.get_surface_count() == 0:
		return PackedVector3Array()
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


## Points all over every triangle, not its corners alone: a flat peak can cut an ear between its corners.
static func _spread(mesh: ArrayMesh) -> PackedVector3Array:
	var corners := _points(mesh)
	var out := PackedVector3Array()
	for at in range(0, corners.size(), 3):
		for i in 7:
			for j in 7 - i:
				out.append(corners[at] + (corners[at + 1] - corners[at]) * (i / 6.0)
					+ (corners[at + 2] - corners[at]) * (j / 6.0))
	return out


static func _most(points: PackedVector3Array, axis: int) -> float:
	var out := -INF
	for p in points:
		out = maxf(out, p[axis])
	return out


## Whether a point is inside an ear, a bump or the trunk (a little under the skin does not count). The frog's hats sit
## behind its bumps and may meet their backs, which the bumps hide.
static func _inside(head: Head, point: Vector3) -> bool:
	for part in head.parts:
		if part.reach(point) < 0.96 and (head.animal != "frog" or point.z > part.center.z):
			return true
	for ring in head.trunk:
		if point.distance_to(Vector3(ring.x, ring.y, ring.z)) < ring.w:
			return true
	return false


func test_an_unknown_animal_is_the_bear() -> void:
	eq(Heads.of("giraffe").animal, "bear", "giraffe")
	eq(Heads.of("").animal, "bear", "no name")
	for animal: String in ["bear", "elephant", "frog"]:
		eq(Heads.of(animal).animal, animal, animal)


# Everything a head or one of its parts holds, as plain values.
static func _told(thing: Variant) -> Variant:
	if thing is Array:
		var list: Array = thing
		return list.map(_told)
	if not thing is RefCounted:
		return thing
	var held: RefCounted = thing
	var out := {}
	for property: Dictionary in held.get_property_list():
		var usage: int = property.usage
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out[property.name] = _told(held.get(str(property.name)))
	return out


func test_a_head_is_made_once_and_its_lists_are_read_only() -> void:
	for animal: String in PlayerLook.ANIMALS:
		var head := Heads.of(animal)
		check(Heads.of(animal) == head, animal + " is made once")
		for list: Array in [head.parts, head.details, head.trunk]:
			check(list.is_read_only(), animal + ": a list of it cannot be changed")
		check(head.hat_moves.is_read_only(), animal + ": its hats' places cannot be changed")
	check(Heads.of("giraffe") == Heads.of("bear"), "a name that is not known shares the bear's")


func test_building_toys_changes_no_head() -> void:
	for animal: String in PlayerLook.ANIMALS:
		for hat in HATS:
			ToyMeshes.body(PlayerLook.new(1, hat), animal, "angel", false)
		for step in Faces.steps(animal, "star"):
			step.run.call()
		# Made anew, which the game never does twice.
		var want: Dictionary = _told(Heads._made(animal))
		check(want.size() > 10, "%s: what it holds is looked at" % animal)
		eq(_told(Heads.of(animal)), want, animal)


func test_the_elephant_has_wide_ears_and_a_trunk_in_the_middle() -> void:
	var points := _points(Alone.parts(Heads.of("elephant"), Color.RED))
	# The picture's ears reach 73 of 46 points; at least 1.3 head radii.
	check(_most(points, 0) > 1.3, "ears reach %.2f" % _most(points, 0))
	check(_most(points, 2) > 1.1, "the trunk stands out: %.2f" % _most(points, 2))
	var sum := 0.0
	var count := 0
	var lowest := INF
	for p in points:
		# Above the bend: the round tip turns to one side.
		if p.z > 1.05 and p.y > -0.2:
			sum += p.x
			count += 1
		if p.z > 1.05:
			lowest = minf(lowest, p.y)
	check(count > 0 and absf(sum / maxi(1, count)) < 0.04, "the trunk's x: %.3f of %d" % [sum / maxi(1, count), count])
	# Short: it ends above the mouth's middle.
	var head := Heads.of("elephant")
	check(lowest > head.mouth_high + 0.1, "trunk down to %.2f, mouth at %.2f" % [lowest, head.mouth_high])


func test_the_frogs_eyes_sit_in_bumps_on_top() -> void:
	var head := Heads.of("frog")
	check(head.eye.y > 0.7, "eyes high: %.2f" % head.eye.y)
	var points := _points(Alone.parts(head, Color.RED))
	check(_most(points, 1) > 1.05, "bumps over the skull: %.2f" % _most(points, 1))
	var held := 0
	for part in head.parts:
		if part.reach(Vector3(head.eye.x, head.eye.y, part.center.z)) < 0.2:
			held += 1
	eq(held, 1, "a bump round the eye")


func test_every_hat_is_clear_of_eyes_ears_and_trunk() -> void:
	for animal in BUILT:
		var head := Heads.of(animal)
		for hat in HATS:
			var points := _spread(Alone.hat(head, Color.RED, hat))
			check(points.size() > 0, "%s %s is drawn" % [animal, hat])
			var through := 0
			var over_eye := 0
			for p in points:
				if _inside(head, p):
					through += 1
				if p.z > 0.4 and Vector2(absf(p.x), p.y).distance_to(head.eye) < EYE_REACH:
					over_eye += 1
			eq(through, 0, "%s %s: points inside ears or trunk" % [animal, hat])
			eq(over_eye, 0, "%s %s: points over an eye" % [animal, hat])
		eq(_points(Alone.hat(head, Color.RED, "")).size(), 0, animal + " no hat")


func test_every_hat_rests_on_its_head() -> void:
	for animal in BUILT:
		var head := Heads.of(animal)
		for hat in HATS:
			var nearest := INF
			for p in _points(Alone.hat(head, Color.RED, hat)):
				nearest = minf(nearest, (p / Vector3(1.0, 0.95, 0.95)).length())
				for part in head.parts:
					nearest = minf(nearest, part.reach(p))
			check(nearest <= 1.04, "%s %s floats: %.2f" % [animal, hat, nearest])


func test_a_heads_parts_add_at_most_900_triangles() -> void:
	for animal in BUILT:
		var count := _points(Alone.parts(Heads.of(animal), Color.RED)).size() / 3
		check(count > 100 and count <= HEAD_TRIANGLES, "%s: %d triangles" % [animal, count])


## How long its steps take is measured in test_toy_animals.
func test_a_toy_body_is_kept() -> void:
	for animal in BUILT:
		var look := PlayerLook.new(1, "party")
		var mesh := ToyMeshes.body(look, animal, "smile", false)
		check(_points(mesh).size() > 0 and ToyMeshes.body(look, animal, "smile", false) == mesh, animal + " built once")
