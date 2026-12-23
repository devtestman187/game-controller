## Pieces with no model keep their colors at dusk: they shine a little by themselves, so that every color of the library
## stands out from the dusk board, and by day they look as before.
extends "res://tests/reveal_case.gd"

const Evening := preload("res://scripts/shape/shape_evening.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Glow := preload("res://scripts/shape/shape_glow.gd")

const BOARD_COLOR := Color("#fff1d6")
## 1 / sqrt(1 + 0.2025 + 0.1225): how high the sun stands over the flat board.
const SUN_ON_UP := 0.869
const DUSK_S := 2.5
## The plan: contrast of a piece's face to the dusk board.
const LEAST_CONTRAST := 1.6


func _ids() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at("res://data/shape"):
		if file.ends_with(".json") and not file in ["index.json", "puzzle.schema.json", "_template.json"]:
			out.append(file.get_basename())
	return out


## The relative luminance an up-facing surface shows under the view's light, with its own shine. Compatibility with
## shadows encodes the sun's and the sky's pass each and adds them.
func _shown(view: View, albedo: Color, shine: Color, added: bool) -> float:
	var sun := view.sun_light()
	var env := view.surroundings()
	var from_sun := albedo * sun.light_color.srgb_to_linear() * (sun.light_energy * SUN_ON_UP)
	var from_sky := albedo * env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy + shine
	var seen := (from_sun + from_sky).linear_to_srgb()
	if added:
		seen = from_sun.linear_to_srgb() + from_sky.linear_to_srgb()
	return seen.clamp().srgb_to_linear().get_luminance()


static func _shine(paint: BaseMaterial3D) -> Color:
	if not paint.emission_enabled:
		return Color.BLACK
	return paint.emission.srgb_to_linear() * paint.emission_energy_multiplier


func _paint(reveal: Reveal, i: int) -> BaseMaterial3D:
	return reveal.pieces[i].mesh.surface_get_material(0) as BaseMaterial3D


func test_every_color_of_the_library_stands_out_from_the_dusk_board() -> void:
	var ids := _ids()
	check(ids.size() >= 17, "the library: %s" % [ids])
	for shadows: bool in [true, false]:
		for id in ids:
			var view := View.new(shadows)
			await mount(view, Vector2i(100, 100))
			var puzzle := _puzzle(id)
			view.show_puzzle(puzzle)
			var done := _done(puzzle)
			var reveal := await _reveal(puzzle, done, false)
			reveal.take_over(view)
			reveal.pose(DUSK_S)
			var added := Evening.adds_light(view.sun_light())
			var board := _shown(view, BOARD_COLOR.srgb_to_linear(), Color.BLACK, added)
			for i in done.pieces.size():
				var paint := _paint(reveal, i)
				var color := done.pieces[i].piece.color
				var albedo := color.srgb_to_linear() * paint.albedo_color.srgb_to_linear()
				var face := _shown(view, albedo, _shine(paint), added)
				var contrast := (face + 0.05) / (board + 0.05)
				check(contrast >= LEAST_CONTRAST, "%s %s #%s shadows %s: %.2f to the board" % [id,
					done.pieces[i].piece.id, color.to_html(false), shadows, contrast])
			unmount()


func test_by_day_the_pieces_do_not_shine() -> void:
	var view := View.new(true)
	await mount(view, Vector2i(100, 100))
	var puzzle := _puzzle("boat")
	view.show_puzzle(puzzle)
	var reveal := await _reveal(puzzle, _done(puzzle), false)
	reveal.take_over(view)
	for t: float in [0.0, DUSK_S, 6.0]:
		reveal.pose(t)
		for i in reveal.pieces.size():
			var shine := _shine(_paint(reveal, i))
			if t == DUSK_S:
				check(shine.get_luminance() > 0.01, "piece %d shines at dusk: %s" % [i, shine])
			else:
				eq(Color(shine.r, shine.g, shine.b), Color(0, 0, 0), "piece %d at %s s" % [i, t])
				eq(_paint(reveal, i).albedo_color, Color.WHITE, "piece %d's paint at %s s" % [i, t])


## Red, green and blue each within 0.001, a quarter of a step of 255.
func _near(got: Color, want: Color, what: String) -> void:
	var off := maxf(absf(got.r - want.r), maxf(absf(got.g - want.g), absf(got.b - want.b)))
	check(off < 0.001, "%s: got %s, want %s" % [what, got, want])


## The four passes of shape_evening.gd, linear: Compatibility's sun and sky light, then the lights set here.
static func _passes(there_sun: Vector3, there_sky: Vector3, sun: Vector3, sky: Vector3) -> PackedVector3Array:
	return PackedVector3Array([there_sun, there_sky, sun, sky])


## White paint, no shine of its own (dark 0). Compatibility's passes: sky 0.214041 (sRGB 0.5) and sun
## 0.058546 * 0.869 = 0.050876 (sRGB 0.25); the screen adds them: sRGB 0.75 = 0.522522 linear, in every channel.
## Own lights: red 0.1, so shine 0.522522 - 0.1 = 0.422522 = sRGB 0.681811. Green 0.8, too bright: no shine, the paint
## keeps 0.522522 / 0.8 = 0.653153 = sRGB 0.828437. Blue 0.601291 * 0.869 = 0.522522 from the sun: nothing to change.
func test_a_renderer_that_sums_the_lights_gets_the_two_passes_as_shine_or_less_paint() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color.WHITE
	var passes := _passes(Vector3.ONE * 0.058546, Vector3.ONE * 0.214041, Vector3(0, 0, 0.601291),
		Vector3(0.1, 0.8, 0))
	Glow.shine(paint, Color.WHITE, 0.0, passes)
	_near(paint.emission, Color(0.681811, 0, 0), "shine")
	_near(paint.albedo_color, Color(1, 0.828437, 1), "paint")
	eq(paint.emission_energy_multiplier, 1.0, "shine's energy")


## Gray paint 0.5 on a gray 0.5, dark 0.5. Compatibility multiplies as sRGB: 0.25 = 0.050876 linear.
## The gray's own shine: luminance 0.11 + 0.4 * 0.214041 = 0.195616 = sRGB 0.479570, at dark 0.5 0.239785 =
## 0.046882 linear. Sky pass 0.050876 * 0.3 + 0.046882 = 0.062145 = sRGB 0.276516; sun pass 0.050876 * 0.6 * 0.869
## = 0.026527 = sRGB 0.177518; together 0.454034 = 0.173935 linear. Own lights: this renderer goes linear first,
## 0.214041 * 0.214041 = 0.045814, times 0.2 + 0.4 * 0.869 = 0.5476: 0.025088. Shine 0.148847 = sRGB 0.422047.
func test_near_black_the_shine_makes_up_for_multiplying_in_linear_light() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.5, 0.5, 0.5)
	var passes := _passes(Vector3.ONE * 0.6, Vector3.ONE * 0.3, Vector3.ONE * 0.4, Vector3.ONE * 0.2)
	Glow.shine(paint, Color(0.5, 0.5, 0.5), 0.5, passes)
	_near(paint.emission, Color(0.422047, 0.422047, 0.422047), "shine")
	_near(paint.albedo_color, Color(0.5, 0.5, 0.5), "paint")
	eq(paint.emission_energy_multiplier, 1.0, "shine's energy")


func test_the_count_compiles_the_shining_shader() -> void:
	var scene: Node = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	scene.call("pick", "boat")
	await settle()
	var shining := scene.find_children("*WarmUp", "MeshInstance3D", true, false).filter(
		func(node: MeshInstance3D) -> bool:
			var paint := node.mesh.surface_get_material(0) as BaseMaterial3D
			return paint != null and paint.emission_enabled)
	eq(shining.size(), 1, "one shining stand-in drawn in the count")
