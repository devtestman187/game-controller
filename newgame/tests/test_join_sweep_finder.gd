## The sweep's pacing and what it lists, through a socket with no network. The device is 192.168.1.20.
extends "res://tests/case.gd"

const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")
const FakeSocket := preload("res://tests/fake_udp_socket.gd")

var socket := FakeSocket.new()
var own: Array = ["192.168.1.20"]
var finder := SweepFinder.new(socket, _interfaces, 47810)


func _interfaces() -> Array:
	var out: Array = []
	for i in own.size():
		out.append({"name": "wlan%d" % i, "friendly": "wlan%d" % i, "addresses": [own[i]]})
	return out


## Starts and takes the step that opens round 1.
func _start() -> void:
	finder.start()
	finder.step(0)


## Steps of 100 ms.
func _pass(ms: int) -> void:
	@warning_ignore("integer_division")
	for i in ms / 100:
		finder.step(100)


func _found() -> Array[String]:
	var out: Array[String] = []
	for host: FoundHost in finder.hosts():
		out.append(host.address)
	return out


func test_a_step_sends_at_most_32_questions() -> void:
	own = ["192.168.1.20", "10.0.0.5"]
	finder.start()
	var per_step: Array[int] = []
	for i in 17:
		var before := socket.sent.size()
		finder.step(16)
		per_step.append(socket.sent.size() - before)
	# 2 networks of 253 are 506: 15 full steps of 32 and 26 left over.
	var want: Array[int] = []
	want.resize(15)
	want.fill(32)
	want.append_array([26, 0])
	eq(per_step, want, "sends a step")
	eq(socket.sent_packets[0].get_string_from_ascii(), "TPQ1", "the question")
	eq(socket.sent_ports[0], 47810, "the port")


func test_a_new_round_every_1500_ms() -> void:
	_start()
	for i in 7:
		finder.step(0)
	eq(socket.sent.size(), 253, "round 1")
	finder.step(1499)
	eq(socket.sent.size(), 253, "at 1499 ms")
	finder.step(1)
	eq(socket.sent.size(), 285, "at 1500 ms")


func test_a_round_ends_at_a_new_answer_and_a_second_host_is_still_found() -> void:
	socket.answering = ["192.168.1.5", "192.168.1.200"]
	_start()
	finder.step(0)
	eq(_found(), ["192.168.1.5"] as Array[String], "first host")
	finder.step(0)
	eq(socket.sent.size(), 32, "the round is over")
	finder.step(1000)
	eq(socket.sent.slice(32), ["192.168.1.5"] as Array[String], "asked again")
	finder.step(500)
	eq(socket.sent.slice(33).has("192.168.1.5"), false, "round 2 skips it")
	eq(socket.sent.size(), 65, "round 2")
	_pass(1000)
	eq(_found(), ["192.168.1.5", "192.168.1.200"] as Array[String], "both listed")


func test_a_found_host_is_asked_every_second_and_stays_until_silent() -> void:
	socket.answering = ["192.168.1.5"]
	_start()
	_pass(20000)
	eq([_found().size(), finder.searching()], [1, false], "listed after 20 s")
	var before := socket.sent.size()
	_pass(3000)
	eq(socket.sent.slice(before), ["192.168.1.5", "192.168.1.5", "192.168.1.5"] as Array[String], "3 in 3 s")
	socket.answering.clear()
	_pass(3000)
	eq(_found().size(), 1, "still inside 5 s of silence")
	_pass(3000)
	eq(_found().size(), 0, "expired")
	before = socket.sent.size()
	_pass(3000)
	eq(socket.sent.size(), before, "no longer asked")


func test_more_hosts_than_the_list_holds_stay_too_many() -> void:
	for n in range(1, 10):
		socket.answering.append("192.168.1.%d" % n)
	_start()
	_pass(20000)
	eq([_found().size(), finder.overflowed()], [8, true], "9 hosts")


func test_rounds_stop_10_seconds_after_the_start() -> void:
	_start()
	_pass(9900)
	eq(finder.searching(), true, "at 9900 ms")
	_pass(100)
	eq(finder.searching(), false, "at 10000 ms")
	eq(finder.trial.round_ms, [0, 1500, 3000, 4500, 6000, 7500, 9000] as Array[int], "rounds")
	var before := socket.sent.size()
	_pass(5000)
	eq(socket.sent.size(), before, "no more sends")


func test_the_10_seconds_start_at_the_first_send_that_succeeds() -> void:
	socket.send_result = FAILED
	_start()
	_pass(5000)
	# Rounds at 0, 1500, 3000 and 4500 are 4, of 4 sends each.
	eq([socket.sent.size(), finder.searching(), finder.trial.first_send_ms], [16, true, -1], "while failing")
	socket.send_result = OK
	_pass(1000)
	eq(finder.trial.first_send_ms, 6000, "first good send")
	eq(socket.sent.size(), 48, "a full step")
	_pass(9900)
	eq(finder.searching(), true, "at 15900 ms")
	_pass(100)
	eq(finder.searching(), false, "at 16000 ms")
	eq(finder.trial.send_results[FAILED], 16, "failures counted")
	eq(finder.trial.send_results[OK], socket.sent.size() - 16, "successes counted")


