## The pages as they run inside the phone app: the app's feed flags, the safe area (notch and home bar) and Back by
## touch.
extends "res://tests/case.gd"

const Flags := preload("res://scripts/flags.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Start := preload("res://scripts/start.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const PHONE := Vector2i(844, 390)
## A landscape phone's safe area at 844x390: 47 px at each side, 21 px at the bottom (390 - 21 = 369).
const SAFE := Rect2(47, 0, 750, 369)
const FEED: Array[String] = ["--feed-port=0", "--feed-token=trial"]


func _start(args: Array, safe: Rect2 = SAFE) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(args)
	page.set("safe", safe)
	page.results = SpeedResults.new(FakeResults.new())
	await mount(page, PHONE)
	return page


func test_the_feed_flags_are_ignored_without_an_error() -> void:
	var f := Flags.parse(PackedStringArray(FEED))
	eq(f.errors.size(), 0, "errors")
	eq(f.get("embedded"), true, "embedded")
	eq(Flags.parse(PackedStringArray([])).get("embedded"), false, "on its own")


func test_back_on_the_start_page_never_quits_inside_the_app() -> void:
	var page := await _start(FEED)
	var quits := [0]
	page.quit_app = func() -> void: quits[0] += 1
	page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	eq(quits[0], 0, "quits")


func test_safe_area_in_screen_px_becomes_viewport_px() -> void:
	# iPhone 13: 2532x1170 screen px, 141 at each side and 63 at the bottom: 2532-282=2250, 1170-63=1107.
	var full := Rect2(0, 0, 2532, 1170)
	var safe := Rect2(141, 0, 2250, 1107)
	eq(SafeArea.within(Vector2(2532, 1170), safe, full), safe, "same size")
	# A third of that size: 47, 750, 369.
	eq(SafeArea.within(Vector2(844, 390), safe, full), SAFE, "scaled")
	# A window inside the safe area loses nothing.
	eq(SafeArea.within(Vector2(800, 600), Rect2(0, 0, 1920, 1040), Rect2(100, 50, 800, 600)),
		Rect2(0, 0, 800, 600), "window inside")
	# No overlap or an empty safe area is no information.
	eq(SafeArea.within(Vector2(800, 600), Rect2(), full), Rect2(0, 0, 800, 600), "empty")


func test_the_start_page_keeps_inside_the_safe_area() -> void:
	# A deep inset on every side, so a layout from the whole screen cannot fit.
	for safe: Rect2 in [SAFE, Rect2(120, 40, 600, 300)]:
		var page := await _start([], safe)
		var shown: Array[Control] = []
		for node: Control in page.find_children("*", "Label", false, false):
			shown.append(node)
		shown.append_array(page.buttons)
		eq(shown.size(), 6, "title, hint and four buttons")
		for c in shown:
			check(safe.encloses(c.get_global_rect()), "%s %s outside %s" % [c.name, c.get_global_rect(), safe])
		for b in page.buttons:
			check(b.size.y >= 48.0, "button %.1f px high" % b.size.y)
		unmount()


func test_the_final_numbers_and_back_keep_inside_the_safe_area() -> void:
	var page := await _start(["--scene=speed", "--seconds=2"])
	var scene := page.current
	scene.set_process(false)
	check(scene.find_child("Back_touch", true, false) == null, "no Back button while running")
	scene.call("advance", 2.1)
	await settle()
	var panel := scene.find_child("SpeedPanel", true, false)
	var back := scene.find_child("Back_touch", true, false) as Button
	check(back != null, "Back button in the end panel")
	for row: Control in panel.get_children():
		check(SAFE.encloses(row.get_global_rect()), "%s %s outside %s" % [row.name, row.get_global_rect(), SAFE])
		if back != null:
			check(not row.get_global_rect().intersects(back.get_global_rect()), "Back covers %s" % row.name)
	if back == null:
		return
	check(SAFE.encloses(back.get_global_rect()), "Back %s outside" % back.get_global_rect())
	check(back.size.y >= 48.0, "Back %.1f px high" % back.size.y)
	back.pressed.emit()
	eq(page.current, null, "Back closed the scene")
