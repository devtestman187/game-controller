## The rise at the end of a round, for a picture with no model of its own: the pieces pop in the order they were placed,
## grow thick on a stand that lifts them off the board, leans and turns a little, and stay standing; the fireworks open
## behind them. shape_reveal.gd adds the finished model on top of this.
##
## pose(t) works everything out from the elapsed time alone, so a skip and a stall show exactly that moment; only the
## nodes made in setup() and add_model() are kept. The stage is x right, y up the screen, z toward the camera, around
## the board's middle, in board units, laid flat on the board for the camera that looks straight down.
extends Node3D

const Done := preload("res://scripts/shape/shape_done.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const BurstPlaces := preload("res://scripts/shape/shape_burst_places.gd")
const Evening := preload("res://scripts/shape/shape_evening.gd")
const Closer := preload("res://scripts/shape/shape_closer.gd")
const Glow := preload("res://scripts/shape/shape_glow.gd")
const Riders := preload("res://scripts/shape/shape_riders.gd")

## The whole ending; the end state then holds.
const LENGTH_S := 6.0
## The pieces pop one after another; many pieces share this span so that the last is done as the rise begins.
const POP_AT_S := 0.28
const POP_STEP_S := 0.045
const POP_SPAN_S := 0.45
const POP_LONG_S := 0.28
const POP_GROWS := 0.17
## A wide piece grows by less, so that a pop at the picture's edge stays on a phone's screen.
const POP_MOST_UNITS := 1.2
const POP_DIPS := 0.035
const POP_HIGH := 5.0
## When the rise begins, how long the stand takes to come up and the pieces to get thick.
const CHANGE_AT_S := 0.95
const RISE_S := 0.7
const THICKEN_S := 0.5
## The board's target lines fade as the rise begins; gone at once they look like a blink.
const LINES_FADE_S := 0.3
## The stand turns one way as it comes up, then slowly past the front to show the other side.
const TURN_BACK_DEG := -27.0
const TURN_BACK_S := 0.6
const TURN_ON_DEG := 45.0
const TURN_ON_AFTER_S := 0.7
const TURN_ON_S := 3.6
const LEAN_DEG := 16.5
## How far the stand comes out from the board (the model's base clears the board as it bounces open), and the size of
## what stands there, which also keeps it in the picture.
const OUT := 32.0
const FULL := 0.9
## How thick a piece without a model gets; a later layer ends a little higher, as on the board.
const PLAIN_THICK := 6.0
## The pieces' shrinking and sinking as they hand over to a model's part.
const SINK_DEPTH := 6.0
const SINK_WIDTH := 0.62
## The fireworks' height over the board: over the board's surface and behind all that stands.
const FIREWORKS_HEIGHT := 3.0
## Around every ball and the ring at their widest, in the stage's x and y.
const FIREWORKS_BOX := Rect2(-40.5, -21.5, 76.0, 60.0)

var stage := Node3D.new()
var stand := Node3D.new()
## One node a piece, in the order the pieces were placed.
var pieces: Array[MeshInstance3D] = []
var fireworks := Fireworks.new()
## Where the stand holds the picture, on the stage.
var pivot := Vector3.ZERO
## The size of what stands there once it is up, and how far it then stands from the pivot, on the stage.
var size_up := FULL
var aside := Vector2.ZERO
var _puzzle_id: String
## The pieces' ids, in the order of pieces.
var _ids: Array[String] = []
## For each piece: where it lay (stage), its height there, its angle and the turn still to make (both clockwise).
var _from: PackedVector2Array
var _layer: PackedFloat32Array
var _angle_deg: PackedFloat32Array
var _turn_by_deg: PackedFloat32Array
## For each piece: where it goes on the stand, the height of its back there and how thick it gets.
var _to: PackedVector2Array
var _back: PackedFloat32Array
var _thick: PackedFloat32Array
## For each piece: how much bigger its pop makes it.
var _grows: PackedFloat32Array
## What lies on what, for the pops.
var _riders: Riders
## Each piece's own copy of the board's material, so that dusk can lift its paint and not the board's and let it
## shine; and the paint's color by day.
var _paints: Array[BaseMaterial3D] = []
var _paint_day: Color
## Each piece's own color, which its shine takes.
var _colors: PackedColorArray
## The board's picture, its evening and the closer camera, between take_over() and leave().
var _view: View
var _evening: Evening
var _closer: Closer
var _skip_at_s := -1.0


## done is what the ending is handed; material is the one the board's pieces are drawn with.
func setup(done: Done, puzzle: Puzzle, material: Material) -> void:
	stage.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), View.world_at(Constants.BOARD.get_center()))
	add_child(stage)
	stage.add_child(stand)
	fireworks.position.z = FIREWORKS_HEIGHT
	stage.add_child(fireworks)
	_puzzle_id = done.puzzle_id
	_paint_day = (material as BaseMaterial3D).albedo_color
	var layers := _layers_of(puzzle)
	var picture := Rect2()
	for placed in done.pieces:
		var piece := placed.piece
		_ids.append(piece.id)
		var layer := layers[piece.id] * View.LAYER_STEP
		var target := _on_stage(Constants.BOARD.position + piece.target)
		var end_deg := Outline.snap_angle_deg(placed.angle_deg, piece.target_angle_deg, piece.outline.symmetry_deg())
		_from.append(_on_stage(placed.pos))
		_layer.append(layer)
		_angle_deg.append(placed.angle_deg)
		_turn_by_deg.append(end_deg - placed.angle_deg)
		_to.append(target)
		_back.append(layer)
		_thick.append(PLAIN_THICK + layer)
		_grows.append(minf(POP_GROWS, POP_MOST_UNITS / piece.outline.radius))
		var box := piece.outline.bounds(piece.target_angle_deg)
		box.position = target - box.size / 2.0
		picture = box if pieces.is_empty() else picture.merge(box)
		var node := MeshInstance3D.new()
		_paints.append(Glow.material(material, piece.color))
		_colors.append(piece.color)
		node.mesh = Models.piece_mesh(piece, _paints.back())
		stage.add_child(node)
		pieces.append(node)
	pivot = Vector3(picture.get_center().x, picture.get_center().y, 0.0)
	for i in _to.size():
		_to[i] -= picture.get_center()
	_riders = Riders.new(done.pieces, _layer)
	visible = false


