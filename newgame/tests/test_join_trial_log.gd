## The trial log: what each line holds, when it comes out, that only --trial turns it on and that no line holds an
## address. The device is 192.168.1.20 and the socket has no network.
extends "res://tests/join_player_case.gd"

const TrialLog := preload("res://scripts/join/trial_log.gd")
const Flags := preload("res://scripts/flags.gd")
const Answerer := preload("res://scripts/join/host_answerer.gd")
const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const FakeFinder := preload("res://scripts/join/fake_finder.gd")
const FakeSocket := preload("res://tests/fake_udp_socket.gd")


## What was really printed.
class Printed extends Logger:
	var lines: Array[String] = []

	func _log_message(message: String, _error: bool) -> void:
		if message.begins_with("FIND"):
			lines.append(message.strip_edges())


var printed := Printed.new()
var socket := FakeSocket.new()
var trial_log := TrialLog.new()


func _interfaces() -> Array:
	return [{"name": "wlan0", "friendly": "wlan0", "addresses": ["192.168.1.20"]}]


## A sweep started with the log watching it.
func _sweep() -> SweepFinder:
	var finder := SweepFinder.new(socket, _interfaces, 47810)
	trial_log.on = true
	OS.add_logger(printed)
	finder.start()
	trial_log.begin(finder)
	return finder


## Pictures of the page's order: the finder steps, then the log looks.
func _pictures(finder: SweepFinder, count: int, delta_ms: int) -> void:
	for i in count:
		finder.step(delta_ms)
		trial_log.watch(finder)


func _phone_line(rest: String) -> String:
	return "FIND device=Computer os=%s %s" % [OS.get_name(), rest]


func _no_address() -> void:
	var dotted := RegEx.create_from_string("\\d+\\.\\d+\\.\\d+|[0-9a-fA-F]*:[0-9a-fA-F]*:")
	for line in printed.lines:
		check(dotted.search(line) == null, "no address in: " + line)


func unmount() -> void:
	OS.remove_logger(printed)
	super()


func test_the_line_of_a_try_that_found_a_host() -> void:
	socket.answering = ["192.168.1.9"]
	var finder := SweepFinder.new(socket, _interfaces, 47810)
	finder.last_good = "192.168.1.9"
	finder.join_number = 37
	trial_log.on = true
	OS.add_logger(printed)
	finder.start()
	trial_log.begin(finder)
	# A step of 32 sends at 0; the answer is read at 100.
	_pictures(finder, 1, 0)
	_pictures(finder, 2, 100)
	trial_log.end_try(finder)
	trial_log.end_try(finder)
	eq(printed.lines, [_phone_line("first=no wifi_just_on=unknown start_ms=0 rounds=1 round_ms=0 first_send_ms=0 "
		+ "first_answer_ms=100 first_answer_round=1 hosts=1 sends=0:32 open_error=0")] as Array[String], "one line")
	_no_address()


func test_failed_sends_are_counted_by_their_error() -> void:
	socket.send_result = FAILED
	var finder := _sweep()
	# Rounds at 0 and 1500, of 4 sends each; FAILED is 1.
	_pictures(finder, 1, 0)
	_pictures(finder, 1, 1500)
	trial_log.end_try(finder)
	eq(printed.lines, [_phone_line("first=yes wifi_just_on=unknown start_ms=0 rounds=2 round_ms=0,1500 "
		+ "first_send_ms=-1 first_answer_ms=-1 first_answer_round=-1 hosts=0 sends=1:8 open_error=0")]
		as Array[String], "failures")


func test_a_socket_that_will_not_open_is_in_the_line() -> void:
	socket.open_result = ERR_UNAVAILABLE
	var finder := _sweep()
	_pictures(finder, 1, 0)
	trial_log.end_try(finder)
	# ERR_UNAVAILABLE is 2.
	eq(printed.lines, [_phone_line("first=yes wifi_just_on=unknown start_ms=0 rounds=1 round_ms=0 first_send_ms=-1 "
		+ "first_answer_ms=-1 first_answer_round=-1 hosts=0 sends=none open_error=2")] as Array[String], "open")


func test_the_line_comes_when_the_search_ends_and_the_next_search_is_a_new_try() -> void:
	socket.send_result = FAILED
	var finder := _sweep()
	_pictures(finder, 1, 0)
	socket.send_result = OK
	# The first good send is at 1500, so the search ends at 11500.
	_pictures(finder, 114, 100)
	eq(printed.lines.size(), 0, "still searching at 11400 ms")
	_pictures(finder, 1, 100)
	eq(printed.lines.size(), 1, "ended at 11500 ms")
	_pictures(finder, 20, 100)
	trial_log.end_try(finder)
	eq(printed.lines.size(), 1, "once a try")
	finder.search_again()
	trial_log.begin(finder)
	_pictures(finder, 1, 0)
	trial_log.end_try(finder)
	eq(printed.lines.size(), 2, "a second try")
	if printed.lines.size() == 2:
		# 11500 and 20 steps of 100.
		check(printed.lines[1].contains(" start_ms=13500 rounds=1 round_ms=13500 first_send_ms=13500 "),
			"its own numbers: " + printed.lines[1])
		check(printed.lines[1].contains(" sends=0:32 "), "its own sends: " + printed.lines[1])


