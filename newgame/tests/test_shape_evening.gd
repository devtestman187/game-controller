## The evening of the ending: the light and the background come back to the last number, dusk is down for every burst,
## nothing flashes, nothing is added, and the board's lines go and come back.
extends "res://tests/reveal_case.gd"

const Evening := preload("res://scripts/shape/shape_evening.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")

const STEP_S := 0.05
## No flash: the plan's 5 percent of full brightness within 0.1 s.
const MOST_CHANGE := 0.05
const CHANGE_WINDOW_STEPS := 2
## Dark enough that sparks glow: the mockup's dusk board is #2a3677 (0.22) and its sky #1d2657 (0.16).
const MOST_DUSK_SKY := 0.2
const MOST_DUSK_BOARD := 0.35
## How high the sun stands over the flat board: the y of the sun's travel direction (0.45, -1, 0.35), made unit length:
## 1 / sqrt(1 + 0.2025 + 0.1225).
const SUN_ON_BOARD := 0.869
## The board's cream.
const BOARD_COLOR := Color("#fff1d6")


## A view with the house's board and a windmill's reveal that has taken it over.
func _ending(shadows: bool) -> Array:
	var view := View.new(shadows)
	await mount(view, Vector2i(100, 100))
	view.show_puzzle(_puzzle("windmill"))
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle))
	reveal.take_over(view)
	return [view, reveal]


## Everything the evening may change.
func _light_of(view: View) -> Array:
	var env := view.surroundings()
	var sun := view.sun_light()
	return [env.background_color, env.ambient_light_color, env.ambient_light_energy, sun.light_color, sun.light_energy,
		sun.shadow_opacity]


func test_the_day_is_back_to_the_last_number_after_the_ending() -> void:
	for shadows: bool in [true, false]:
		var both := await _ending(shadows)
		var view: View = both[0]
		var reveal: Reveal = both[1]
		var day := _light_of(view)
		var darkest := 1.0
		for i in 141:
			reveal.pose(i * STEP_S)
			darkest = minf(darkest, view.surroundings().background_color.get_luminance())
		check(darkest < MOST_DUSK_SKY, "shadows %s: it got dark: %s" % [shadows, darkest])
		eq(_light_of(view), day, "shadows %s" % shadows)
		unmount()


func test_a_skip_brings_the_day_back_softly() -> void:
	for shadows: bool in [true, false]:
		var both := await _ending(shadows)
		var view: View = both[0]
		var reveal: Reveal = both[1]
		var day := _light_of(view)
		reveal.pose(2.5)
		var dusk := _light_of(view)
		reveal.skip(2.5)
		reveal.pose(2.55)
		var soon := view.surroundings().background_color.get_luminance()
		check(dusk != day and soon < MOST_DUSK_SKY + 0.05, "shadows %s: still dusk just after: %s" % [shadows, soon])
		eq((reveal.fireworks.visible), false, "no fireworks behind the card")
		# Just past 1.6 s after the skip.
		reveal.pose(4.15)
		eq(_light_of(view), day, "shadows %s" % shadows)
		reveal.pose(5.0)
		eq(_light_of(view), day, "and stays")
		unmount()


func test_leaving_half_way_puts_the_day_back_at_once() -> void:
	for shadows: bool in [true, false]:
		for how: String in ["leave", "free"]:
			var both := await _ending(shadows)
			var view: View = both[0]
			var reveal: Reveal = both[1]
			var day := _light_of(view)
			reveal.pose(3.0)
			check(_light_of(view) != day, "%s: dusk first" % how)
			if how == "leave":
				reveal.leave()
			else:
				reveal.get_parent().remove_child(reveal)
			eq(_light_of(view), day, "shadows %s, %s" % [shadows, how])
			unmount()


func test_dusk_is_fully_down_during_every_burst() -> void:
	for n in Fireworks.PLACES.size():
		# A burst's flare: from its opening until 1 s later, when its tint is down to a tenth.
		for i in 21:
			var t := Fireworks.PLACES[n].z + i * 0.05
			eq(Evening.dark_at(t), 1.0, "burst %d at %.2f" % [n, t])
	eq(Evening.dark_at(0.0), 0.0, "day at the start")
	eq(Evening.dark_at(6.0), 0.0, "day at the end")