## A later piece of the puzzle's picture lies higher on the board.
static func _layers_of(puzzle: Puzzle) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for i in puzzle.pieces.size():
		out[puzzle.pieces[i].id] = i
	return out


## Puts the fireworks on the screen. With the closer view (take_over) they open as wide as it allows; they are over
## before the end card comes. Without it they stay left of the card, smaller if they would not fit.
func frame(view: Vector2, layout: Layout) -> void:
	var from := -layout.origin / layout.px_per_unit
	var to := (view - layout.origin) / layout.px_per_unit
	if _view != null:
		# Its places are those of the closest view; pose() holds it there.
		fireworks.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, FIREWORKS_HEIGHT))
		var close := _view.close_shows()
		fireworks.set_places(BurstPlaces.places(_on_stage_rect(close),
			_on_stage_rect(close.intersection(Rect2(from, to - from)))))
		return
	to.x = (layout.tray.position.x - layout.origin.x) / layout.px_per_unit
	var open := _on_stage_rect(Rect2(from, to - from))
	var size := minf(1.0, minf(open.size.x / FIREWORKS_BOX.size.x, open.size.y / FIREWORKS_BOX.size.y))
	var least := open.position - FIREWORKS_BOX.position * size
	var most := open.end - FIREWORKS_BOX.end * size
	var at := Vector2.ZERO.max(least).min(most)
	fireworks.scale = Vector3.ONE * size
	fireworks.position = Vector3(at.x, at.y, FIREWORKS_HEIGHT)


## Ties the ending to the board's picture: from the next pose() on, its evening falls and its target lines fade as the
## rise begins. Call it while the view still has the day's light. leave() puts both back.
func take_over(view: View) -> void:
	_view = view
	var sun := view.sun_light()
	_evening = Evening.new(sun, view.surroundings(), Evening.adds_light(sun), Evening.matches_added(sun))
	_closer = Closer.new()


## At t_s, on the clock pose() is given: from now on the ending shows its end, and the day comes back softly.
func skip(t_s: float) -> void:
	_skip_at_s = t_s
	if _evening != null:
		_evening.go_back(t_s)
		_closer.go_home(t_s)


## The day's light and the board's lines at once. Also happens when the reveal leaves the tree.
func leave() -> void:
	if _evening != null:
		_evening.restore()
		_evening = null
	if is_instance_valid(_view):
		_view.show_lines(true)
		_view.come_closer(0.0)
	_view = null


func _exit_tree() -> void:
	leave()