func test_the_host_line_comes_at_most_every_10_seconds_while_the_numbers_change() -> void:
	var answerer := Answerer.new()
	trial_log.on = true
	OS.add_logger(printed)
	trial_log.host(answerer, 0)
	eq(printed.lines.size(), 0, "nothing heard yet")
	var question := "TPQ1".to_ascii_buffer()
	answerer.answer_for(question, "192.168.1.5", 100)
	answerer.answers_sent = 1
	trial_log.host(answerer, 100)
	answerer.answer_for(question, "192.168.1.6", 5000)
	answerer.answers_held = 3
	trial_log.host(answerer, 10099)
	eq(printed.lines, ["FIND-HOST ms=100 heard=1 sent=1 held=0"] as Array[String], "not yet 10 s")
	trial_log.host(answerer, 10100)
	trial_log.host(answerer, 30000)
	trial_log.host_closed(answerer, 30100)
	eq(printed.lines, ["FIND-HOST ms=100 heard=1 sent=1 held=0", "FIND-HOST ms=10100 heard=2 sent=1 held=3",
		"FIND-HOST ms=30100 heard=2 sent=1 held=3"] as Array[String], "changes, then close")
	_no_address()


func test_an_off_log_prints_nothing() -> void:
	var finder := SweepFinder.new(socket, _interfaces, 47810)
	OS.add_logger(printed)
	finder.start()
	trial_log.begin(finder)
	_pictures(finder, 2, 100)
	trial_log.end_try(finder)
	trial_log.host(Answerer.new(), 0)
	trial_log.host_closed(Answerer.new(), 0)
	eq(printed.lines.size(), 0, "off by default")


## The Join page over a sweep that a host at 192.168.1.9 answers.
func _open_sweeping(args: Array) -> void:
	socket.answering = ["192.168.1.9"]
	OS.add_logger(printed)
	await open_finding(1, Vector2i(1280, 800), null, func(page_: JoinPage) -> void:
		page_.flags = Flags.parse(PackedStringArray(args))
		page_.last_host.write("192.168.1.9")
		page_.make_finder = func(_own: Callable) -> SweepFinder:
			return SweepFinder.new(socket, _interfaces, 47810))


func _leave() -> void:
	scene.get_parent().remove_child(scene)
	joiner = null
	scene.free()


func test_leaving_the_join_page_prints_its_try_without_addresses() -> void:
	await _open_sweeping(["--trial"])
	for i in 3:
		joiner.picture(100)
	eq(printed.lines.size(), 0, "searching")
	_leave()
	eq(printed.lines.size(), 1, "on leaving")
	if printed.lines.size() == 1:
		check(printed.lines[0].begins_with("FIND device="), "the phone's line: " + printed.lines[0])
		check(printed.lines[0].contains(" first=no "), "a host is saved: " + printed.lines[0])
		check(printed.lines[0].contains(" hosts=1 "), "found: " + printed.lines[0])
	_no_address()


func test_the_join_page_without_the_flag_prints_nothing() -> void:
	await _open_sweeping([])
	for i in 3:
		joiner.picture(100)
	_leave()
	eq(printed.lines.size(), 0, "no flag")


func test_try_again_on_the_page_ends_one_try_and_starts_the_next() -> void:
	await _open_sweeping(["--trial"])
	joiner.picture(100)
	joiner.found_view.again_button.pressed.emit()
	eq(printed.lines.size(), 1, "the first try")
	joiner.picture(100)
	_leave()
	eq(printed.lines.size(), 2, "the second on leaving")


func test_joining_a_host_prints_the_try_once() -> void:
	start()
	OS.add_logger(printed)
	await open_finding(1, Vector2i(1280, 800), null, func(page_: JoinPage) -> void:
		page_.flags = Flags.parse(PackedStringArray(["--trial"])))
	(joiner.finder as FakeFinder).say({"address": LOOPBACK, "port": server.port(), "name": "TV"})
	joiner.picture(100)
	joiner.found_view.code.text = server.code()
	joiner.found_view.join_button.pressed.emit()
	eq(printed.lines.size(), 1, "when the host is joined")
	check(is_state(JoinClient.State.PLAYING), "seated: state %d" % joiner.client.state())
	_leave()
	eq(printed.lines.size(), 1, "leaving the game adds no try")
	_no_address()


func test_the_host_page_prints_its_counts_and_again_on_close() -> void:
	OS.add_logger(printed)
	await open_page()
	page.flags = Flags.parse(PackedStringArray(["--trial"]))
	page.host_button.pressed.emit()
	await settle()
	host = page.host
	host.set_process(false)
	server = host.server
	server.answerer.answer_for("TPQ1".to_ascii_buffer(), "192.168.1.5", 0)
	host.picture(100)
	eq(printed.lines.size(), 1, "heard one")
	server = null
	page.get_parent().remove_child(page)
	page.free()
	eq(printed.lines.size(), 2, "on close")
	for line in printed.lines:
		check(line.begins_with("FIND-HOST ms="), "the host's line: " + line)
		check(line.ends_with(" heard=1 sent=0 held=0"), "counts: " + line)
	_no_address()
