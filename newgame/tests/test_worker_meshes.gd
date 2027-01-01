## The meshes of the toy that carries the pieces in Shape Race: few triangles, faces that are swapped, an outline
## baked into the mesh, the player's color and hat, and building in small steps.
extends "res://tests/case.gd"

const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Moment := preload("res://scripts/shape/worker_faces.gd")
const ToyInk := preload("res://scripts/shape/worker_skin.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Step := preload("res://scripts/town/town_step.gd")

## The limits for one toy, and for one step of building it.
const TOY_TRIANGLES := 4500
const STEP_MS := 8.0
## Arms, gloves, feet, and at most five drops, puffs or stars.
const BALLS := 11


static func _arrays(mesh: ArrayMesh) -> Array:
	return mesh.surface_get_arrays(0) if mesh.get_surface_count() > 0 else []


static func _triangles(mesh: ArrayMesh) -> int:
	var arrays := _arrays(mesh)
	if arrays.is_empty():
		return 0
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	return points.size() / 3


static func _colors(mesh: ArrayMesh) -> PackedColorArray:
	var arrays := _arrays(mesh)
	return PackedColorArray() if arrays.is_empty() else arrays[Mesh.ARRAY_COLOR]


static func _has(mesh: ArrayMesh, color: Color) -> bool:
	for found in _colors(mesh):
		if absf(found.r - color.r) + absf(found.g - color.g) + absf(found.b - color.b) < 0.02:
			return true
	return false


static func _body(look: PlayerLook, away: bool) -> ArrayMesh:
	return ToyMeshes.body(look, look.animal, look.face, away)


func test_the_moments_faces_are_all_different() -> void:
	var seen: Array[PackedVector3Array] = []
	for face in Moment.Face.size():
		# Walking keeps the picked face.
		if face == Moment.Face.CURIOUS:
			continue
		var mesh := Faces.moment("bear", "smile", face)
		check(_triangles(mesh) > 20, "face %d is drawn: %d triangles" % [face, _triangles(mesh)])
		if _triangles(mesh) == 0:
			continue
		var points: PackedVector3Array = _arrays(mesh)[Mesh.ARRAY_VERTEX]
		check(not seen.has(points), "face %d is its own" % face)
		seen.append(points)
		check(Faces.moment("bear", "smile", face) == mesh, "face %d is kept" % face)


func test_one_toy_has_at_most_4500_triangles() -> void:
	for seat in range(1, 9):
		var look := PlayerLook.of_seat(seat)
		var worst_face := 0
		for face in Moment.Face.size():
			worst_face = maxi(worst_face, _triangles(Faces.moment(look.animal, look.face, face)))
		var all := _triangles(_body(look, false)) + _triangles(Meshes.ground(look, false)) + worst_face \
			+ BALLS * _triangles(Meshes.ball())
		check(all <= TOY_TRIANGLES and all > 800, "seat %d: %d triangles" % [seat, all])


func test_the_outline_is_part_of_the_body_and_of_the_balls() -> void:
	var look := PlayerLook.of_seat(1)
	check(_has(_body(look, false), ToyInk.EDGE_INK), "ink round the body")
	check(_has(Meshes.ball(), ToyInk.EDGE_INK), "ink round the gloves")


func test_body_and_ring_are_in_the_players_color_in_every_color_set() -> void:
	for set_number in 3:
		PlayerColors.use(set_number)
		for seat: int in [1, 2]:
			var look := PlayerLook.of_seat(seat)
			# The body is the color itself; the set in use decides which that is.
			check(_has(_body(look, false), PlayerColors.of(seat - 1)), "set %d body %d" % [set_number, seat])
			check(_has(Meshes.ground(look, false), PlayerColors.of(seat - 1)), "set %d ring %d" % [set_number, seat])
	PlayerColors.use(0)


func test_two_players_differ_in_hat() -> void:
	var one := _body(PlayerLook.new(0, "none"), false)
	var hat := _body(PlayerLook.new(0, "party"), false)
	check(_triangles(one) > 0 and _triangles(one) < _triangles(hat), "the hat is on the body")


func test_away_is_all_gray() -> void:
	var look := PlayerLook.of_seat(1)
	for mesh: ArrayMesh in [_body(look, true), Meshes.ground(look, true), Faces.away(look.animal)]:
		var colors := _colors(mesh)
		var colored := 0
		for color in colors:
			# The ink is a dark plum; everything bright must be gray.
			if color.s > 0.02 and color.v > 0.3:
				colored += 1
		check(colors.size() > 0 and colored == 0, "gray: %d of %d colored" % [colored, colors.size()])


func test_a_toy_is_built_in_steps_of_at_most_8_ms() -> void:
	# The lion with a party hat and the angel's face, the most to build.
	var look := PlayerLook.new(6, "party", "lion", "angel")
	var kinds: Array[String] = []
	var best := await smallest(_toy_ms.bind(look, kinds), STEP_MS)
	check(best.size() >= 20, "ball, rings, body pieces and the faces each a step: %d" % best.size())
	for i in best.size():
		check(best[i] <= STEP_MS, "step %d %s took %.1f ms" % [i, kinds[i], best[i]])
	check(ToyMeshes.ready_steps(look).is_empty(), "nothing left to build")


# One go: each step's time in ms of a toy built from nothing.
func _toy_ms(look: PlayerLook, kinds: Array[String]) -> Array[float]:
	Meshes.forget()
	ToyMeshes.forget()
	Faces.forget()
	kinds.clear()
	var took: Array[float] = []
	for step in ToyMeshes.ready_steps(look):
		var started := Time.get_ticks_usec()
		step.run.call()
		took.append((Time.get_ticks_usec() - started) / 1000.0)
		kinds.append(step.kind)
	return took
