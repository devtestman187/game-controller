## A search's summary in "Last results": its own dated entry, short rows that fit a phone, four of them kept beside
## four speed results, and no address, join number or code in anything written, printed or shown. The address, join
## number and code are made up, and the sweep runs over a socket with no network.
extends "res://tests/case.gd"

const Start := preload("res://scripts/start.gd")
const JoinPage := preload("res://scripts/join/join_page.gd")
const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const SearchResult := preload("res://scripts/join/search_result.gd")
const SpeedResult := preload("res://scripts/speed_result.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const FakeSocket := preload("res://tests/fake_udp_socket.gd")

const OWN := "10.231.77.20"
const HOST_ADDRESS := "10.231.77.237"
const JOIN_NUMBER := 237
const CODE := "8642"
const AT := "2026-12-22 14:05"


## What was really printed.
class Printed extends Logger:
	var lines: Array[String] = []

	func _log_message(message: String, _error: bool) -> void:
		if message.begins_with("FIND"):
			lines.append(message.strip_edges())


var socket := FakeSocket.new()
var file := FakeResults.new()
var printed := Printed.new()


var _logging := false


func unmount() -> void:
	if _logging:
		OS.remove_logger(printed)
		_logging = false
	super()


func _interfaces() -> Array:
	return [{"name": "wlan0", "friendly": "wlan0", "addresses": [OWN]}]


## The start page with its Join scene's search running: one host answers, asked first by its join number.
func _searching(size := Vector2i(956, 440)) -> Start:
	OS.add_logger(printed)
	_logging = true
	socket.answering = [HOST_ADDRESS]
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	page.results = SpeedResults.new(file)
	await mount(page, size)
	page.open("join")
	var scene: JoinPage = page.current
	scene.clock = func() -> String: return AT
	scene.make_finder = func(_own: Callable) -> SweepFinder:
		var finder := SweepFinder.new(socket, _interfaces, 47810)
		finder.join_number = JOIN_NUMBER
		return finder
	scene.join_button.pressed.emit()
	scene.player.set_process(false)
	for i in 3:
		scene.player.picture(100)
	scene.player.found_view.code.text = CODE
	return page


func _texts(page: Start) -> Array[String]:
	var texts: Array[String] = []
	var panel := page.current.find_child("SpeedPanel", true, false)
	for label: Node in panel.get_children() if panel != null else ([] as Array[Node]):
		texts.append((label as Label).text)
	return texts


func _speed(name: String) -> SpeedResult:
	var r := SpeedResult.new()
	r.title = "Speed test"
	r.at = AT
	r.rows = [name]
	return r


func test_a_search_is_its_own_dated_entry_under_last_results() -> void:
	var page := await _searching()
	page.go_back()
	var last := page.find_child("LastResults", false, false) as Button
	check(last.visible, "Last results is offered")
	var kept := SpeedResults.new(file).list()
	eq(kept.size(), 1, "one entry")
	if kept.size() != 1:
		return
	eq([kept[0].search, kept[0].title, kept[0].at], [true, "Host and join", AT], "what it is")
	eq(printed.lines.size(), 1, "printed once, with no flag")
	last.pressed.emit()
	await settle()
	var texts := _texts(page)
	eq(texts.slice(0, 1), ["Host and join, " + AT] as Array[String], "the first row, no speed toggles")
	check(" ".join(texts).contains("hosts=1"), "the summary: %s" % [texts])


func test_nothing_written_printed_or_shown_holds_an_address_join_number_or_code() -> void:
	var page := await _searching()
	check(socket.sent.has(HOST_ADDRESS), "the host was asked")
	page.go_back()
	(page.find_child("LastResults", false, false) as Button).pressed.emit()
	await settle()
	var seen: Array[String] = [file.text, "\n".join(printed.lines), "\n".join(_texts(page))]
	var dotted := RegEx.create_from_string("\\d+\\.\\d+\\.\\d+|[0-9a-fA-F]*:[0-9a-fA-F]*:")
	for i in seen.size():
		var where: String = ["written", "printed", "shown"][i]
		check(seen[i].contains("hosts=1"), "the summary is " + where)
		# The time of day is the one colon pair there may be, and it has a single colon.
		check(dotted.search(seen[i]) == null, "an address is " + where + ": " + seen[i])
		check(not seen[i].contains(str(JOIN_NUMBER)), "the join number is " + where + ": " + seen[i])
		check(not seen[i].contains(CODE), "the code is " + where + ": " + seen[i])


func test_the_line_is_cut_into_rows_of_at_most_32_characters() -> void:
	var line := ("FIND device=Computer os=iOS first=yes wifi_just_on=unknown start_ms=0 rounds=1 round_ms=0 "
		+ "first_send_ms=0 first_answer_ms=100 first_answer_round=1 hosts=1 sends=0:32 open_error=0")
	eq(SearchResult.of(line, AT).rows, ["device=Computer os=iOS first=yes", "wifi_just_on=unknown start_ms=0",
		"rounds=1 round_ms=0", "first_send_ms=0", "first_answer_ms=100", "first_answer_round=1 hosts=1",
		"sends=0:32 open_error=0"] as Array[String], "rows")


func test_a_long_list_of_rounds_goes_on_in_the_next_row() -> void:
	var line := "FIND round_ms=10000,11500,13000,14500,16000,17500,19000,20500 hosts=0"
	# "round_ms=" and 3 numbers with their commas are 27 characters; a 4th would make 33.
	eq(SearchResult.of(line, AT).rows, ["round_ms=10000,11500,13000,", "14500,16000,17500,19000,20500",
		"hosts=0"] as Array[String], "rows")


## A search of 20 s that found nothing, the longest there is.
func _longest_line() -> String:
	var rounds := ",".join(range(100000, 121000, 1500).map(func(n: int) -> String: return str(n)))
	return ("FIND device=Computer os=Android first=yes wifi_just_on=unknown start_ms=100000 rounds=14 round_ms=%s "
		+ "first_send_ms=109999 first_answer_ms=-1 first_answer_round=-1 hosts=0 sends=0:999999,1:999999 "
		+ "open_error=0") % rounds


func test_the_longest_entry_fits_the_screen_beside_the_buttons() -> void:
	for size: Vector2i in [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800)]:
		file.text = ""
		var store := SpeedResults.new(file)
		store.add(_speed("older"))
		store.add(SearchResult.of(_longest_line(), AT))
		var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
		page.args = PackedStringArray()
		page.results = store
		await mount(page, size)
		(page.find_child("LastResults", false, false) as Button).pressed.emit()
		await settle()
		var panel := page.current.find_child("SpeedPanel", true, false)
		check(panel.get_child_count() > 5, "rows at %s" % size)
		var back := (page.current.find_child("Back_touch", true, false) as Button).get_global_rect()
		var older := (page.current.find_child("Older", true, false) as Button).get_global_rect()
		for label: Label in panel.get_children():
			var rect := Rect2(label.global_position, label.get_minimum_size())
			check(Rect2(Vector2.ZERO, size).encloses(rect), "'%s' leaves the screen at %s" % [label.text, size])
			check(not rect.intersects(back) and not rect.intersects(older),
				"'%s' runs under a button at %s" % [label.text, size])
		unmount()


func test_many_searches_do_not_push_out_speed_results() -> void:
	var store := SpeedResults.new(file)
	for name: String in ["a", "b", "c", "d", "e"]:
		store.add(_speed(name))
	for i in 6:
		store.add(SearchResult.of("FIND hosts=%d" % i, AT))
	var rows: Array[String] = []
	for r in SpeedResults.new(file).list():
		rows.append(r.rows[0] if not r.rows.is_empty() else "(none)")
	eq(rows, ["hosts=5", "hosts=4", "hosts=3", "hosts=2", "e", "d", "c", "b"] as Array[String], "4 of each")
