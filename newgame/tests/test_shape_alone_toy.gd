## The lone player's toy: at time up it claps on the board, in the ending it is gone, and it covers the stick and the
## buttons no more than the head in its ring did.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Moments := preload("res://scripts/shape/worker_moments.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The head's ring of before reached this far round the pointer, in field units.
const HEAD_REACH := 4.9


func _scene(size := Vector2i(956, 440)) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = true
	scene.tv = false
	await mount(scene, size)
	scene.set_process(false)
	scene.start(Loader.new().load_puzzle("windmill"))
	return scene


static func _run(scene: Scene, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		scene._process(0.05)


func test_at_time_up_the_toy_claps_beside_the_card() -> void:
	var scene: Scene = await _scene()
	scene.game.time_left_s = 0.01
	_run(scene, 0.5)
	eq(scene.flow.screen, Flow.Screen.END, "on the card")
	check(scene.marks.toy.is_visible_in_tree(), "the toy is there")
	eq(scene.marks.toy.moments.arms, Moments.Arms.CLAP, "claps")
	check(not scene.marks.dot.is_visible_in_tree(), "no dot")
	check(not scene.marks.signs.is_visible_in_tree() and not scene.marks.hint.is_visible_in_tree(), "no signs")
	var gaps: Array[float] = []
	for i in 10:
		_run(scene, 0.05)
		gaps.append(scene.marks.toy.bits.places[2].origin.distance_to(scene.marks.toy.bits.places[3].origin))
	# The gloves meet and part.
	check(gaps.max() - gaps.min() > 1.0, "and keeps clapping: %s" % str(gaps))


func test_a_finished_picture_has_no_toy_in_front_of_the_model() -> void:
	var scene: Scene = await _scene()
	var board := scene.game.board
	for i in board.lies.size():
		board.lies[i].state = Lie.State.LOCKED
	_run(scene, 0.1)
	eq(scene.flow.screen, Flow.Screen.ENDING, "the ending")
	check(not scene.marks.toy.is_visible_in_tree(), "gone")
	scene.finale.over.emit()
	eq(scene.flow.screen, Flow.Screen.END, "the card")
	check(not scene.marks.toy.is_visible_in_tree(), "still gone")


func test_a_new_round_starts_the_toy_anew() -> void:
	var scene: Scene = await _scene()
	scene.game.time_left_s = 0.01
	_run(scene, 0.2)
	scene.start(Loader.new().load_puzzle("house"))
	_run(scene, 0.2)
	check(scene.marks.toy.is_visible_in_tree(), "shown")
	eq(scene.marks.toy.moments.arms, Moments.Arms.HOLD, "not clapping")


func test_the_toy_wears_the_lone_players_color_in_every_color_set() -> void:
	for set_number in 3:
		PlayerColors.use(set_number)
		var scene: Scene = await _scene()
		var colors: PackedColorArray = scene.marks.toy.body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var want := PlayerColors.of(0)
		var found := false
		for got in colors:
			found = found or (absf(got.r - want.r) < 0.01 and absf(got.g - want.g) < 0.01 and absf(got.b - want.b) < 0.01)
		check(found, "set %d" % set_number)
		unmount()


func _overlap(box: Rect2, parts: Array[Rect2]) -> float:
	var sum := 0.0
	for part in parts:
		sum += box.intersection(part).get_area()
	return sum


## The clock, Back, Grab, both Turns and the stick at rest, with the pointer all over the field.
func test_the_toy_covers_the_controls_no_more_than_the_head_did() -> void:
	for size: Vector2i in [Vector2i(956, 440), Vector2i(1280, 800)]:
		var scene: Scene = await _scene(size)
		var layout := scene.fit.layout
		var ring := Rect2(layout.stick_rest, Vector2.ZERO).grow(layout.stick_radius())
		var parts: Array[Rect2] = [layout.clock, layout.back, layout.grab, layout.turn_ccw, layout.turn_cw, ring]
		var field := scene.game.board.frames.field
		var toy_sum := 0.0
		var head_sum := 0.0
		for row in 7:
			for column in 9:
				var at := field.position + field.size * Vector2(column / 8.0, row / 6.0)
				scene.game.board.hands[0].pointer = at
				_run(scene, 0.6)
				var box := scene.marks.toy.covers()[0]
				toy_sum += _overlap(Rect2(layout.at_field(box.position), box.size * layout.px_per_unit), parts)
				var head := Rect2(at, Vector2.ZERO).grow(HEAD_REACH)
				head_sum += _overlap(Rect2(layout.at_field(head.position), head.size * layout.px_per_unit), parts)
		check(toy_sum <= head_sum, "%s: toy %d px2, head %d px2" % [size, toy_sum, head_sum])
		unmount()
