## A phone or tablet left alone on the title saves its battery: after 20 s without a touch 30 pictures a second, all
## back at the next touch or on leaving. Never on a TV, never against "Extra smooth".
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Gate := preload("res://scripts/party/screens/title_gate.gd")
const World := preload("res://scripts/title/title_world.gd")
const FakeWorld := preload("res://tests/title_fake_world.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")

var page: Page
var _cap_before := Engine.max_fps


func unmount() -> void:
	page = null
	super()
	Engine.max_fps = _cap_before


## A 120 Hz screen, so that "Extra smooth" off is 60 pictures a second.
func _open(kind: Page.Kind, finger := true, smooth := false) -> void:
	Gate.default_world = func() -> World: return FakeWorld.new()
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.graphics = Graphics.new(FakeGraphicsFile.new('{"high_fps": %s}' % str(smooth)),
		func() -> float: return 120.0, Graphics.Kind.MOBILE, FakeGpu.new("metal", "mobile", false))
	page.has_touch = func() -> bool: return finger
	await mount(page, Vector2i(844, 390))
	page.set_process(false)
	# The 20 s count from here: the pictures of the mounting took some time of their own.
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	_touch(key)
	# As the app's start page sets it.
	Engine.max_fps = 0 if smooth else 60


func _touch(event: InputEvent) -> void:
	page.get_viewport().push_input(event)


func _events() -> Array[InputEvent]:
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_Y
	button.pressed = true
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0.9
	return [tap, key, button, stick]


func test_after_20_s_without_a_touch_30_pictures() -> void:
	for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG]:
		await _open(kind)
		page.pass_time(19.9)
		eq(Engine.max_fps, 60, "not yet")
		page.pass_time(0.2)
		eq(Engine.max_fps, 30, "saving, kind %d" % kind)
		unmount()


func test_a_touch_key_or_stick_brings_all_back_in_the_same_picture() -> void:
	await _open(Page.Kind.PHONE)
	for event in _events():
		page.pass_time(20.0)
		eq(Engine.max_fps, 30, "saving before " + event.get_class())
		_touch(event)
		eq(Engine.max_fps, 60, "back at " + event.get_class())
		page.pass_time(19.0)
		eq(Engine.max_fps, 60, "the 20 s start over at " + event.get_class())


## More of one push moves no button, but it is somebody's hand on the pad.
func test_a_stick_still_held_is_a_touch_at_every_move() -> void:
	await _open(Page.Kind.PHONE)
	for value: float in [0.9, 0.8, 1.0]:
		page.pass_time(20.0)
		eq(Engine.max_fps, 30, "saving before %s" % value)
		var held := InputEventJoypadMotion.new()
		held.axis = JOY_AXIS_LEFT_X
		held.axis_value = value
		_touch(held)
		eq(Engine.max_fps, 60, "back at %s" % value)


func test_a_stick_that_only_rests_crooked_is_no_touch() -> void:
	await _open(Page.Kind.PHONE)
	page.pass_time(20.0)
	var drift := InputEventJoypadMotion.new()
	drift.axis = JOY_AXIS_LEFT_X
	drift.axis_value = 0.1
	_touch(drift)
	eq(Engine.max_fps, 30, "still saving")


func test_leaving_the_title_brings_all_back() -> void:
	await _open(Page.Kind.BIG)
	page.pass_time(20.0)
	page.title.settings.pressed.emit()
	eq(Engine.max_fps, 60, "under Settings")
	page.pass_time(30.0)
	eq(Engine.max_fps, 60, "no saving under Settings")
	page.go_back()
	page.pass_time(19.0)
	eq(Engine.max_fps, 60, "the 20 s start over on the title")


func test_the_page_leaves_nothing_set_when_it_goes() -> void:
	await _open(Page.Kind.PHONE)
	page.pass_time(20.0)
	page.get_parent().remove_child(page)
	eq(Engine.max_fps, 60, "gone")
	page.queue_free()


func test_a_tv_and_a_computer_without_touch_never_save() -> void:
	for how: Array in [[Page.Kind.TV, false], [Page.Kind.TV, true], [Page.Kind.BIG, false]]:
		await _open(how[0], how[1])
		if how[0] == Page.Kind.TV:
			page.go_back()
			Engine.max_fps = 60
		page.pass_time(100.0)
		eq(Engine.max_fps, 60, "kind %d, touch %s" % how)
		unmount()


func test_extra_smooth_keeps_its_rate() -> void:
	await _open(Page.Kind.PHONE, true, true)
	page.pass_time(20.0)
	eq(Engine.max_fps, 0, "the player asked for every picture")
