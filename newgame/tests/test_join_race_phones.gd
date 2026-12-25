## The host's party race, the phones: what each phone is sent and when. The wait message, the host's link to the phones
## (a phone back, a backed-up link, a takeover on a dropped connection), the repeats and the limit on changes, the
## phase from count to race to done, and the colors. The cars and their steering are in test_join_race_cars.gd.
extends "res://tests/join_race_case.gd"


func _feed(events: Array[HostEvent]) -> void:
	for event in events:
		match event.kind:
			HostEvent.Kind.JOINED:
				race.joined(event.seat, host.player_of(event.connection))
			HostEvent.Kind.GONE:
				race.gone(event.seat)
			HostEvent.Kind.INPUT:
				race.input(event.seat, event.message.x)


func lines_of_join(connection: int) -> Array[HostEvent]:
	host.open(connection, "phone%d" % connection)
	return host.receive(connection, Codec.encode(Message.join_with_code(host.code())).to_utf8_buffer())


# Seat 5 waits; its color is (5 - 1) % 4 = 0.
func test_a_phone_without_a_car_is_told_to_wait() -> void:
	_join([1, 2, 3, 4, 5])
	_picture(10)
	race.start(_short(), SEED)
	_picture(100)
	var want := '{"v":4,"t":"race","phase":"wait","place":1,"of":1,"lap":0,"laps":1,"bolts":0,"color":0}'
	eq(sent.filter(func(e: Array) -> bool: return e[1] == 5)[0][2], want, "seat 5")


# The host rules drop a phone silent for more than SILENCE_MS (4000); until then it is only straight.
func test_the_computer_takes_over_only_when_the_host_drops_the_connection() -> void:
	start()
	for connection: int in [10, 11]:
		host.open(connection, "phone%d" % connection)
		_feed(host.receive(connection, Codec.encode(Message.join_with_code(host.code())).to_utf8_buffer()))
	race.start(_short(), SEED)
	var reference := _reference()
	for i in COUNTDOWN_PICTURES:
		_feed(host.step(100))
		_picture(100)
		reference.run_for(0.1)
	_feed(host.receive(10, Codec.encode(Message.input(1, -1, 0, 0)).to_utf8_buffer()))
	reference.set_input("s1", Steer.Kind.LEFT)
	# The last thing heard from phone 10 was that input; the other phone keeps talking. In picture i the input is
	# i * 100 ms old, so it holds in pictures 0 to 4.
	for i in 40:
		_feed(host.receive(11, Codec.encode(Message.ping(0, true)).to_utf8_buffer()))
		_feed(host.step(100))
		_picture(100)
		reference.set_input("s1", Steer.Kind.LEFT if i < 5 else Steer.Kind.NONE)
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "4000 ms silent: straight, and still the player's")
	_feed(host.step(1))
	now += 1
	race.step(100)
	reference.set_away("s1", true)
	reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "4001 ms: the computer drives")


func test_a_phone_back_by_its_secret_is_the_same_player() -> void:
	start()
	_feed(lines_of_join(10))
	var first := host.player_of(10)
	_feed(host.closed(10))
	host.open(12, "phone12")
	_feed(host.receive(12, Codec.encode(Message.join_with_secret("01".repeat(16))).to_utf8_buffer()))
	eq(host.player_of(12), first, "same player")
	_feed(lines_of_join(13))
	check(host.player_of(13) != first and host.player_of(13) > 0, "a new player has a number of its own")
	eq(host.player_of(99), 0, "no connection")


func test_the_phase_goes_from_count_to_race_to_done() -> void:
	_join([1, 2])
	race.start(_short(), SEED)
	_picture(100)
	var first := _last(1)
	eq([first.get("phase"), first.get("of"), first.get("lap"), first.get("laps"), first.get("bolts"),
		first.get("color")], ["count", 2.0, 1.0, 1.0, 0.0, 0.0], "seat 1 at the start")
	eq(_last(2).get("color"), 1.0, "seat 2's color")
	_picture(100, COUNTDOWN_PICTURES + 2)
	eq(_last(1).get("phase"), "race", "after Go")
	# Both phones gone and back: nobody steers, so the race ends on the computer.
	race.gone(1)
	race.gone(2)
	for i in 3000:
		if race.session.race_over():
			break
		_picture(100)
	eq(race.session.race_over(), true, "all phones gone: the race still ends")
	race.joined(1, 1)
	_picture(100)
	eq(_last(1).get("phase"), "done", "back after the end")
	eq(_last(1).get("place"), float(race.session.place_of("s1")), "its place")