func test_the_dusk_falls_slowly_enough_for_the_rendered_picture() -> void:
	# Rendered, a fall that took 0.058 of its dark within 0.1 s changed the picture by 5.39 percent of day; the limit is
	# 5 percent, so at most 0.058 * 5 / 5.39 = 0.0538.
	var most := 0.0
	# The fall is over by 2.1 s, when the first burst opens.
	for i in 200:
		most = maxf(most, absf(Evening.dark_at(i * 0.01 + 0.1) - Evening.dark_at(i * 0.01)))
	check(most <= 0.0538, "%.4f of the dusk within 0.1 s" % most)


func _encoded(linear: Color) -> Color:
	return linear.linear_to_srgb()


## How bright the background and the flat board are shown. The other renderers add the sun's and the sky's light and
## then encode; Compatibility with shadows encodes each and adds the two, so "added" is measured that way.
## brightness of a color = 0.2126 r + 0.7152 g + 0.0722 b (get_luminance) of the shown values.
func _shown(view: View, added: bool) -> Vector2:
	var env := view.surroundings()
	var sun := view.sun_light()
	var albedo := BOARD_COLOR.srgb_to_linear()
	var from_sun := albedo * sun.light_color.srgb_to_linear() * (sun.light_energy * SUN_ON_BOARD)
	var from_sky := albedo * env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	var board := _encoded(from_sun) + _encoded(from_sky) if added else _encoded(from_sun + from_sky)
	return Vector2(env.background_color.get_luminance(), minf(board.get_luminance(), 1.0))


## Day sky #cfe8f7 is 0.89 bright and the dusk sky about 0.18: 0.71 to fall in 1.6 s is 0.044 in 0.1 s when even, so
## the fall must be nearly even.
func test_nothing_flashes_and_dusk_is_deep() -> void:
	for added: bool in [false, true]:
		var view := View.new(true)
		await mount(view, Vector2i(100, 100))
		if added:
			# What speed_view gives Compatibility with shadows.
			view.sun_light().light_energy = 0.22
			view.surroundings().ambient_light_energy = 0.27
		for skip_at: float in [-1.0, 1.0, 3.0, 5.0]:
			var evening := Evening.new(view.sun_light(), view.surroundings(), added)
			var seen: Array[Vector2] = []
			var dusk := Vector2.ONE
			for i in 161:
				var t := i * STEP_S
				if skip_at >= 0.0 and is_equal_approx(t, skip_at):
					evening.go_back(t)
				evening.apply(t)
				seen.append(_shown(view, added))
				dusk = dusk.min(seen[i])
			var most := 0.0
			for i in range(CHANGE_WINDOW_STEPS, seen.size()):
				var change := (seen[i] - seen[i - CHANGE_WINDOW_STEPS]).abs()
				most = maxf(most, maxf(change.x, change.y))
			check(most <= MOST_CHANGE, "added %s skip %s: %.4f within 0.1 s" % [added, skip_at, most])
			if skip_at < 0.0:
				check(dusk.x <= MOST_DUSK_SKY and dusk.y <= MOST_DUSK_BOARD, "added %s: dusk %s" % [added, dusk])
			evening.restore()
		unmount()


