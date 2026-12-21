## The budget of the Shape Race picture, measured in a real window (tests/measure_shape.gd).
extends "res://tests/case.gd"

const MAX_DRAWS := 60
const MAX_TRIANGLES := 30000


func test_the_busiest_picture_stays_under_the_draw_and_triangle_limits() -> void:
	var out := []
	var method := RenderingServer.get_current_rendering_method()
	var code := OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"),
		"--rendering-method", method, "--script", "res://tests/measure_shape.gd"], out, true)
	var found := RegEx.create_from_string("MEASURE draws=(\\d+) prims=(\\d+) renderer=(\\w+)").search(
		"\n".join(PackedStringArray(out)))
	eq(code, 0, "window run exit code")
	check(found != null, "window run printed its counts")
	if found == null:
		return
	print(found.get_string(0))
	var draws := found.get_string(1).to_int()
	var prims := found.get_string(2).to_int()
	check(draws <= MAX_DRAWS, "draws %d over %d" % [draws, MAX_DRAWS])
	check(prims <= MAX_TRIANGLES, "triangles %d over %d" % [prims, MAX_TRIANGLES])
	# A run that drew nothing must not pass: 11 pieces are a draw each at least, and the meshes 767 triangles.
	check(draws >= 11, "draws %d: nothing was drawn" % draws)
	check(prims >= 767, "triangles %d: nothing was drawn" % prims)