# 2000 ms in pictures of 10 ms with nothing changing: once at once, then every 1000 ms.
func test_an_unchanged_message_is_sent_once_a_second() -> void:
	_join([1])
	_picture(10, 200)
	var times: Array[int] = []
	for message in _to(1):
		times.append(message.at)
	eq(times, [10, 1010] as Array[int], "when seat 1 was told")


# Every picture changes the bolts; in 1000 ms that is a message every 100 ms: 10.
func test_a_changing_message_is_sent_at_most_ten_times_a_second() -> void:
	_join([1, 2])
	race.start(_short(), SEED)
	for i in 100:
		(race.session.sim.cars["s1"] as RallyCar).bolts = i
		_picture(10)
	eq(_to(1).size(), 10, "messages in one second")


func test_a_change_after_a_quiet_spell_goes_at_once() -> void:
	_join([1])
	_picture(10, 50)
	race.start(_short(), SEED)
	_picture(10)
	eq(_to(1).map(func(m: Dictionary) -> Array: return [m.at, m.phase]), [[10, "wait"], [510, "count"]],
		"the change was not held back")


func test_a_backed_up_link_gets_nothing_and_no_stale_queue_after() -> void:
	_join([1, 2])
	race.start(_short(), SEED)
	blocked = [1]
	for i in 100:
		(race.session.sim.cars["s1"] as RallyCar).bolts = i
		_picture(10)
	eq(_to(1).size(), 0, "nothing while backed up")
	check(_to(2).size() > 0, "the other phone is served")
	check(tries <= 10, "tried at most 10 times a second: %d" % tries)
	blocked = []
	(race.session.sim.cars["s1"] as RallyCar).bolts = 250
	_picture(100)
	eq(_to(1).size(), 1, "one message, not the backlog")
	eq(_last(1).get("bolts"), 250.0, "of the race as it is now")


# Refused at the start of the race, free 100 ms later: told then, not at the next repeat a second on.
func test_a_refused_change_is_offered_again_a_tenth_of_a_second_later() -> void:
	_join([1])
	_picture(10, 20)
	race.start(_short(), SEED)
	blocked = [1]
	_picture(10)
	blocked = []
	_picture(100)
	eq(_last(1).get("phase"), "count", "the change arrived")


func test_a_phone_back_is_told_at_once() -> void:
	_join([1])
	_picture(10, 5)
	race.gone(1)
	_picture(10)
	race.joined(1, 1)
	_picture(10)
	eq(_to(1).map(func(m: Dictionary) -> int: return m.at), [10, 70], "told again on return")


func test_back_stops_the_race_and_tells_the_phones_to_wait() -> void:
	_join([1, 2])
	race.start(_short(), SEED)
	_picture(100)
	race.stop()
	_picture(100)
	check(race.session == null, "no session")
	eq([_last(1).get("phase"), _last(2).get("phase")], ["wait", "wait"], "both told")


## The messages take 8 colors, the race still has 4 cars: seats 5 to 8 are given a color among the first four.
func test_a_seat_past_the_fourth_gets_one_of_the_four_race_colors() -> void:
	_join([2, 6])
	_picture(10)
	eq(_first_color_sent(6), 1.0, "seat 6 waiting: (6 - 1) % 4")
	sent.clear()
	race.start(_short(), SEED)
	_picture(100)
	eq([_first_color_sent(2), _first_color_sent(6)], [1.0, 0.0], "seat 2 keeps its own, seat 6 takes the lowest left")


func _first_color_sent(seat: int) -> float:
	var text: String = sent.filter(func(e: Array) -> bool: return e[1] == seat)[0][2]
	var data: Dictionary = JSON.parse_string(text)
	return data["color"]
