## The whole rise: shape_reveal_plain.gd's pieces, each handing over to its part of the finished model, the stand
## opening, what spins starting and the bursts' light on the toy. Call setup(), then add_model(), then frame() for the
## screen; then pose(t) each picture. Without a model (none for this puzzle, or not loaded in time) it stays the plain
## version. All that differs from model to model is in its data.
extends "res://scripts/shape/shape_reveal_plain.gd"

const ToyModel := preload("res://scripts/shape/models/toy_model.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Reach := preload("res://scripts/shape/shape_model_reach.gd")

## When the first part swells out of its piece, how soon the next follows and how long each takes.
const ROUND_AFTER_S := 0.36
const ROUND_STEP_S := 0.028
const ROUND_LONG_S := 0.4
const ROUND_FROM := 0.62
const DEEP_FROM := 0.6
## Past the end and back, but not so far that the trophy's flag leaves a phone's screen.
const ROUND_PAST := 1.1
## The piece goes while its part comes.
const SINK_AFTER_S := 0.05
const SINK_LONG_S := 0.13
## The base opens like a plate.
const BASE_AFTER_S := 0.45
const BASE_LONG_S := 0.5
const BASE_PAST := 1.4
## A one-color animal's own paint starts on a part once it is well out in its piece's color, and the face follows the
## last part. With the most pieces (11) all is done by 2.09 s, just before the first firework bursts at 2.1.
const PAINT_AFTER_S := 0.18
const PAINT_LONG_S := 0.22
const FACE_LONG_S := 0.1
## What spins starts softly and then turns slowly on.
const SPIN_AFTER_S := 0.95
const SPIN_EASE_S := 0.5
## A part not yet there: too small to see, and never zero, which would break its normals.
const UNSEEN := 0.001

var model: ToyModel
## For each piece its part of the model.
var _parts: Array[Node3D] = []
var _base: Node3D
## A one-color animal: how far the paint has run down each part, by part number.
var _runs := PackedFloat32Array()


## data: the model's, loaded on a worker thread, or null if it is not there. Data without a part for every piece gives
## the plain ending. A trophy color with alpha gives the winner's model.
func add_model(data: ModelData, trophy := Color(0, 0, 0, 0)) -> void:
	if data == null:
		return
	if not data.fits(_ids):
		push_warning("shape model %s: it does not fit the puzzle (a piece has no part)" % _puzzle_id)
		return
	model = ToyModel.new(data, trophy)
	model.turns_by_itself = false
	model.position.y = data.ground - data.base_height
	stand.add_child(model)
	model.visible = false
	_base = model.part(ModelData.STAND)
	pivot = data.pivot
	for i in _ids.size():
		var goal := model.part(_ids[i])
		_parts.append(goal)
		_to[i] = Vector2(goal.position.x, goal.position.y + model.position.y)
		var deep := data.back_thick[model.part_index(_ids[i])]
		_back[i] = deep.x
		_thick[i] = deep.y
	if data.from_piece_colors:
		_color_parts()
	_place_bursts()


## Keeps the model inside this part of the board's field in every pose of its turn: smaller if it must be, and moved no
## further than it takes.
func keep_in(room: Rect2) -> void:
	if model == null:
		return
	var reach := Reach.of(model.data)
	var open := _on_stage_rect(room)
	size_up = minf(FULL, minf(open.size.x / reach.size.x, open.size.y / reach.size.y))
	var held := Vector2(pivot.x, pivot.y)
	aside = held.clamp(open.position - reach.position * size_up, open.end - reach.end * size_up) - held


func frame(view: Vector2, layout: Layout) -> void:
	super(view, layout)
	_place_bursts()


## Where the bursts open, for the toy's shader, as frame() sets the fireworks. pose() then holds them on the screen
## while the view glides; the light on the toy keeps coming from where frame() put them.
func _place_bursts() -> void:
	if model != null:
		model.material.set_shader_parameter("burst_at", fireworks.places_through(stage.transform * fireworks.transform))


## Each piece's color on its part; the stand keeps its own.
func _color_parts() -> void:
	var colors: Array[Color] = []
	colors.resize(model.data.parts.size())
	colors.fill(Color(0, 0, 0, 0))
	for i in _ids.size():
		colors[model.part_index(_ids[i])] = Color(_colors[i], 1.0)
	_runs.resize(colors.size())
	model.set_piece_colors(colors)


## The paint runs over the parts in the order the pieces were placed.
func _paint_over(t_s: float) -> void:
	for i in _ids.size():
		_runs[model.part_index(_ids[i])] = part(t_s, _round_at(i) + PAINT_AFTER_S, PAINT_LONG_S)
	var face_at := _round_at(_ids.size() - 1) + PAINT_AFTER_S + PAINT_LONG_S
	model.set_paint(_runs, part(t_s, face_at, FACE_LONG_S))


## When piece i's part starts to swell.
func _round_at(i: int) -> float:
	return CHANGE_AT_S + ROUND_AFTER_S + i * ROUND_STEP_S


func _sinks(i: int, t_s: float) -> float:
	return 0.0 if model == null else part(t_s, _round_at(i) + SINK_AFTER_S, SINK_LONG_S)


func _change(t_s: float, dark: float, lift: Color) -> void:
	if model == null:
		return
	var data := model.data
	model.visible = t_s > CHANGE_AT_S
	var on := maxf(t_s - CHANGE_AT_S - SPIN_AFTER_S, 0.0)
	var turned := deg_to_rad(data.spin_deg_per_s) * (on - SPIN_EASE_S * (1.0 - exp(-on / SPIN_EASE_S)))
	model.sail_angle = fposmod(turned, TAU)
	for i in _parts.size():
		var u := part(t_s, _round_at(i), ROUND_LONG_S)
		var wide := lerpf(ROUND_FROM, 1.0, _bouncy(u, ROUND_PAST)) if u > 0.0 else UNSEEN
		var deep := lerpf(DEEP_FROM, 1.0, 1.0 - pow(1.0 - u, 3.0)) if u > 0.0 else UNSEEN
		_parts[i].scale = Vector3(wide, wide, deep)
	_base.scale = Vector3.ONE * maxf(_bouncy(part(t_s, CHANGE_AT_S + BASE_AFTER_S, BASE_LONG_S), BASE_PAST), UNSEEN)
	model.place_parts()
	if data.from_piece_colors:
		_paint_over(t_s)
	# The windows come on softly at both ends of the dusk.
	model.set_lights(lerpf(data.window_day, data.window_dusk, soft(dark)), lerpf(data.cloth_day, data.cloth_dusk, dark))
	model.set_dusk_lift(lift)
	if _evening != null:
		model.set_passes(_evening.passes)
	model.set_own_light(dark)
	model.material.set_shader_parameter("burst_light", fireworks.burst_light(t_s, dark))


## Eases out, a little past the end and back.
static func _bouncy(u: float, past: float) -> float:
	var v := u - 1.0
	return 1.0 + (past + 1.0) * v * v * v + past * v * v