func test_a_search_with_no_good_send_ends_after_10_seconds() -> void:
	socket.send_result = FAILED
	_start()
	_pass(9900)
	eq(finder.searching(), true, "at 9900 ms")
	_pass(100)
	eq(finder.searching(), false, "at 10000 ms")
	# Rounds at 0, 1500 ... 9000 are 7, of 4 sends each.
	eq(socket.sent.size(), 28, "tried every 1.5 s")
	_pass(5000)
	eq(socket.sent.size(), 28, "no more sends")
	finder.search_again()
	eq(finder.searching(), true, "a new search has its own 10 s")


func test_a_socket_that_never_opens_ends_the_search_after_10_seconds() -> void:
	socket.open_result = ERR_UNAVAILABLE
	_start()
	_pass(9900)
	eq(finder.searching(), true, "at 9900 ms")
	_pass(100)
	eq(finder.searching(), false, "at 10000 ms")
	eq(socket.opened, 7, "opened again every 1.5 s")


func test_a_send_that_works_after_the_end_does_not_start_the_search_again() -> void:
	socket.send_result = FAILED
	_start()
	_pass(12000)
	socket.send_result = OK
	# A typed number is still asked, which is the one send left.
	finder.join_number = 37
	finder.step(0)
	eq(socket.sent[-1], "192.168.1.37", "asked")
	eq(finder.searching(), false, "still over")


func test_search_again_starts_full_rounds_anew() -> void:
	_start()
	_pass(12000)
	var before := socket.sent.size()
	finder.search_again()
	eq(finder.searching(), true, "searching")
	finder.step(0)
	eq(socket.sent.size(), before + 32, "a round at once")
	_pass(9900)
	eq(finder.searching(), true, "at 9900 ms")
	_pass(100)
	eq(finder.searching(), false, "at 10000 ms")


func test_the_last_good_address_and_join_number_are_asked_first() -> void:
	finder.last_good = "192.168.1.9"
	finder.join_number = 37
	_start()
	eq(socket.sent.slice(0, 3), ["192.168.1.9", "192.168.1.37", "192.168.1.1"] as Array[String], "order")


func test_a_new_join_number_is_asked_at_once() -> void:
	_start()
	_pass(12000)
	var before := socket.sent.size()
	finder.join_number = 37
	finder.step(0)
	eq(socket.sent.slice(before), ["192.168.1.37"] as Array[String], "after the rounds stopped")
	finder.step(0)
	eq(socket.sent.size(), before + 1, "once")


func test_a_new_join_number_goes_ahead_of_a_running_round() -> void:
	_start()
	finder.join_number = 200
	finder.step(0)
	eq(socket.sent[32], "192.168.1.200", "next send")
	eq(socket.sent.size(), 64, "within the step's 32")


func test_stop_closes_the_socket() -> void:
	socket.answering = ["192.168.1.5"]
	_start()
	finder.step(0)
	finder.stop()
	eq([socket.opened, socket.closed, _found().size(), finder.searching()], [1, 1, 0, false], "stopped")
	var before := socket.sent.size()
	_pass(3000)
	eq(socket.sent.size(), before, "silent")
	finder.start()
	finder.step(0)
	eq([socket.opened, socket.sent.size()], [2, before + 32], "started again")


func test_a_socket_that_will_not_open_is_tried_again() -> void:
	socket.open_result = ERR_UNAVAILABLE
	_start()
	_pass(3000)
	eq([socket.opened, socket.sent.size(), finder.searching()], [3, 0, true], "tried each round")
	eq(finder.trial.open_error, ERR_UNAVAILABLE, "noted")
	socket.open_result = OK
	_pass(1500)
	eq(socket.sent.is_empty(), false, "then sends")


func test_a_network_that_appears_later_is_swept() -> void:
	own = []
	_start()
	_pass(5000)
	eq([socket.sent.size(), finder.searching()], [0, true], "no network yet")
	own = ["192.168.1.20"]
	_pass(1500)
	eq(socket.sent.is_empty(), false, "then sends")


func test_an_answer_from_a_public_sender_is_ignored() -> void:
	_start()
	socket.push_answer("203.0.113.5")
	finder.step(0)
	eq(_found(), [] as Array[String], "not listed")
	eq(socket.sent.size(), 64, "the round goes on")
	eq(finder.trial.first_answer_ms, -1, "not counted")


