## How the ending looks at full dusk: the model, the thick pieces and the board as light as in the sketch the owner
## picked (moonlit, not black), and by day as before.
extends "res://tests/reveal_case.gd"

const Evening := preload("res://scripts/shape/shape_evening.gd")
const View := preload("res://scripts/shape/shape_view.gd")

## The sketch: sun #fff2da 0.3 -> #a9b8ff 0.15, sky light #e8eeff 0.3 -> #8d9cf0 0.21, the two passes each shown in
## sRGB and added. For a surface of linear albedo 0.3 that faces up (sun part times 0.869), red channel:
##   day  e(0.3 * 1.0   * 0.3  * 0.869) + e(0.3 * 0.807 * 0.3)  = 0.310 + 0.299 = 0.609
##   dusk e(0.3 * 0.397 * 0.15 * 0.869) + e(0.3 * 0.266 * 0.21) = 0.137 + 0.141 = 0.278;  0.278 / 0.609 = 0.45
## green and blue the same way give 0.51 and 0.81.
const SKETCH_KEPT := Vector3(0.45, 0.51, 0.81)
const KEPT_TOLERANCE := 0.07
## The sketch's dusk board, DUSK.board in its stage.
const SKETCH_BOARD := Color("#2a3677")
const BOARD_TOLERANCE := 0.04
const BOARD_COLOR := Color("#fff1d6")
const ALBEDO := 0.3
## 1 / sqrt(1 + 0.2025 + 0.1225): how high the sun stands over the flat board.
const SUN_ON_UP := 0.869
## Full dusk, between the first two bursts.
const DUSK_S := 2.5


## The sun's and the sky light's part on an up-facing surface of this linear color, as shown.
func _shown(view: View, surface: Vector3, added: bool) -> Vector3:
	var sun := view.sun_light()
	var env := view.surroundings()
	var from_sun := _linear(sun.light_color) * sun.light_energy * SUN_ON_UP * surface
	var from_sky := _linear(env.ambient_light_color) * env.ambient_light_energy * surface
	if added:
		return _encoded(from_sun) + _encoded(from_sky)
	return _encoded(from_sun + from_sky)


static func _linear(color: Color) -> Vector3:
	var out := color.srgb_to_linear()
	return Vector3(out.r, out.g, out.b)


static func _encoded(linear: Vector3) -> Vector3:
	var out := Color(linear.x, linear.y, linear.z).linear_to_srgb()
	return Vector3(out.r, out.g, out.b)


## [view, reveal] of a windmill's ending that has taken the board over.
func _ending(shadows: bool, with_model: bool) -> Array:
	var view := View.new(shadows)
	await mount(view, Vector2i(100, 100))
	view.show_puzzle(_puzzle("windmill"))
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle), with_model)
	reveal.take_over(view)
	return [view, reveal]


## The model's lift as a factor of linear light. Compatibility takes a shader's ALBEDO as sRGB and makes it linear
## after the shader has run, so the uniform on the paint is in sRGB values.
func _model_lift(reveal: Reveal) -> Vector3:
	var set_to: Variant = reveal.model.material.get_shader_parameter("dusk_lift")
	if set_to is Vector3:
		var out: Vector3 = set_to
		return _linear(Color(out.x, out.y, out.z))
	return Vector3.ONE


func _piece_paint(reveal: Reveal) -> Color:
	var paint := reveal.pieces[0].mesh.surface_get_material(0) as BaseMaterial3D
	return paint.albedo_color


func _check_kept(view: View, lift: Vector3, day: Vector3, added: bool, what: String) -> void:
	var kept := _shown(view, lift * ALBEDO, added) / day
	var off := (kept - SKETCH_KEPT).abs()
	check(off[off.max_axis_index()] <= KEPT_TOLERANCE,
		"%s: keeps %s of its day brightness, the sketch %s" % [what, kept, SKETCH_KEPT])


func test_the_model_at_dusk_is_as_light_as_in_the_sketch() -> void:
	for shadows: bool in [true, false]:
		var both := await _ending(shadows, true)
		var view: View = both[0]
		var reveal: Reveal = both[1]
		var added := Evening.adds_light(view.sun_light())
		var day := _shown(view, Vector3.ONE * ALBEDO, added)
		reveal.pose(DUSK_S)
		_check_kept(view, _model_lift(reveal), day, added, "shadows %s, model" % shadows)
		unmount()


func test_a_thick_piece_at_dusk_is_as_light_as_in_the_sketch() -> void:
	for shadows: bool in [true, false]:
		var both := await _ending(shadows, false)
		var view: View = both[0]
		var reveal: Reveal = both[1]
		var added := Evening.adds_light(view.sun_light())
		var day := _shown(view, Vector3.ONE * ALBEDO, added)
		reveal.pose(DUSK_S)
		_check_kept(view, _linear(_piece_paint(reveal)), day, added, "shadows %s, piece" % shadows)
		unmount()


func test_the_board_at_dusk_has_the_sketchs_navy() -> void:
	for shadows: bool in [true, false]:
		var both := await _ending(shadows, true)
		var view: View = both[0]
		var reveal: Reveal = both[1]
		reveal.pose(DUSK_S)
		var board := _shown(view, _linear(BOARD_COLOR), Evening.adds_light(view.sun_light()))
		var off := (board - Vector3(SKETCH_BOARD.r, SKETCH_BOARD.g, SKETCH_BOARD.b)).abs()
		check(off[off.max_axis_index()] <= BOARD_TOLERANCE, "shadows %s: board %s" % [shadows, board])
		unmount()


## The sketch's dusk shadow takes 0.22 of the board's brightness; a shadow leaves (1 - opacity) of the sun's light.
func test_the_shadow_on_the_dusk_board_is_as_soft_as_in_the_sketch() -> void:
	var both := await _ending(true, true)
	var view: View = both[0]
	var reveal: Reveal = both[1]
	var sun := view.sun_light()
	var day := sun.shadow_opacity
	var added := Evening.adds_light(sun)
	reveal.pose(DUSK_S)
	var lit := _shown(view, _linear(BOARD_COLOR), added)
	var energy := sun.light_energy
	sun.light_energy = energy * (1.0 - sun.shadow_opacity)
	var shaded := _shown(view, _linear(BOARD_COLOR), added)
	sun.light_energy = energy
	var left := Color(shaded.x, shaded.y, shaded.z).get_luminance() / Color(lit.x, lit.y, lit.z).get_luminance()
	check(left >= 1.0 - 0.22 - 0.03, "the shadow leaves %.2f of the board's brightness" % left)
	reveal.pose(6.0)
	eq(sun.shadow_opacity, day, "the day's shadow")


func test_the_paint_is_its_own_again_by_day() -> void:
	for with_model: bool in [true, false]:
		var both := await _ending(true, with_model)
		var reveal: Reveal = both[1]
		var paint := _piece_paint(reveal)
		reveal.pose(DUSK_S)
		check(_piece_paint(reveal) != paint, "model %s: lifted at dusk" % with_model)
		reveal.pose(6.0)
		eq(_piece_paint(reveal), paint, "model %s: pieces" % with_model)
		if with_model:
			eq(_model_lift(reveal), Vector3.ONE, "the model")
		unmount()
