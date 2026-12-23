## The whole rise: shape_reveal_plain.gd's pieces, each handing over to its part of the finished model, the base and
## the sun's stalk opening, the sails starting and the bursts' light on the toy. Call setup(), then add_model(), then
## frame() for the screen; then pose(t) each picture. Without a model (none for this puzzle, or not built in time) it
## stays the plain version.
extends "res://scripts/shape/shape_reveal_plain.gd"

const Windmill := preload("res://scripts/shape/models/windmill.gd")
const ModelArrays := preload("res://scripts/shape/models/model_arrays.gd")
const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")

## The windmill's stand holds it under its tower (x = -2 on the stage), a little above the board's middle so that the
## base and the trophy's flag both stay on a phone's screen.
const MODEL_PIVOT := Vector3(-2.0, 2.6, 0.0)
## The picture's lower edge, the top of the model's round base, as the stand sees it.
const GROUND := -28.0
## Per piece: the height of its back and how thick it gets, a little less than the windmill's part.
const MODEL_THICK: Dictionary[String, Vector2] = {"tower": Vector2(-8, 16), "cap": Vector2(-7, 15.6),
	"sail up": Vector2(3, 6.6), "sail down": Vector2(3, 6.8), "sail right": Vector2(3, 7), "sail left": Vector2(3, 7.2),
	"hub": Vector2(4, 9), "door": Vector2(2, 8.4), "sun": Vector2(-4, 8), "meadow left": Vector2(-2, 11),
	"meadow right": Vector2(-2, 11.4)}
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
## The sails start softly and then turn slowly on.
const SAILS_AFTER_S := 0.95
const SAIL_DEG_PER_S := 27.0
const SAIL_EASE_S := 0.5
## The windows and the sails' cloth: the light in them by day and at dusk, as in the sketch.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
const CLOTH_DAY := 0.35
const CLOTH_DUSK := 0.12
## A part not yet there: too small to see, and never zero, which would break its normals.
const UNSEEN := 0.001

var model: Windmill
## For each piece its part of the model.
var _parts: Array[Node3D] = []
var _base: Node3D


## arrays: the model's, built on a worker thread, or null if they are not ready. A trophy color with alpha gives the
## winner's model.
func add_model(arrays: ModelArrays, trophy := Color(0, 0, 0, 0)) -> void:
	var script: String = FinishedModels.BY_ID.get(_puzzle_id, "")
	if arrays == null or script == "":
		return
	var kind: GDScript = load(script)
	model = kind.new(arrays, trophy)
	model.turns_by_itself = false
	model.position.y = GROUND - Windmill.BASE_HEIGHT
	stand.add_child(model)
	model.visible = false
	_base = model.part("extra")
	pivot = MODEL_PIVOT
	for i in _ids.size():
		var goal := model.part(_ids[i])
		_parts.append(goal)
		_to[i] = Vector2(goal.position.x, goal.position.y + model.position.y)
		_back[i] = MODEL_THICK[_ids[i]].x
		_thick[i] = MODEL_THICK[_ids[i]].y
	_place_bursts()


func frame(view: Vector2, layout: Layout) -> void:
	super(view, layout)
	_place_bursts()


## Where the bursts open, for the toy's shader, as frame() sets the fireworks. pose() then holds them on the screen
## while the view glides; the light on the toy keeps coming from where frame() put them.
func _place_bursts() -> void:
	if model != null:
		model.material.set_shader_parameter("burst_at", fireworks.places_through(stage.transform * fireworks.transform))


## When piece i's part starts to swell.
func _round_at(i: int) -> float:
	return CHANGE_AT_S + ROUND_AFTER_S + i * ROUND_STEP_S


func _sinks(i: int, t_s: float) -> float:
	return 0.0 if model == null else part(t_s, _round_at(i) + SINK_AFTER_S, SINK_LONG_S)


func _change(t_s: float, dark: float, lift: Color) -> void:
	if model == null:
		return
	model.visible = t_s > CHANGE_AT_S
	var on := maxf(t_s - CHANGE_AT_S - SAILS_AFTER_S, 0.0)
	var turned := deg_to_rad(SAIL_DEG_PER_S) * (on - SAIL_EASE_S * (1.0 - exp(-on / SAIL_EASE_S)))
	model.sail_angle = fposmod(turned, TAU)
	for i in _parts.size():
		var u := part(t_s, _round_at(i), ROUND_LONG_S)
		var wide := lerpf(ROUND_FROM, 1.0, _bouncy(u, ROUND_PAST)) if u > 0.0 else UNSEEN
		var deep := lerpf(DEEP_FROM, 1.0, 1.0 - pow(1.0 - u, 3.0)) if u > 0.0 else UNSEEN
		_parts[i].scale = Vector3(wide, wide, deep)
	_base.scale = Vector3.ONE * maxf(_bouncy(part(t_s, CHANGE_AT_S + BASE_AFTER_S, BASE_LONG_S), BASE_PAST), UNSEEN)
	model.place_parts()
	# The windows come on softly at both ends of the dusk.
	model.set_lights(lerpf(WINDOW_DAY, WINDOW_DUSK, soft(dark)), lerpf(CLOTH_DAY, CLOTH_DUSK, dark))
	model.set_dusk_lift(lift)
	if _evening != null:
		model.set_passes(_evening.passes)
	model.set_own_light(dark)
	model.material.set_shader_parameter("burst_light", fireworks.burst_light(t_s, dark))


## Eases out, a little past the end and back.
static func _bouncy(u: float, past: float) -> float:
	var v := u - 1.0
	return 1.0 + (past + 1.0) * v * v * v + past * v * v
