## The big screen's party race draws with the saved picture settings, and leaving it puts the Host page back.
extends "res://tests/join_page_case.gd"

const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const FakePacer := preload("res://tests/fake_pacer.gd")
const Flags := preload("res://scripts/flags.gd")
const Graphics := preload("res://scripts/graphics.gd")
const PICTURE := '{"high_fps":false,"scale":0.75,"msaa":4,"shadows":%s}'

var _pacer: FakePacer


## A Host page with one phone in. The screen says 120, so the choice "high rate off" holds it to 60.
func _hosting(shadows: bool, args: Array = [], size := Vector2i(1280, 800)) -> void:
	_pacer = FakePacer.new()
	var graphics := Graphics.new(FakeFile.new(PICTURE % ("true" if shadows else "false")),
		func() -> float: return 120.0, Graphics.Kind.COMPUTER, null, _pacer)
	page = (load("res://scenes/join.tscn") as PackedScene).instantiate()
	page.flags = Flags.parse(PackedStringArray(args))
	page.graphics = graphics
	page.bind_address = LOOPBACK
	page.port = 0
	page.addresses = func() -> PackedStringArray: return PackedStringArray([MADE_UP])
	await mount(page, size)
	page.host_button.pressed.emit()
	await settle()
	host = page.host
	host.set_process(false)
	server = host.server
	host.rally.race_file = FakeRaceFile.new()
	player()
	tick(TICK_MS)
	await settle()


func _race() -> void:
	host.rally.start()
	await settle()


## What the page's viewport and the engine show now.
func _picture_now(vp: Viewport) -> Array:
	return [vp.msaa_3d, vp.scaling_3d_mode, vp.scaling_3d_scale, Engine.max_fps, _pacer.wish()]


## Marks of its own on the Host page, so that a restore to a default does not pass.
func _mark(vp: Viewport) -> Array:
	vp.msaa_3d = Viewport.MSAA_2X
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
	vp.scaling_3d_scale = 0.9
	Engine.max_fps = 144
	_pacer.ask("0")
	return _picture_now(vp)


# The file says MSAA 4, scale 0.75 and no high rate: on a 120 screen that is a cap of 60.
func test_the_big_screen_race_uses_the_saved_picture_settings_and_every_way_out_restores_them() -> void:
	var cap := Engine.max_fps
	for way: String in ["back", "card back", "tree"]:
		await _hosting(true)
		var vp := page.get_viewport()
		var before := _mark(vp)
		await _race()
		eq(_picture_now(vp), [Viewport.MSAA_4X, Viewport.SCALING_3D_MODE_BILINEAR, 0.75, 60, "0"],
			"in the race, before " + way)
		if way == "back":
			check(page.go_back(), "Back used")
		elif way == "card back":
			host.rally.hud.back_pressed.emit()
		else:
			page.get_parent().remove_child(page)
		eq(_picture_now(vp), before, "after " + way)
		if way == "tree":
			page.free()
		unmount()
		clients.clear()
	Engine.max_fps = cap


# What a player saved on this PC must not decide what a test sees.
func test_a_page_a_test_opens_never_reads_the_saved_settings_of_this_device() -> void:
	await open_page()
	check(page.graphics.get("_file") is FakeFile, "the page reads the settings file %s" % page.graphics.get("_file"))


# With a pacing host the rate is asked of it, and the engine has no cap of its own.
func test_a_pacing_host_is_asked_for_the_race_rate_and_gets_the_old_wish_back() -> void:
	var cap := Engine.max_fps
	await _hosting(true, ["--host-paces"])
	var vp := page.get_viewport()
	var before := _mark(vp)
	await _race()
	eq([_pacer.wish(), Engine.max_fps], ["60", 0], "asked of the host")
	page.go_back()
	eq(_picture_now(vp), before, "after Back")
	Engine.max_fps = cap


# Nothing in Rally casts a shadow, and a shadowed sun would draw the whole picture's light a second time.
func test_no_light_of_the_big_screen_race_has_shadows_on_whatever_the_saved_choice() -> void:
	for on: bool in [true, false]:
		await _hosting(on)
		await _race()
		var lights := host.rally.view.find_children("*", "Light3D", true, false)
		eq(lights.map(func(light: Light3D) -> bool: return light.shadow_enabled), [false],
			"shadows of the view's lights with the saved choice %s" % on)
		unmount()
		clients.clear()
