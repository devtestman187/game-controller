extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")
const Start := preload("res://scripts/start.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")


func _start(args: Array, size := Vector2i(1280, 800)) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(args)
	page.results = SpeedResults.new(FakeResults.new())
	await mount(page, size)
	return page


func _key(page: Control, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func test_readable_at_three_sizes() -> void:
	for size: Vector2i in SIZES:
		var page: Control = await _start([], size)
		var r: Dictionary = Readability.check(page, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		check(r.seen >= 3, "texts seen %d" % r.seen)


func test_ok_opens_the_focused_scene_and_back_returns() -> void:
	var page := await _start([])
	eq(page.current, null, "no scene at first")
	await _key(page, KEY_DOWN)
	await _key(page, KEY_ENTER)
	check(page.current != null, "OK opened a scene")
	await _key(page, KEY_ESCAPE)
	eq(page.current, null, "Back closed it")
	await _key(page, KEY_ENTER)
	check(page.current != null, "OK works again after Back")


func test_android_back_request() -> void:
	var page := await _start(["--scene=speed"])
	var quits := [0]
	page.quit_app = func() -> void: quits[0] += 1
	check(page.current != null, "--scene opens at once")
	page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	eq(page.current, null, "Back closed the scene")
	eq(quits[0], 0, "not quit")
	page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	eq(quits[0], 1, "Back on the start page quits")


func test_tap_opens_and_remote_ok_button_is_an_accept() -> void:
	var page := await _start([])
	page.buttons[0].pressed.emit()
	check(page.current != null, "press opened the scene")
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	check(e.is_action_pressed("ui_accept"), "joypad A is ui_accept")


func test_quit_flag_ends_the_app_after_the_scene() -> void:
	for args: Array in [["--scene=speed", "--quit"], ["--scene=speed"]]:
		var page := await _start(args)
		var quits := [0]
		page.quit_app = func() -> void: quits[0] += 1
		page.current.emit_signal("finished")
		eq(quits[0], 1 if args.has("--quit") else 0, "quits for %s" % [args])


func test_unknown_scene_stays_on_start_page() -> void:
	var page := await _start(["--scene=nothing"])
	eq(page.current, null, "no scene")
	eq(page.flags.errors.size(), 1, "logged")


## The start page hands every scene its speed results; the party's page has its own results screen, under another name.
func test_the_speed_results_go_to_the_speed_test_and_not_into_the_partys_results_page() -> void:
	var page := await _start([])
	page.open("party")
	var party_names := page.current.get_property_list().map(func(p: Dictionary) -> String: return p.name)
	check(not party_names.has("results"), "the party's page takes the speed results for a property of its own")
	page.open("speed")
	eq(page.current.get("results"), page.results, "the speed test is handed them")


func test_table_has_the_speed_tests_host_and_join_shape_race_and_rally() -> void:
	var table: Array = Start.SCENES
	eq(table.size(), 5, "entries")
	var want := [["speed", "Speed test"], ["rally", "Speed test: race rules"], ["join", "Host and join"],
		["shape", "Shape Race"], ["race", "Rally"]]
	for i in mini(table.size(), want.size()):
		eq([table[i].name, table[i].title], want[i], "row %d" % i)
