## Shape Race takes its graphics choices from graphics.gd: applied on entering, put back on leaving.
extends "res://tests/case.gd"

const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const Flags := preload("res://scripts/flags.gd")
const Start := preload("res://scripts/start.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
## Every choice away from its default (2x, full size, shadows on, no MetalFX).
const SAVED := '{"msaa": 4, "scale": 0.75, "shadows": false}'


func _page(saved: String) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	var screen := func() -> float: return 120.0
	page.graphics = Graphics.new(FakeFile.new(saved), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	await mount(page, Vector2i(844, 390))
	return page


func _sun(scene: Node) -> DirectionalLight3D:
	return scene.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D


func test_the_saved_choices_hold_in_shape_race_and_are_put_back() -> void:
	var page := await _page(SAVED)
	var view := page.get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.scaling_3d_scale = 0.9
	check(page.open("shape"), "opens")
	await settle()
	eq(view.msaa_3d, Viewport.MSAA_4X, "msaa in Shape Race")
	check(is_equal_approx(view.scaling_3d_scale, 0.75), "scale %s, want 0.75" % view.scaling_3d_scale)
	eq(_sun(page.current).shadow_enabled, false, "shadows off")
	page.close()
	await settle()
	eq(view.msaa_3d, Viewport.MSAA_DISABLED, "msaa put back")
	check(is_equal_approx(view.scaling_3d_scale, 0.9), "scale %s, want 0.9" % view.scaling_3d_scale)


func test_super_resolution_holds_in_shape_race() -> void:
	var page := await _page('{"metalfx": true}')
	page.open("shape")
	await settle()
	var view := page.get_viewport()
	eq(view.scaling_3d_mode, Viewport.SCALING_3D_MODE_METALFX_SPATIAL, "mode")
	# graphics.gd: MetalFX draws from 0.67 of the screen.
	check(is_equal_approx(view.scaling_3d_scale, 0.67), "scale %s, want 0.67" % view.scaling_3d_scale)
	page.close()
	eq(view.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR, "put back")


func test_smoother_motion_holds_in_shape_race() -> void:
	var old_cap := Engine.max_fps
	for pair: Array in [['{"high_fps": true}', 0], ['{"high_fps": false}', 60]]:
		var page := await _page(pair[0])
		Engine.max_fps = 33
		page.open("shape")
		await settle()
		eq(Engine.max_fps, pair[1], "cap with %s" % pair[0])
		page.close()
		eq(Engine.max_fps, 33, "put back")
		unmount()
	Engine.max_fps = old_cap


func test_a_flag_wins_in_shape_race() -> void:
	var scene := ShapeScene.new()
	scene.flags = Flags.parse(["--shadows=0", "--msaa=0"])
	scene.graphics = Graphics.new(FakeFile.new(), func() -> float: return 60.0)
	var view := await mount(scene, Vector2i(844, 390))
	eq(view.msaa_3d, Viewport.MSAA_DISABLED, "msaa")
	eq(_sun(scene).shadow_enabled, false, "shadows")


func test_shadows_are_on_by_default() -> void:
	var scene := ShapeScene.new()
	scene.graphics = Graphics.new(FakeFile.new(), func() -> float: return 60.0)
	await mount(scene, Vector2i(844, 390))
	eq(_sun(scene).shadow_enabled, true, "shadows")
