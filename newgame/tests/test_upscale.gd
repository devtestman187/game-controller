## MetalFX Spatial: offered only on Metal, outside Compatibility, on a device that has it; drawn at 0.67; shown in the
## speed lines as "asked", since no script can tell whether it really runs.
extends "res://tests/case.gd"

const Flags := preload("res://scripts/flags.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const Speed := preload("res://scripts/speed.gd")
const Start := preload("res://scripts/start.gd")
const Readability := preload("res://tests/readability.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const PHONE_SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440)]


func _graphics(file: FakeFile = null, gpu: FakeGpu = null, args: Array = [], hz: float = 120.0) -> Graphics:
	var g := Graphics.new(file if file != null else FakeFile.new(), func() -> float: return hz,
		Graphics.Kind.MOBILE, gpu if gpu != null else FakeGpu.new())
	g.use_flags(Flags.parse(PackedStringArray(args)))
	return g


func _scene(graphics: Graphics) -> Speed:
	var scene: Speed = (load("res://scenes/speed.tscn") as PackedScene).instantiate()
	scene.set("flags", Flags.parse(PackedStringArray(["--seconds=2"])))
	scene.set("graphics", graphics)
	await mount(scene, Vector2i(1280, 800))
	scene.set_process(false)
	return scene


func _page(gpu: FakeGpu, size := Vector2i(844, 390), extra_row := false, hz := 120.0) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	page.graphics = _graphics(null, gpu, [], hz)
	page.results = SpeedResults.new(FakeResults.new())
	if extra_row:
		page.scenes.append({"name": "extra", "title": "One more scene", "path": "res://scenes/speed.tscn"})
	await mount(page, size)
	return page


## The text on the toggle, "" when there is none or it is hidden.
func _shown(page: Start) -> String:
	return page.upscale.text if page.upscale != null and page.upscale.visible else ""


func _key(page: Control, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _focused(page: Control) -> String:
	var owner := page.get_viewport().gui_get_focus_owner()
	return str(owner.name) if owner != null else "(none)"


func test_offered_only_on_metal_outside_compatibility_where_the_device_has_it() -> void:
	for row: Array in [["metal", "mobile", true, true], ["metal", "forward_plus", true, true],
			["metal", "gl_compatibility", true, false], ["vulkan", "mobile", true, false],
			["opengl3", "gl_compatibility", false, false], ["metal", "mobile", false, false]]:
		eq(_graphics(null, FakeGpu.new(row[0], row[1], row[2])).offers_upscale(), row[3], str(row.slice(0, 3)))


func test_off_at_first_and_on_draws_at_067_and_is_saved() -> void:
	var file := FakeFile.new()
	var g := _graphics(file)
	eq([g.upscaling(), g.drawing_scale()], [false, 1.0], "at first")
	g.set_upscaling(true)
	eq([g.upscaling(), g.drawing_scale()], [true, 0.67], "on")
	eq(_graphics(file).upscaling(), true, "read back")
	_graphics(file).set_upscaling(false)
	eq([_graphics(file).upscaling(), _graphics(file).drawing_scale()], [false, 1.0], "off again")


func test_where_it_is_not_offered_the_saved_choice_is_ignored() -> void:
	var file := FakeFile.new('{"metalfx": true, "scale": 0.75}')
	var g := _graphics(file, FakeGpu.new("vulkan"))
	eq([g.upscaling(), g.drawing_scale()], [false, 0.75], "another driver")
	eq([_graphics(file).upscaling(), _graphics(file).drawing_scale()], [true, 0.67], "on Metal")


func test_the_scale_flag_wins_over_067() -> void:
	var g := _graphics(FakeFile.new('{"metalfx": true}'), null, ["--scale=0.5"])
	eq([g.upscaling(), g.drawing_scale()], [true, 0.5], "flag")


func test_the_scene_asks_for_metalfx_and_puts_it_back() -> void:
	var scene := await _scene(_graphics(FakeFile.new('{"metalfx": true}')))
	var viewport := scene.get_viewport()
	eq(viewport.scaling_3d_mode, Viewport.SCALING_3D_MODE_METALFX_SPATIAL, "mode")
	check(is_equal_approx(viewport.scaling_3d_scale, 0.67), "scale %f" % viewport.scaling_3d_scale)
	scene.get_parent().remove_child(scene)
	eq(viewport.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR, "mode put back")
	eq(viewport.scaling_3d_scale, 1.0, "scale put back")
	scene.free()


func test_the_line_and_the_panel_name_the_upscale_and_the_size_drawn() -> void:
	# 1280 x 800 at 0.67 is 857.6 x 536; the engine drops the fraction.
	for row: Array in [
			['{"metalfx": true}', " upscale=metalfx_spatial_asked drawn=857x536",
				"upscale MetalFX Spatial (asked), drawn 857x536"],
			["", " upscale=none drawn=1280x800", "upscale none, drawn 1280x800"]]:
		var scene := await _scene(_graphics(FakeFile.new(row[0])))
		scene.advance(2.1)
		check(scene.final_line.contains(row[1]), "'%s' missing: %s" % [row[1], scene.final_line])
		var texts: Array[String] = []
		for label: Node in scene.hud.find_child("SpeedPanel", true, false).get_children():
			texts.append((label as Label).text)
		check(texts.has(row[2]), "'%s' missing in %s" % [row[2], texts])
		unmount()


## The three things offers_upscale() asks, so a device that hides the toggle says which one it lacks.
func test_the_line_and_the_panel_say_what_the_device_offers() -> void:
	for row: Array in [
			[["metal", "mobile", false], " metalfx_driver=metal metalfx_method=mobile metalfx_feature=0",
				"MetalFX: metal, mobile, feature no"],
			[["vulkan", "forward_plus", true], " metalfx_driver=vulkan metalfx_method=forward_plus metalfx_feature=1",
				"MetalFX: vulkan, forward_plus, feature yes"]]:
		var gpu: Array = row[0]
		var scene := await _scene(_graphics(null, FakeGpu.new(gpu[0], gpu[1], gpu[2])))
		scene.advance(2.1)
		check(scene.final_line.contains(row[1]), "'%s' missing: %s" % [row[1], scene.final_line])
		var texts: Array[String] = []
		for label: Node in scene.hud.find_child("SpeedPanel", true, false).get_children():
			texts.append((label as Label).text)
		check(texts.has(row[2]), "'%s' missing in %s" % [row[2], texts])
		unmount()


func test_the_toggle_is_hidden_where_not_offered() -> void:
	var page := await _page(FakeGpu.new("opengl3", "gl_compatibility", false))
	check(page.upscale != null and not page.upscale.visible, "a hidden toggle")


func test_the_toggle_switches_saves_and_hides_behind_a_scene() -> void:
	var page := await _page(FakeGpu.new())
	eq(_shown(page), "Sharper picture: Off", "at first")
	if page.upscale == null:
		return
	page.upscale.pressed.emit()
	eq(_shown(page), "Sharper picture: On", "pressed")
	eq(page.graphics.upscaling(), true, "chosen")
	page.open("speed")
	eq(_shown(page), "", "not over the scene")
	page.close()
	eq(_shown(page), "Sharper picture: On", "back")


func test_keys_reach_both_toggles_in_order() -> void:
	var page := await _page(FakeGpu.new())
	for step: Array in [[KEY_DOWN, "Pick_join"], [KEY_DOWN, "Pick_race"], [KEY_DOWN, "Motion"],
			[KEY_RIGHT, "Upscale"], [KEY_UP, "Pick_race"], [KEY_DOWN, "Motion"], [KEY_RIGHT, "Upscale"],
			[KEY_LEFT, "Motion"], [KEY_TAB, "Upscale"], [KEY_TAB, "BackToTitle"],
			[KEY_TAB, "Pick_speed"]]:
		await _key(page, step[0])
		eq(_focused(page), step[1], "after " + OS.get_keycode_string(step[0]))


func test_the_upscale_toggle_alone_is_reached_on_a_60_screen() -> void:
	var page := await _page(FakeGpu.new(), Vector2i(844, 390), false, 60.0)
	await _key(page, KEY_DOWN)
	await _key(page, KEY_DOWN)
	await _key(page, KEY_DOWN)
	eq(_focused(page), "Upscale", "three downs")


func test_both_toggles_fit_and_read_on_a_phone() -> void:
	for extra: bool in [false, true]:
		for size: Vector2i in PHONE_SIZES:
			var page := await _page(FakeGpu.new(), size, extra)
			var what := "%s extra=%s" % [size, extra]
			if _shown(page) == "":
				check(false, "no toggle at " + what)
				unmount()
				continue
			var r: Dictionary = Readability.check(page, Vector2(size))
			eq(r.faults, [] as Array[String], "faults at " + what)
			var all: Array[Control] = []
			all.append_array(page.buttons)
			all.append_array([page.motion, page.upscale])
			for target: Control in all:
				check(target.size.y >= 48.0, "%s %.1f px high at %s" % [target.name, target.size.y, what])
			all.append(page.find_child("Hint", false, false) as Control)
			all.append(page.find_child("Title", false, false) as Control)
			for i in all.size():
				for j in range(i + 1, all.size()):
					check(not all[i].get_global_rect().intersects(all[j].get_global_rect()),
						"%s runs into %s at %s" % [all[i].name, all[j].name, what])
			unmount()
