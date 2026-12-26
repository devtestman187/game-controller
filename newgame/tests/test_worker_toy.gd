## The toy as the game calls it: configure, pose every picture, cheer and clap. What it shows for the weight of its
## piece and for what happens, and that a picture builds nothing.
extends "res://tests/case.gd"

const Toy := preload("res://scripts/shape/worker_toy.gd")
const Moments := preload("res://scripts/shape/worker_moments.gd")
const Faces := preload("res://scripts/shape/worker_faces.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const AnimalFaces := preload("res://scripts/toys/faces.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const ROOM := Rect2(16, 13, 140, 72)
const FRAME_S := 0.05
const Face := Faces.Face


class Run:
	var toy: Toy
	var hand := Hand.new()
	var held := PackedVector2Array()
	# Right of the room's middle 86, so that the toy takes the right side.
	var at := Vector2(90, 50)

	## Poses for this long, the hand moving at `speed` to the right.
	func go(seconds: float, speed := 0.0) -> void:
		for i in roundi(seconds / FRAME_S):
			at.x += speed * FRAME_S
			hand.pointer = at
			if not held.is_empty():
				held = Transform2D(0, Vector2(speed * FRAME_S, 0)) * held
			toy.pose(hand, held, FRAME_S)

	func take(weight: Hand.Weight) -> void:
		hand.held = 0
		hand.weight = weight
		held = PackedVector2Array([at + Vector2(-5, -5), at + Vector2(5, -5), at + Vector2(5, 5), at + Vector2(-5, 5)])

	func drop(happening: Hand.Happening) -> void:
		hand.held = -1
		held = PackedVector2Array()
		hand.note(happening)


func _run(seat := 1) -> Run:
	var out := Run.new()
	out.toy = Toy.new()
	out.toy.room = ROOM
	out.toy.configure(PlayerLook.of_seat(seat))
	tree.root.add_child(out.toy)
	out.go(0.1)
	return out


func _done(run: Run) -> void:
	run.toy.free()


func test_a_toy_is_few_draws_with_no_second_pass() -> void:
	var run := _run()
	var draws := run.toy.find_children("*", "GeometryInstance3D", true, false)
	check(draws.size() >= 3 and draws.size() <= 6, "draws: %d" % draws.size())
	for node: GeometryInstance3D in draws:
		check(node.material_overlay == null and node.material_override == null, "no outline pass on " + node.name)
		eq(node.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow pass of " + node.name)
	_done(run)


func test_60_pictures_of_four_moving_toys_build_nothing() -> void:
	var runs: Array[Run] = []
	for seat in range(1, 5):
		runs.append(_run(seat))
		runs[-1].take(Hand.Weight.HEAVY)
		runs[-1].go(0.5, 10.0)
		runs[-1].drop(Hand.Happening.PLACED)
		runs[-1].go(0.7)
		runs[-1].take(Hand.Weight.LIGHT)
	var before := _counts()
	for picture in 60:
		for run in runs:
			if picture == 20:
				run.drop(Hand.Happening.WRONG)
			elif picture == 35:
				run.take(Hand.Weight.HEAVY)
			run.hand.turning = picture > 50
			run.go(FRAME_S, 12.0)
	eq(_counts(), before, "objects, resources, nodes")
	for run in runs:
		_done(run)


static func _counts() -> Array[float]:
	return [Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]


func test_the_gloves_are_on_the_held_piece() -> void:
	var run := _run()
	run.take(Hand.Weight.LIGHT)
	run.go(0.2, 10.0)
	# The piece's side toward the toy: 5 right of its middle (the toy is right of a piece at x 72).
	for glove: int in [2, 3]:
		var at := run.toy.bits.places[glove].origin
		check(absf(at.x - (run.at.x + 5.0)) < 0.05 and absf(at.z - run.at.y) < 5.1, "glove %d at %s" % [glove, at])
	check(run.toy.spot().x > run.at.x + 9.0, "the toy stands beyond: %s" % run.toy.spot())
	_done(run)


func test_a_light_piece_is_carried_with_a_smile() -> void:
	var run := _run()
	run.take(Hand.Weight.LIGHT)
	run.go(0.6, 10.0)
	eq(run.toy.moments.face, Face.CALM, "smiles")
	eq(run.toy.moments.squash, Vector2.ONE, "stands straight")
	eq(run.toy.moments.sweat, false, "no sweat")
	_done(run)


func test_a_middle_piece_is_leaned_into() -> void:
	var run := _run()
	run.take(Hand.Weight.MIDDLE)
	run.go(0.6, 10.0)
	eq(run.toy.moments.face, Face.FOCUSED, "focused")
	check(absf(run.toy.moments.lean) > 0.05, "leans: %f" % run.toy.moments.lean)
	check(run.toy.moments.squash.x > 1.03, "a little squash")
	eq(run.toy.moments.sweat, false, "no sweat yet")
	_done(run)


func test_a_heavy_piece_is_tugged_and_then_strained_at() -> void:
	var run := _run()
	run.take(Hand.Weight.HEAVY)
	run.go(0.1)
	# The tug that fails: stretched up, and the piece does not rise.
	check(run.toy.moments.squash.y > 1.02, "stretched: %s" % run.toy.moments.squash)
	eq(run.toy.piece_scale, 1.0, "the piece is still down")
	eq(run.toy.shadow_offset, Vector2.ZERO, "no shadow yet")
	run.go(0.5, 10.0)
	eq(run.toy.moments.face, Face.STRAINING, "gritted teeth")
	eq(run.toy.moments.squash, Vector2(1.13, 0.87), "squashed")
	eq(run.toy.moments.sweat, true, "sweat")
	check(run.toy.piece_scale > 1.05, "the piece is up: %f" % run.toy.piece_scale)
	_done(run)


func test_a_heavy_piece_means_shorter_steps() -> void:
	var phases: Array[float] = []
	for weight: Hand.Weight in [Hand.Weight.LIGHT, Hand.Weight.HEAVY]:
		var run := _run()
		run.take(weight)
		run.go(0.6, 10.0)
		var from := run.toy.moments.stride
		run.go(1.0, 10.0)
		phases.append(run.toy.moments.stride - from)
		_done(run)
	# The same way in 2.6 units a step when light and in 1.6 when heavy.
	check(phases[1] > phases[0] * 1.4, "more steps for the same way: %s" % str(phases))


func test_a_lifted_piece_grows_and_casts_its_shadow_aside() -> void:
	var run := _run()
	eq(run.toy.piece_scale, 1.0, "nothing held")
	run.take(Hand.Weight.LIGHT)
	run.go(0.3)
	check(run.toy.piece_scale > 1.05 and run.toy.piece_scale < 1.12, "larger: %f" % run.toy.piece_scale)
	check(run.toy.shadow_offset.x > 1.0 and run.toy.shadow_offset.y > 1.0, "aside: %s" % run.toy.shadow_offset)
	run.drop(Hand.Happening.DROPPED)
	run.go(0.05)
	eq(run.toy.piece_scale, 1.0, "down again")
	eq(run.toy.shadow_offset, Vector2.ZERO, "and its shadow")
	_done(run)


func test_turning_puts_the_tongue_out() -> void:
	var run := _run()
	run.take(Hand.Weight.MIDDLE)
	run.go(0.3)
	run.hand.turning = true
	run.go(0.1)
	eq(run.toy.moments.face, Face.TURNING, "tongue")
	_done(run)


func test_a_right_place_is_half_a_second_of_joy_every_time() -> void:
	var run := _run()
	for time in 2:
		run.take(Hand.Weight.LIGHT)
		run.go(0.3)
		run.drop(Hand.Happening.PLACED)
		run.go(0.25)
		eq(run.toy.moments.face, Face.DELIGHTED, "grins, time %d" % time)
		check(run.toy.moments.hop > 1.0, "hops: %f" % run.toy.moments.hop)
		run.go(0.35)
		check(run.toy.moments.face != Face.DELIGHTED, "over after 0.5 s")
		eq(run.toy.moments.hop, 0.0, "stands again")
	_done(run)


func test_a_wrong_place_is_a_surprised_o() -> void:
	var run := _run()
	run.take(Hand.Weight.LIGHT)
	run.go(0.3)
	run.drop(Hand.Happening.WRONG)
	run.go(0.5)
	eq(run.toy.moments.face, Face.OOPS, "o")
	run.go(0.2)
	check(run.toy.moments.face != Face.OOPS, "over after 0.6 s")
	_done(run)


func test_a_heavy_piece_set_down_makes_a_puff() -> void:
	for weight: Hand.Weight in [Hand.Weight.LIGHT, Hand.Weight.HEAVY]:
		var run := _run()
		run.take(weight)
		run.go(0.6)
		run.drop(Hand.Happening.DROPPED)
		run.go(0.2)
		eq(run.toy.moments.puff < 1.0, weight == Hand.Weight.HEAVY, "puff for weight %d" % weight)
		run.go(0.5)
		check(run.toy.moments.puff >= 1.0, "gone")
		_done(run)


func test_winners_cheer_and_the_others_clap() -> void:
	var run := _run()
	run.toy.cheer()
	run.go(0.3)
	eq(run.toy.moments.face, Face.CHEERING, "cheers")
	for glove: int in [2, 3]:
		check(run.toy.bits.places[glove].origin.z < run.toy.spot().y - 6.0, "arms up")
	var other := _run(2)
	other.toy.clap()
	var gaps: Array[float] = []
	for i in 10:
		other.go(FRAME_S)
		gaps.append(other.toy.bits.places[2].origin.distance_to(other.toy.bits.places[3].origin))
	eq(other.toy.moments.face, Face.CALM, "a friendly smile")
	check(gaps.max() - gaps.min() > 1.0, "the gloves meet and part: %s" % str(gaps))
	_done(run)
	_done(other)


func test_away_it_is_gray_and_still() -> void:
	var run := _run()
	run.hand.away = true
	run.go(0.1)
	var look := PlayerLook.of_seat(1)
	eq(run.toy.body.mesh, ToyMeshes.body(look, look.animal, look.face, true), "gray body")
	eq(run.toy.face.mesh, AnimalFaces.away(look.animal), "gray face")
	var body := run.toy.body.transform
	var places := run.toy.bits.places.duplicate()
	run.go(1.3, 10.0)
	eq(run.toy.body.transform, body, "does not move")
	eq(run.toy.bits.places, places, "nor do its hands")
	run.hand.away = false
	run.go(0.1)
	eq(run.toy.body.mesh, ToyMeshes.body(look, look.animal, look.face, false), "in color again")
	_done(run)


func test_it_breathes_and_blinks_when_idle() -> void:
	var run := _run()
	var faces: Dictionary[int, bool] = {}
	var highs: Array[float] = []
	for i in 60:
		run.go(FRAME_S)
		faces[run.toy.moments.face] = true
		highs.append(run.toy.moments.squash.y)
	check(faces.has(Face.BLINK) and faces.has(Face.CALM), "blinks: %s" % str(faces.keys()))
	check(highs.max() - highs.min() > 0.02, "breathes")
	_done(run)
