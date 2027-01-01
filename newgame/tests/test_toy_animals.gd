## All eight animals of the approved drawing: the five new heads' parts, mouths that can be read, eyes free of hats and
## ears, few triangles, built in small steps, and unknown names. Sizes are in units of a head of radius 1; the
## drawing's head has a radius of 46 points round (64, 76).
extends "res://tests/case.gd"

const Heads := preload("res://scripts/toys/heads.gd")
const Head := preload("res://scripts/toys/head.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Part := preload("res://scripts/toys/head_part.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Alone := preload("res://tests/toy_alone.gd")

const ALL: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]
const EIGHT: Array[String] = ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"]
const HATS: Array[String] = ["antenna", "bow", "cap", "tuft", "party"]
const PINK := Color("#f28b8b")
## Half the width of the widest eye of any face.
const EYE_REACH := 0.26
const HEAD_TRIANGLES := 900
const STEP_MS := 8.0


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


static func _in_paint(animal: String, paint: Part.Paint) -> PackedVector3Array:
	return _painted(Alone.parts(Heads.of(animal), Color.RED), HeadMesh.color_of(paint, Color.RED))


## The largest |x|, the largest y and the smallest y.
static func _span(points: PackedVector3Array) -> Vector3:
	var out := Vector3(0, -INF, INF)
	for p in points:
		out = Vector3(maxf(out.x, absf(p.x)), maxf(out.y, p.y), minf(out.z, p.y))
	return out


func test_there_are_eight_animals_and_an_unknown_name_is_the_bear() -> void:
	eq(Heads.NAMES, ALL, "the animals")
	for animal in ALL:
		eq(Heads.of(animal).animal, animal, animal)
	eq(Heads.of("giraffe").animal, "bear", "giraffe")
	for animal in ALL:
		var smile := Faces.mesh(animal, "smile")
		check(_points(smile).size() > 0 and Faces.mesh(animal, "grumpy") == smile, animal + " grumpy is the smile")


func test_the_cat_has_pointed_pink_ears_a_pink_nose_and_two_whiskers_a_side() -> void:
	# The drawing's ear tip is at (26, 14): 0.83 out, 1.35 up.
	var ears := _span(_in_paint("cat", Part.Paint.DEEP))
	check(ears.y > 1.25 and ears.y < 1.45, "ear tips %.2f" % ears.y)
	var inner := 0
	var nose := 0
	for p in _in_paint("cat", Part.Paint.PINK):
		inner += 1 if p.y > 0.4 else 0
		nose += 1 if p.y < 0.0 and absf(p.x) < 0.2 else 0
	check(inner > 10 and nose > 3, "pink: %d in the ears, %d the nose" % [inner, nose])
	# Whiskers at 90 and 95 points down: two heights on each side, out to 0.9.
	for side: float in [-1.0, 1.0]:
		var high := 0
		var low := 0
		for p in _in_paint("cat", Part.Paint.INK):
			if p.x * side > 0.7:
				high += 1 if p.y > -0.33 and p.y < -0.18 else 0
				low += 1 if p.y > -0.52 and p.y < -0.36 else 0
		check(high > 0 and low > 0, "side %d: whiskers %d and %d" % [int(side), high, low])


func test_the_bunny_has_two_long_upright_ears_pink_inside_and_a_pink_nose() -> void:
	# The drawing's ears reach 16 - 30 points: 1.96 up.
	var ears := _span(_in_paint("bunny", Part.Paint.DEEP))
	check(ears.y > 1.85 and ears.y < 2.05 and ears.x < 0.8, "ears up to %.2f, out %.2f" % [ears.y, ears.x])
	var inner := 0
	var nose := 0
	for p in _in_paint("bunny", Part.Paint.PINK):
		inner += 1 if p.y > 1.2 else 0
		nose += 1 if p.y < 0.0 and absf(p.x) < 0.2 else 0
	check(inner > 10 and nose > 3, "pink: %d in the ears, %d the nose" % [inner, nose])


func test_the_dogs_ears_hang_at_the_sides_with_a_pale_snout_and_an_ink_nose() -> void:
	# The drawing's ears run from 38 down to 102 points and out to 8: 1.22 out, 0.83 to -0.57.
	var ears := _span(_in_paint("dog", Part.Paint.DEEP))
	check(ears.x > 1.15 and ears.y < 1.0 and ears.z < -0.45, "out %.2f, from %.2f to %.2f" % [ears.x, ears.y, ears.z])
	check(_in_paint("dog", Part.Paint.PALE).size() > 20, "snout")
	check(_in_paint("dog", Part.Paint.INK).size() > 10, "nose")


func test_the_lions_mane_goes_all_round_in_the_darker_color() -> void:
	var reach: Dictionary[int, float] = {}
	for p in _in_paint("lion", Part.Paint.DEEP):
		var sector := posmod(floori(atan2(p.y, p.x) / TAU * 14.0), 14)
		reach[sector] = maxf(reach.get(sector, 0.0), Vector2(p.x, p.y).length())
	eq(reach.size(), 14, "all round")
	for sector in reach:
		check(reach[sector] > 1.2 and reach[sector] < 1.42, "tuft %d reaches %.2f" % [sector, reach[sector]])
	check(_in_paint("lion", Part.Paint.PALE).size() > 20 and _in_paint("lion", Part.Paint.INK).size() > 10, "snout")


