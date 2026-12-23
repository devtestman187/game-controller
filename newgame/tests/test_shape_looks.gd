## The look the owner approved is Compatibility's (TV and tablet); the iPhone's mobile renderer has to show the same.
extends "res://tests/case.gd"

const Evening := preload("res://scripts/shape/shape_evening.gd")
const View := preload("res://scripts/shape/shape_view.gd")
## The brief's limit for a part of the picture, in steps of 255 per channel, at any moment but 2.2 s.
const MOST_STEPS := 12
## The board alone, computed: half the limit, as the toy and the bursts add their own differences.
const MOST_BOARD_STEPS := 6
## The board's cream and how high the sun stands over it, as in test_shape_evening.gd.
const BOARD_COLOR := Color("#fff1d6")
const SUN_ON_BOARD := 0.869
const STEP_S := 0.05


## A view lit as speed_view lights Compatibility with shadows (two passes) or the other renderers (one linear sum).
func _view(two_passes: bool) -> View:
	var view := View.new(true)
	await mount(view, Vector2i(100, 100))
	view.sun_light().light_energy = 0.22 if two_passes else 0.62
	view.surroundings().ambient_light_energy = 0.27 if two_passes else 0.5
	return view


## The flat board as the screen shows it: Compatibility encodes the sun's and the sky's light each and adds the two.
func _board(view: View, two_passes: bool) -> Color:
	var env := view.surroundings()
	var sun := view.sun_light()
	var albedo := BOARD_COLOR.srgb_to_linear()
	var from_sun := albedo * sun.light_color.srgb_to_linear() * (sun.light_energy * SUN_ON_BOARD)
	var from_sky := albedo * env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	if two_passes:
		return from_sun.linear_to_srgb() + from_sky.linear_to_srgb()
	return (from_sun + from_sky).linear_to_srgb()


func _steps(a: Color, b: Color) -> float:
	return 255.0 * maxf(absf(minf(a.r, 1.0) - minf(b.r, 1.0)),
		maxf(absf(minf(a.g, 1.0) - minf(b.g, 1.0)), absf(minf(a.b, 1.0) - minf(b.b, 1.0))))


func test_the_evening_shows_the_same_board_in_one_linear_sum_as_in_two_passes() -> void:
	var there := await _view(true)
	var here := await _view(false)
	var compat := Evening.new(there.sun_light(), there.surroundings(), true)
	var mobile := Evening.new(here.sun_light(), here.surroundings(), false, true)
	var board := 0.0
	var lift := 0.0
	for i in 121:
		compat.apply(i * STEP_S)
		mobile.apply(i * STEP_S)
		board = maxf(board, _steps(_board(there, true), _board(here, false)))
		# The paint of what stands on the board is lifted by the same factor, to the last bit that matters.
		lift = maxf(lift, _steps(compat.lift(), mobile.lift()))
	check(board <= MOST_BOARD_STEPS, "board %.1f steps from Compatibility's" % board)
	check(lift < 0.5, "the toy's lift %.1f steps from Compatibility's" % lift)


## The two renderers' pictures of one moment, part by part.
func test_the_mobile_renderer_shows_the_windmill_as_compatibility_does() -> void:
	if OS.get_name() == "Linux" and OS.get_environment("DISPLAY") + OS.get_environment("WAYLAND_DISPLAY") == "":
		print("SKIP test_shape_looks: no screen, the two renderers were not compared")
		check(true, "no screen")
		return
	var compat := _measure("gl_compatibility")
	var mobile := _measure("mobile")
	if compat.is_empty() or mobile.is_empty():
		return
	if mobile["renderer"] != "mobile":
		print("SKIP test_shape_looks: no mobile renderer here, the two renderers were not compared")
		return
	for part: String in compat:
		if part == "renderer":
			continue
		var want: PackedStringArray = str(compat[part]).split(",")
		var got: PackedStringArray = str(mobile[part]).split(",")
		var most := 0
		for i in 3:
			most = maxi(most, absi(got[i].to_int() - want[i].to_int()))
		check(most <= MOST_STEPS, "%s: mobile %s, Compatibility %s" % [part, mobile[part], compat[part]])


## The parts' mean colors in a window run of that renderer, by name; "renderer" is the one that really ran.
func _measure(method: String) -> Dictionary:
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"),
		"--rendering-method", method, "--script", "res://tests/measure_look.gd"], out, true)
	var found := RegEx.create_from_string("MEASURE_LOOK ([^\\r\\n]+)").search("\n".join(PackedStringArray(out)))
	eq(code, 0, "%s window run exit code" % method)
	check(found != null, "%s window run printed its colors" % method)
	var parts := {}
	if found == null:
		return parts
	print(found.get_string(0))
	for pair in found.get_string(1).split(" "):
		parts[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	return parts
