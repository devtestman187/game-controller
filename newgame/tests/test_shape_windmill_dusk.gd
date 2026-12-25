## The windmill at dusk: an evening toy with warm lit windows. Its colors are worked out here from the paints, the
## view's light and the model's settings as the shader mixes them (an upward face, without the shade and the bursts).
extends "res://tests/reveal_case.gd"

const Evening := preload("res://scripts/shape/shape_evening.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Glow := preload("res://scripts/shape/shape_glow.gd")
const Plan := preload("res://tools/models/windmill/windmill_plan.gd")
const Walls := preload("res://tools/models/windmill/windmill_walls.gd")

const DUSK_S := 3.0
const BOARD_COLOR := Color("#fff1d6")
## 1 / sqrt(1 + 0.2025 + 0.1225): how high the sun stands over the flat board.
const SUN_ON_UP := 0.869
## The sails' cloth: how much of cloth_light it takes, and how much lighter than its frame it is painted.
const CLOTH_GLOW := 0.8
const CLOTH_PALER := 0.32
## The plan: a pane against its wall, and a sail's cloth against the board.
const WINDOW_CONTRAST := 1.8
const SAIL_CONTRAST := 1.5
## "About 0.2" of what a piece without a model shines.
const OWN_FROM := 0.15
const OWN_TO := 0.25


## The windmill's ending at DUSK_S on a view of its own: the view and the reveal.
func _dusk(shadows: bool) -> Array:
	var view := View.new(shadows)
	await mount(view, Vector2i(100, 100))
	var puzzle := _puzzle("windmill")
	view.show_puzzle(puzzle)
	var reveal := await _reveal(puzzle, _done(puzzle))
	reveal.take_over(view)
	reveal.pose(DUSK_S)
	return [view, reveal]


## The linear color a face shows: albedo under sun and sky, plus what it shines by itself (both linear).
func _shown(view: View, albedo: Color, shine: Color) -> Color:
	var sun := view.sun_light()
	var env := view.surroundings()
	var from_sun := albedo * sun.light_color.srgb_to_linear() * (sun.light_energy * SUN_ON_UP)
	var from_sky := albedo * env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy + shine
	var seen := (from_sun + from_sky).linear_to_srgb()
	if Evening.adds_light(sun):
		seen = from_sun.linear_to_srgb() + from_sky.linear_to_srgb()
	return seen.clamp().srgb_to_linear()


static func _number(model: ToyModel, name: String, unset: float = 0.0) -> float:
	var value: Variant = model.material.get_shader_parameter(name)
	return unset if value == null else float(value)


## A painted face of the toy; glow is the mesh's: 1 a window, 0.8 a sail's cloth, 0 the rest.
func _face(view: View, model: ToyModel, paint: Color, glow: float) -> Color:
	var lift: Vector3 = model.material.get_shader_parameter("dusk_lift")
	var albedo := Color(paint.r * lift.x, paint.g * lift.y, paint.b * lift.z).srgb_to_linear()
	var emission := paint * (glow * _number(model, "cloth_light"))
	if glow > 0.9:
		emission = paint * _number(model, "window_light")
		albedo *= _number(model, "window_paint", 1.0)
	else:
		var linear := paint.srgb_to_linear()
		var own := linear.get_luminance()
		var wanted := _number(model, "own_least") + _number(model, "own_share") * own
		var shine := (linear * (wanted / own) * _number(model, "own_light")).clamp()
		emission += shine.linear_to_srgb()
	emission.a = 1.0
	return _shown(view, albedo, emission.srgb_to_linear())


static func _ratio(a: Color, b: Color) -> float:
	var one := a.get_luminance()
	var two := b.get_luminance()
	return (maxf(one, two) + 0.05) / (minf(one, two) + 0.05)


func test_the_windmill_shines_about_a_fifth_of_what_a_piece_does() -> void:
	var model: ToyModel = (await _dusk(true))[1].model
	var floor_part := _number(model, "own_least") / Glow.LEAST_LIGHT
	var share_part := _number(model, "own_share") / Glow.OWN_LIGHT
	check(floor_part >= OWN_FROM and floor_part <= OWN_TO, "floor: %.2f of a piece's" % floor_part)
	check(share_part >= OWN_FROM and share_part <= OWN_TO, "share: %.2f of a piece's" % share_part)


func test_the_lit_panes_are_warm_and_not_paled() -> void:
	# The pane's paint #FFD36B is linear (1, 0.651, 0.147): green to red 0.65, blue to red 0.15.
	for shadows: bool in [true, false]:
		var both := await _dusk(shadows)
		var pane := _face(both[0], both[1].model, Plan.WARM, 1.0)
		check(pane.g / pane.r <= 0.68, "green to red %.2f, shadows %s" % [pane.g / pane.r, shadows])
		check(pane.b / pane.r <= 0.18, "blue to red %.2f, shadows %s" % [pane.b / pane.r, shadows])
		unmount()


func test_the_windows_stand_out_and_the_sails_stand_off_the_board() -> void:
	for shadows: bool in [true, false]:
		var both := await _dusk(shadows)
		var view: View = both[0]
		var model: ToyModel = both[1].model
		var pane := _face(view, model, Plan.WARM, 1.0)
		var wall := _face(view, model, Walls.PLASTER, 0.0)
		check(pane.get_luminance() > wall.get_luminance() and _ratio(pane, wall) >= WINDOW_CONTRAST,
			"pane to wall %.2f, shadows %s" % [_ratio(pane, wall), shadows])
		var board := _shown(view, BOARD_COLOR.srgb_to_linear(), Color.BLACK)
		for color: Color in [Plan.YELLOW, Plan.TEAL, Plan.PINK, Plan.SLATE]:
			var cloth := _face(view, model, color.lightened(CLOTH_PALER), CLOTH_GLOW)
			var name := color.to_html(false)
			check(pane.get_luminance() > cloth.get_luminance(), "pane over cloth #%s, shadows %s: %.3f, %.3f" % [name,
				shadows, pane.get_luminance(), cloth.get_luminance()])
			check(cloth.get_luminance() > board.get_luminance() and _ratio(cloth, board) >= SAIL_CONTRAST,
				"cloth #%s to board %.2f, shadows %s" % [name, _ratio(cloth, board), shadows])
		unmount()
