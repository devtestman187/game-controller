## Toys and pieces move as they did before their cost was cut (H16): 360 steps of random play on the castle, four
## players, one of them away for a while, the match ending at the end. Every picture's transforms are folded into one
## number a toy and a board and compared with the numbers recorded from e6f8a4f4c. This guards that one rework and
## goes with the next change that is meant to be seen.
extends "res://tests/shape_big_case.gd"

const Faces := preload("res://scripts/toys/faces.gd")

const RECORDING := "res://tests/shape_files/toy_motion.txt"
const STEPS := 360
const STEP_S := 1.0 / 60.0
## The same numbers on the same machine; this leaves room for the last bits only.
const SAME := 0.0001


func test_every_transform_is_the_one_recorded_before() -> void:
	var recorded := FileAccess.get_file_as_string(RECORDING).strip_edges().split("\n")
	var got := trace()
	eq(got.size(), recorded.size(), "pictures recorded")
	for step in mini(got.size(), recorded.size()):
		var want := recorded[step].strip_edges().split(" ")
		for part in got[step].size():
			if part >= want.size() or absf(got[step][part] - want[part].to_float()) > SAME:
				check(false, "step %d, part %d (toys 0-3, boards 4-5): got %.6f, recorded %s" % [step, part,
					got[step][part], want[part] if part < want.size() else "nothing"])
				return


## One row a picture: a number for each toy, then for each board. Also checks each toy wears the face of its moment.
func trace() -> Array[PackedFloat64Array]:
	var layout := layout_for(TV, 2, "castle")
	var game := new_match(layout, [0, 1, 0, 1], "castle")
	var view := view_of(game, layout)
	for side in 2:
		var board := game.boards[side]
		for n in 3:
			var lie := board.lies[board.frames.shelf.pieces[n + 4]]
			lie.state = Lie.State.WRONG
			lie.layer = [7, 2, 5][n]
			lie.pos = board.frames.board_frame.position + board.frames.board_frame.size * Vector2(0.25 * (n + 1), 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var controls: Array[Controls] = [Controls.new(), Controls.new(), Controls.new(), Controls.new()]
	var faces_off := 0
	var out: Array[PackedFloat64Array] = []
	for step in STEPS:
		_play(rng, controls)
		game.hand_of(3).away = step >= 90 and step < 160
		game.step(STEP_S, controls)
		if step == 300:
			view.end(0)
		view.show_match(game, STEP_S)
		var row := PackedFloat64Array()
		for player in 4:
			row.append(_toy(view, player))
			faces_off += int(not _wears_its_face(view, game, player))
		for side in 2:
			row.append(_board(view, side))
		out.append(row)
	eq(faces_off, 0, "pictures with a face that is not the moment's")
	return out


func _play(rng: RandomNumberGenerator, controls: Array[Controls]) -> void:
	for player in controls.size():
		var c := controls[player]
		if rng.randf() < 0.05:
			c.move = Vector2(rng.randi_range(-1, 1), rng.randf_range(-1, 1))
		c.grab = rng.randf() < 0.05 if not c.grab else rng.randf() >= 0.15
		if rng.randf() < 0.04:
			c.turn_buttons = rng.randi_range(-1, 1)


func _toy(view: BigView, player: int) -> float:
	var look := view.hands[player]
	var toy := look.toy
	var values := PackedFloat64Array([float(look.visible), float(toy.visible), float(toy.moments.face),
		float(toy.bits.multimesh.visible_instance_count), toy.ring.position.x, toy.ring.position.y,
		toy.ring.position.z])
	_add(values, toy.body.transform)
	for i in toy.bits.multimesh.visible_instance_count:
		_add(values, toy.bits.places[i])
	return _fold(values)


func _board(view: BigView, side: int) -> float:
	var node := view.boards[side]
	var values := PackedFloat64Array()
	for i in node.pieces.size():
		_add(values, node.pieces[i].transform)
		# Recorded before a piece long in a wrong place turned see-through, and so lost its shadow: counted as it was.
		var faded := node.pieces[i].material_override != null
		values.append(1.0 if faded else float(node.pieces[i].cast_shadow))
		values.append(float(node.shades[i].visible))
		if node.shades[i].visible:
			_add(values, node.shades[i].transform)
	return _fold(values)


func _wears_its_face(view: BigView, game: Match, player: int) -> bool:
	var toy := view.hands[player].toy
	if not toy.visible:
		return true
	var look := looks(4)[player]
	if game.hand_of(player).away:
		return toy.face.mesh == Faces.away(look.animal)
	return toy.face.mesh == Faces.moment(look.animal, look.face, toy.moments.face)


static func _add(values: PackedFloat64Array, at: Transform3D) -> void:
	for part: Vector3 in [at.basis.x, at.basis.y, at.basis.z, at.origin]:
		values.append_array([part.x, part.y, part.z])


## A weighted sum, with another weight for each place, so that values that change places are seen.
static func _fold(values: PackedFloat64Array) -> float:
	var sum := 0.0
	for i in values.size():
		sum += values[i] * (1.0 + fposmod(i * 0.6180339887, 1.0))
	return sum