## The plan: the picture's average brightness changes by at most 5 percent within 0.1 s. Measured in the rendered game:
## by day the average is 86.3 of 100, and one whole step of darkness moves it by up to 74.3 points while dusk falls.
## While the day comes back it is up to 68 points in the darker part and up to 72 in the light part (dark under 0.35),
## where the model's own shades show. So within 0.1 s the dark may change by 0.05 * 86.3 / 74.3 = 0.0581 in the fall,
## and on the way up by 4.315 / 68 = 0.0635, near day by 4.315 / 72 = 0.0599.
func test_the_whole_picture_never_changes_by_five_percent() -> void:
	var most_points := 0.05 * 86.3
	var view := View.new(true)
	await mount(view, Vector2i(100, 100))
	# No skip, and skips while dusk falls, at full dusk and while the day comes back.
	for skip_at: float in [-1.0, 1.0, 3.0, 5.0]:
		var evening := Evening.new(view.sun_light(), view.surroundings(), false)
		var dark: Array[float] = []
		for i in 801:
			var t := i * 0.01
			if skip_at >= 0.0 and i == roundi(skip_at * 100.0):
				evening.go_back(t)
			dark.append(evening.apply(t))
		var fall := 0.0
		var rise := 0.0
		# 10 samples are 0.1 s.
		for i in range(10, dark.size()):
			fall = maxf(fall, (dark[i] - dark[i - 10]) * 74.3)
			var near_day := (dark[i] + dark[i - 10]) / 2.0 < 0.35
			rise = maxf(rise, (dark[i - 10] - dark[i]) * (72.0 if near_day else 68.0))
		check(fall <= most_points, "skip %s: falls by %.3f points within 0.1 s" % [skip_at, fall])
		check(rise <= most_points, "skip %s: rises by %.3f points within 0.1 s" % [skip_at, rise])
		evening.restore()


func test_the_evening_adds_no_node_and_no_light() -> void:
	var both := await _ending(true)
	var view: View = both[0]
	var reveal: Reveal = both[1]
	var nodes := view.find_children("*", "", true, false).size()
	reveal.pose(0.0)
	var counts: Array[float] = [Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]
	for i in 121:
		reveal.pose(i * STEP_S)
	eq(view.find_children("*", "", true, false).size(), nodes, "nodes of the view")
	eq([Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)], Array(counts), "nodes and meshes")


func test_the_windows_light_up_and_the_bursts_tint_with_the_dark() -> void:
	var both := await _ending(true)
	var reveal: Reveal = both[1]
	if reveal.model == null:
		check(false, "a model")
		return
	var paint := reveal.model.material
	reveal.pose(2.5)
	var cloth: float = paint.get_shader_parameter("cloth_light")
	eq(paint.get_shader_parameter("window_light"), 1.0, "windows at dusk")
	check(is_equal_approx(cloth, 0.12), "cloth at dusk: %s" % cloth)
	var tint: Variant = paint.get_shader_parameter("burst_light")
	var lights := PackedVector3Array()
	if tint is PackedVector3Array:
		lights = tint
	check(lights.size() == 3 and lights[0].length() > 0.3, "tint: %s" % tint)
	reveal.pose(6.0)
	eq(paint.get_shader_parameter("window_light"), 0.35, "windows by day")
	eq(paint.get_shader_parameter("cloth_light"), 0.35, "cloth by day")


## The board's line corners lie 0.05 over its plate.
func _line_corners(view: View) -> int:
	var corners: PackedVector3Array = (view.board.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var out := 0
	for corner in corners:
		out += 1 if is_equal_approx(corner.y, 0.05) else 0
	return out


func test_the_boards_lines_go_as_the_rise_begins_and_come_back() -> void:
	var both := await _ending(true)
	var view: View = both[0]
	var reveal: Reveal = both[1]
	var lines := _line_corners(view)
	check(lines > 0, "lines in play")
	reveal.pose(0.5)
	eq(_line_corners(view), lines, "still there while the pieces pop")
	reveal.pose(1.0)
	eq(_line_corners(view), 0, "gone as the rise begins")
	reveal.pose(6.0)
	eq(_line_corners(view), 0, "gone at the end")
	reveal.leave()
	eq(_line_corners(view), lines, "back for the next round")
	eq(view.board.get_child_count(), 0, "no second mesh")


func test_a_new_puzzle_has_its_lines() -> void:
	var view := View.new(true)
	await mount(view, Vector2i(100, 100))
	view.show_puzzle(_puzzle("windmill"))
	var lines := _line_corners(view)
	view.show_lines(false)
	eq(_line_corners(view), 0, "left out")
	view.show_puzzle(_puzzle("windmill"))
	eq(_line_corners(view), lines, "the next round's")