func test_one_step_reads_a_bounded_number_of_packets() -> void:
	_start()
	for i in 40:
		socket.push_answer("203.0.113.5")
	finder.step(0)
	eq(socket.taken, 32, "first step")
	finder.step(0)
	eq(socket.taken, 40, "second step")


func test_the_trial_numbers_say_when_things_happened() -> void:
	finder.step(500)
	# In the first step's 32, so asked at 500 and read on the next step, at 600.
	socket.answering = ["192.168.1.10"]
	_start()
	_pass(200)
	var trial := finder.trial
	eq([trial.start_ms, trial.first_send_ms, trial.first_answer_ms], [500, 500, 600], "times")
	eq([trial.first_answer_round, trial.rounds], [1, 1], "rounds")


func test_the_socket_is_closed_when_the_search_gives_up() -> void:
	_start()
	_pass(9900)
	eq(socket.closed, 0, "open at 9900 ms")
	_pass(100)
	eq(socket.closed, 1, "closed at 10000 ms")
	var sent := socket.sent.size()
	socket.push_answer("192.168.1.5")
	_pass(5000)
	eq([socket.taken, socket.sent.size(), socket.opened, socket.closed], [0, sent, 1, 1], "nothing on its own")
	eq(_found(), [] as Array[String], "nothing listed")
	finder.stop()
	eq(socket.closed, 1, "not closed twice")


func test_a_host_found_earlier_keeps_the_socket_and_can_still_be_joined() -> void:
	socket.answering = ["192.168.1.5"]
	_start()
	_pass(15000)
	eq([socket.closed, finder.searching()], [0, false], "open while a host is listed")
	var hosts := finder.hosts()
	eq(hosts.size(), 1, "listed")
	if hosts.size() == 1:
		eq([hosts[0].address, hosts[0].port], ["192.168.1.5", 47810], "where to join")
	socket.answering.clear()
	# Its 5 s of silence are over.
	_pass(6000)
	eq([_found().size(), socket.closed], [0, 1], "closed once the last host is gone")


func test_try_again_finds_a_host_over_a_second_socket() -> void:
	# Wi-Fi is off: nothing can be sent.
	socket.send_result = FAILED
	_start()
	_pass(11000)
	socket.send_result = OK
	socket.answering = ["192.168.1.5"]
	finder.search_again()
	finder.step(0)
	finder.step(0)
	eq(_found(), ["192.168.1.5"] as Array[String], "found")
	eq([socket.opened, socket.closed, socket.overlaps], [2, 1, 0], "the second socket")


## Long enough for a child to type the code.
func test_a_host_found_by_a_typed_number_stays_listed_while_it_answers() -> void:
	_start()
	_pass(12000)
	socket.answering = ["192.168.1.37"]
	finder.join_number = 37
	finder.step(0)
	eq([socket.opened, socket.closed, socket.sent[-1]], [2, 1, "192.168.1.37"], "a second socket asks")
	_pass(60000)
	eq(_found(), ["192.168.1.37"] as Array[String], "listed 60 s later")
	eq([socket.opened, socket.closed, socket.overlaps], [2, 1, 0], "over the same socket")
	socket.answering.clear()
	# Its last answer is up to 1 s old: still listed after 3.9 s more, gone once 5 s have passed.
	_pass(3900)
	eq([_found().size(), socket.closed], [1, 1], "listed inside its 5 s")
	_pass(1100)
	eq([_found().size(), socket.closed], [0, 2], "gone and closed")
	var sent := socket.sent.size()
	_pass(3000)
	eq([socket.opened, socket.sent.size()], [2, sent], "silent afterwards")


func test_a_number_typed_after_the_end_and_not_answered_closes_after_10_s() -> void:
	_start()
	_pass(12000)
	finder.join_number = 37
	finder.step(0)
	_pass(5000)
	# A second number while that socket is open uses it and has 10 s of its own.
	finder.join_number = 38
	finder.step(0)
	_pass(9900)
	eq([socket.opened, socket.closed], [2, 1], "open 9900 ms after the second number")
	_pass(100)
	eq([socket.opened, socket.closed, socket.overlaps], [2, 2, 0], "closed at 10000 ms")


func test_try_again_while_a_typed_number_is_asked_keeps_to_one_socket() -> void:
	_start()
	_pass(12000)
	finder.join_number = 37
	finder.step(0)
	finder.search_again()
	finder.step(0)
	eq([socket.opened, socket.overlaps], [2, 0], "one socket")
	_pass(9900)
	eq(socket.closed, 1, "open for the whole new search")
	_pass(100)
	eq(socket.closed, 2, "closed at its end")


func test_a_typed_number_with_a_socket_that_will_not_open_is_not_retried() -> void:
	_start()
	_pass(12000)
	socket.open_result = ERR_UNAVAILABLE
	finder.join_number = 37
	_pass(3000)
	eq([socket.opened, finder.trial.open_error], [2, ERR_UNAVAILABLE], "tried once")
