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


func test_a_light_with_nothing_in_it_is_written_as_off() -> void:
	var view := await _view(false)
	var evening := Evening.new(view.sun_light(), view.surroundings(), false, true)
	evening._write_light(Color(0, 0, 0), Color(0, 0, 0))
	_check_lights(view, "black")
	eq(view.sun_light().light_energy, 0.0, "black sun's energy")
	eq(view.surroundings().ambient_light_energy, 0.0, "black sky's energy")
	evening._write_light(Color(-0.1, 0, -0.2), Color(-0.1, -0.1, 0))
	_check_lights(view, "below black")


func test_every_light_of_the_matched_evening_is_a_usable_number() -> void:
	for back_at: float in [INF, 2.8]:
		var view := await _view(false)
		var evening := Evening.new(view.sun_light(), view.surroundings(), false, true)
		var back := false
		# 6.1 s in steps of 0.02 s.
		for i in 306:
			if not back and i * 0.02 >= back_at - 0.001:
				evening.go_back(back_at)
				back = true
			evening.apply(i * 0.02)
			_check_lights(view, "at %.2f s, back at %.1f" % [i * 0.02, back_at])


func _check_lights(view: View, when: String) -> void:
	var sun := view.sun_light()
	var env := view.surroundings()
	var sky := env.ambient_light_color
	var values := [sun.light_energy, sun.light_color.r, sun.light_color.g, sun.light_color.b,
		env.ambient_light_energy, sky.r, sky.g, sky.b]
	for value: float in values:
		if not is_finite(value) or value < 0.0:
			check(false, "%s: sun %s x %s, sky %s x %s" % [when, sun.light_color, sun.light_energy, sky,
				env.ambient_light_energy])
			return
	check(true, when)


## Dusk starts at 0.1 s and takes 1.98 s, leaning 1.045 to its start: dark is 0.00001 about 0.000019 s in. The dawn
## ends at 6 s, leaning 0.955 at its end: dark is 0.00001 about 0.000017 s before. 0.12 s and 5.98 s are the first and
## last whole steps of 0.02 s; the fade itself moves Compatibility's board more than 2 steps there, so for those the
## mobile board may be 2 steps further from its day than Compatibility's is from its own.
func test_the_dusk_starts_and_ends_at_the_day_s_own_board() -> void:
	var there := await _view(true)
	var here := await _view(false)
	var compat := Evening.new(there.sun_light(), there.surroundings(), true)
	var mobile := Evening.new(here.sun_light(), here.surroundings(), false, true)
	var there_day := _board(there, true)
	var here_day := _board(here, false)
	for t: float in [0.100019, 0.12, 5.98, 5.999983]:
		check(compat.apply(t) > 0.0 and mobile.apply(t) > 0.0, "%s s is past the day" % t)
		var tv := _steps(_board(there, true), there_day)
		var phone := _steps(_board(here, false), here_day)
		print("BOARD_AT t=%s Compatibility=%.3f mobile=%.3f" % [t, tv, phone])
		var whole := t == 0.12 or t == 5.98
		var most := tv + 2.0 if whole else 2.0
		check(phone <= most, "%s s: mobile board %.2f steps from its day, at most %.2f" % [t, phone, most])
		check(whole or tv <= 2.0, "%s s: Compatibility's board %.2f steps from its day" % [t, tv])