## Shows the moment t_s seconds after the ending began; past LENGTH_S it holds. dark (0 day, 1 dusk) counts only
## without take_over(); after it the evening's own time says how dark it is.
func pose(t_s: float, dark: float = 0.0) -> void:
	visible = true
	var shown_s := t_s if _skip_at_s < 0.0 else LENGTH_S + t_s - _skip_at_s
	if _evening != null:
		dark = _evening.apply(t_s)
		_view.fade_lines(part(shown_s, CHANGE_AT_S, LINES_FADE_S))
		_view.come_closer(_closer.weight(t_s))
		# The fireworks are far off in the sky: they stay while the view glides. Gliding with the board, their thin
		# trails crossed the pixels so fast that they flickered.
		fireworks.transform = stage.transform.affine_inverse() * _view.held_from_close() * stage.transform \
			* Transform3D(Basis.IDENTITY, Vector3(0, 0, FIREWORKS_HEIGHT))
	var lift := Color.WHITE if _evening == null else _evening.lift()
	var color := _paint_day if lift == Color.WHITE else (_paint_day.srgb_to_linear() * lift).linear_to_srgb()
	var passes := Evening.no_passes() if _evening == null else _evening.passes
	for i in _paints.size():
		_paints[i].albedo_color = color
		Glow.shine(_paints[i], _colors[i], dark, passes)
	_pose_stand(shown_s)
	var thick := soft(part(shown_s, CHANGE_AT_S, THICKEN_S))
	var step := minf(POP_STEP_S, POP_SPAN_S / maxi(pieces.size() - 1, 1))
	var pops := PackedFloat32Array()
	var high := PackedFloat32Array()
	for i in pieces.size():
		pops.append(part(shown_s, POP_AT_S + i * step, POP_LONG_S))
		high.append(POP_HIGH * sin(pops[i] * PI))
	high = _riders.carried(high)
	for i in pieces.size():
		var sinks := _sinks(i, shown_s)
		pieces[i].visible = sinks < 1.0
		var at := _on_the_stand(i, thick, pops[i], sinks)
		at.origin.z += high[i]
		pieces[i].transform = stand.transform * at
	fireworks.set_time(shown_s)
	_change(shown_s, dark, lift)


## How far piece i has handed over to a model's part: 0 not at all, 1 gone.
func _sinks(_i: int, _t_s: float) -> float:
	return 0.0


## What a model adds to the moment.
func _change(_t_s: float, _dark: float, _lift: Color) -> void:
	pass


static func _on_stage_rect(field: Rect2) -> Rect2:
	var low := _on_stage(Vector2(field.position.x, field.end.y))
	return Rect2(low, field.size)


## A field point on the stage: around the board's middle, y up.
static func _on_stage(field: Vector2) -> Vector2:
	var from_middle := field - Constants.BOARD.get_center()
	return Vector2(from_middle.x, -from_middle.y)


func _pose_stand(t_s: float) -> void:
	var up := soft(part(t_s, CHANGE_AT_S, RISE_S))
	# As fast as the pieces grow to their goals, so that none leaves the screen on the way.
	var fits := soft(part(t_s, CHANGE_AT_S, THICKEN_S))
	var turned := TURN_BACK_DEG * soft(part(t_s, CHANGE_AT_S, TURN_BACK_S)) \
		+ TURN_ON_DEG * soft(part(t_s, CHANGE_AT_S + TURN_ON_AFTER_S, TURN_ON_S))
	stand.position = pivot + Vector3(aside.x * fits, aside.y * fits, OUT * up)
	stand.basis = (Basis(Vector3.RIGHT, deg_to_rad(LEAN_DEG * up)) * Basis(Vector3.UP, deg_to_rad(turned))).scaled_local(
		Vector3.ONE * lerpf(1.0, size_up, fits))


## Piece i in the stand's units: at thick 0 exactly where it lay, at 1 grown and at its goal. The pop's height is not in it:
## pose() adds that, as that depends on the pieces under this one.
func _on_the_stand(i: int, thick: float, pop: float, sinks: float) -> Transform3D:
	var size := 1.0 + _grows[i] * sin(pop * PI) - POP_DIPS * sin(clampf(pop * 1.35 - 1.0, 0.0, 1.0) * PI)
	var back := lerpf(_layer[i], _back[i], thick)
	var front := lerpf(_layer[i] + Models.PIECE_HEIGHT, _back[i] + _thick[i], thick) - SINK_DEPTH * sinks
	var lay := _from[i] - Vector2(pivot.x, pivot.y)
	var flat := lay.lerp(_to[i], thick)
	var wide := size * lerpf(1.0, SINK_WIDTH, sinks)
	# The piece's mesh lies on the ground with its height up; on the stage its height points at the camera.
	var basis := Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, -deg_to_rad(_angle_deg[i] + _turn_by_deg[i] * thick))
	return Transform3D(basis.scaled_local(Vector3(wide, maxf((front - back) / Models.PIECE_HEIGHT, 0.1), wide)),
		Vector3(flat.x, flat.y, back))


# Ways to move; u runs from 0 to 1.

static func part(t_s: float, from_s: float, long_s: float) -> float:
	return clampf((t_s - from_s) / long_s, 0.0, 1.0)


static func soft(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)