## Five in the crest and, by the owner's wish for a row down its back, three behind.
func test_the_dino_has_eight_spikes_a_pale_snout_and_two_nostrils() -> void:
	eq(Heads.of("dino").parts.size(), 8, "spikes")
	# The middle spike: 17 * 1.25 points over 30, which is 1.46 up.
	var crest := _span(_in_paint("dino", Part.Paint.DEEP))
	check(crest.y > 1.35 and crest.y < 1.55, "crest to %.2f" % crest.y)
	check(_in_paint("dino", Part.Paint.PALE).size() > 20, "snout")
	for side: float in [-1.0, 1.0]:
		var hole := 0
		for p in _in_paint("dino", Part.Paint.INK):
			hole += 1 if absf(p.x - side * 0.2) < 0.08 and absf(p.y + 0.22) < 0.1 else 0
		check(hole > 3, "nostril %d: %d" % [int(side), hole])


func test_every_mouth_is_in_the_middle_and_on_top_of_the_snout() -> void:
	for animal in ALL:
		var head := Heads.of(animal)
		for face in EIGHT:
			var points := _points(Alone.mouth(animal, face))
			var left := INF
			var right := -INF
			var buried := 0
			for p in points:
				left = minf(left, p.x)
				right = maxf(right, p.x)
				buried += 1 if head.muzzle != null and head.muzzle.reach(p) < 0.97 else 0
			check(points.size() > 0 and absf(left + right) <= 0.08 and right - left > 0.2,
				"%s %s: middle %.3f, wide %.2f" % [animal, face, (left + right) / 2.0, right - left])
			eq(buried, 0, "%s %s inside the snout" % [animal, face])


func test_no_ear_mane_or_spike_covers_an_eye() -> void:
	for animal in ALL:
		if animal == "frog":
			continue  # Its eyes sit on its bumps.
		var head := Heads.of(animal)
		var covered := 0
		for part in head.parts:
			if part.center.z + part.radii.z < 0.0:
				continue  # Behind the skull's middle: the skull hides it from the eye.
			for i in 9:
				var around := Vector2.from_angle(TAU * i / 8.0) * (0.0 if i == 8 else EYE_REACH)
				covered += 1 if part.covers(head.eye + around) else 0
		eq(covered, 0, animal + ": eye points covered")


func test_every_hat_is_clear_of_eyes_and_head_parts_and_rests_on_them() -> void:
	for animal in ALL:
		var head := Heads.of(animal)
		for hat in HATS:
			var points := _points(Alone.hat(head, Color.RED, hat))
			var through := 0
			var over_eye := 0
			var nearest := INF
			for p in points:
				nearest = minf(nearest, (p / Vector3(1.0, 0.95, 0.95)).length())
				for part in head.parts:
					nearest = minf(nearest, part.reach(p))
					if animal != "frog" and part.reach(p) < 0.96:
						through += 1
				if p.z > 0.4 and Vector2(absf(p.x), p.y).distance_to(head.eye) < EYE_REACH:
					over_eye += 1
			eq(through, 0, "%s %s: corners inside a part" % [animal, hat])
			eq(over_eye, 0, "%s %s: corners over an eye" % [animal, hat])
			check(points.size() > 0 and nearest <= 1.04, "%s %s floats: %.2f" % [animal, hat, nearest])


## The bumps' tops are at 1.14; the eyes' middles at 0.8. The bow is as wide as today's: 1.2.
func test_the_frogs_bow_is_on_top_of_the_head_and_leaves_the_face_free() -> void:
	var span := _span(_points(Alone.hat(Heads.of("frog"), Color.RED, "bow")))
	check(span.z >= 0.8, "lowest corner %.2f, the eyes are at 0.8" % span.z)
	check(span.y >= 1.35, "top %.2f, over the bumps" % span.y)
	check(span.x >= 0.55, "half width %.2f" % span.x)


func test_the_elephants_tongue_shows() -> void:
	var low := INF
	var high := -INF
	for p in _painted(Faces.mesh("elephant", "tongue"), PINK):
		# The middle only: the cheeks are pink too.
		if absf(p.x) < 0.3 and p.y < -0.4:
			low = minf(low, p.y)
			high = maxf(high, p.y)
	# Before: 0.12 high as it lies on the chin. A little more is at least 0.17.
	check(high - low >= 0.17, "tongue %.2f high" % (high - low))
	check(low > -0.93, "on the chin: down to %.2f" % low)


func test_every_heads_parts_add_at_most_900_triangles() -> void:
	for animal in ALL:
		var count := _points(Alone.parts(Heads.of(animal), Color.RED)).size() / 3
		check(count > 100 and count <= HEAD_TRIANGLES, "%s: %d triangles" % [animal, count])


func test_a_toy_body_is_built_in_small_steps_each_within_8_ms() -> void:
	var look := PlayerLook.new(1, "party")
	for animal in ALL:
		var shares: Array[int] = []
		var best := await smallest(_body_ms.bind(look, animal, shares), STEP_MS)
		var body := ToyMeshes.body(look, animal, "angel", false)
		var corners := _points(body).size()
		check(best.size() >= 4, "%s: %d steps" % [animal, best.size()])
		for i in best.size():
			check(best[i] <= STEP_MS, "%s step %d took %.1f ms" % [animal, i, best[i]])
			check(shares[i] * 2 <= corners, "%s step %d: %d of %d corners" % [animal, i, shares[i], corners])
		check(corners > 0 and ToyMeshes.body(look, animal, "angel", false) == body, animal + " built once")


# One go: each step's time in ms of a body built from nothing, and in `shares` the corners each step made.
func _body_ms(look: PlayerLook, animal: String, shares: Array[int]) -> Array[float]:
	ToyMeshes.forget()
	shares.clear()
	var took: Array[float] = []
	for step in ToyMeshes.steps(look, animal, "angel", false):
		var before := ToyMeshes.corners_built()
		var started := Time.get_ticks_usec()
		step.run.call()
		took.append((Time.get_ticks_usec() - started) / 1000.0)
		shares.append(ToyMeshes.corners_built() - before)
	return took
