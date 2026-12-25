## The host's party race: who gets a car, what each car is told, who drives it, and what each phone is sent. The cars
## are compared with a RaceSession the test drives itself with the inputs the rules say the host must feed.
extends "res://tests/join_case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const SEED := 3
## The 3 s countdown in pictures of 100 ms, which is all the catch-up a race makes.
const COUNTDOWN_PICTURES := 30

var race: HostRace
## What was sent, as [time ms, seat, encoded message].
var sent: Array[Array] = []
## Seats whose link is backed up, and the tries made on them.
var blocked: Array[int] = []
var tries := 0
var now := 0


func _init() -> void:
	super()
	race = HostRace.new(_take)


func _take(seat: int, message: Message) -> bool:
	if blocked.has(seat):
		tries += 1
		return false
	sent.append([now, seat, Codec.encode(message)])
	return true


func _join(seats: Array[int]) -> void:
	for seat in seats:
		race.joined(seat, seat)


func _picture(delta_ms: int, count := 1) -> void:
	for i in count:
		now += delta_ms
		race.step(delta_ms)


func _short() -> Options:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	return options


func _ids() -> Array[String]:
	var out: Array[String] = []
	for player in race.session.players:
		out.append(player.id)
	return out


func _spots(of_session: RaceSession) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for car: RallyCar in of_session.sim.cars.values():
		out.append(Vector2(car.x, car.y))
	return out


# A race of the same seed and players that the test drives itself.
func _reference(options: Options = null) -> RaceSession:
	var players: Array[RacePlayer] = [RacePlayer.new("s1", 0), RacePlayer.new("s2", 1)]
	return RaceSession.new(options if options != null else _short(), SEED, players)


# Two phones, the race started and past Go, and a reference run the same way.
func _racing() -> RaceSession:
	_join([1, 2])
	race.start(_short(), SEED)
	var reference := _reference()
	for i in COUNTDOWN_PICTURES:
		_picture(100)
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "level at Go")
	return reference


func _to(seat: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in sent:
		if entry[1] == seat:
			var data: Dictionary = JSON.parse_string(entry[2])
			data["at"] = entry[0]
			out.append(data)
	return out


func _last(seat: int) -> Dictionary:
	var all := _to(seat)
	return all.back() if not all.is_empty() else {}


func test_the_first_four_connected_seats_in_seat_order_get_the_cars() -> void:
	_join([5, 3, 1, 2, 4])
	eq(race.start(_short(), SEED), true, "started")
	eq(_ids(), ["s1", "s2", "s3", "s4"] as Array[String], "the cars")
	_picture(100)
	eq(_last(5).get("phase"), "wait", "the fifth phone")


func test_a_seat_kept_for_a_gone_phone_gets_no_car() -> void:
	_join([1, 2, 3, 4, 5])
	race.gone(2)
	race.start(_short(), SEED)
	eq(_ids(), ["s1", "s3", "s4", "s5"] as Array[String], "seat 2 is passed over")


func test_one_phone_races_three_computer_cars_and_two_race_alone() -> void:
	_join([2])
	race.start(_short(), SEED)
	eq([race.session.sim.cars.size(), race.session.drivers.size()], [4, 3], "one phone")
	_picture(100)
	eq(_last(2).get("of"), 4.0, "of four cars")
	_join([3])
	race.start(_short(), SEED)
	eq([race.session.sim.cars.size(), race.session.drivers.size()], [2, 0], "two phones")


func test_no_phone_no_race() -> void:
	eq(race.start(_short(), SEED), false, "not started")
	check(race.session == null, "no session")


func test_each_car_has_its_seat_color_or_the_lowest_free_one() -> void:
	_join([1, 2, 5, 6])
	race.start(_short(), SEED)
	var colors: Array[int] = []
	for player in race.session.players:
		colors.append(player.color)
	eq(colors, [0, 1, 2, 3] as Array[int], "colors")


# Seat 5 waits; its color is (5 - 1) % 4 = 0.
func test_a_phone_without_a_car_is_told_to_wait() -> void:
	_join([1, 2, 3, 4, 5])
	_picture(10)
	race.start(_short(), SEED)
	_picture(100)
	var want := '{"v":4,"t":"race","phase":"wait","place":1,"of":1,"lap":0,"laps":1,"bolts":0,"color":0}'
	eq(sent.filter(func(e: Array) -> bool: return e[1] == 5)[0][2], want, "seat 5")


func test_the_newest_input_of_a_seat_steers_its_car() -> void:
	var reference := _racing()
	race.input(1, 1.0)
	race.input(1, -1.0)
	race.input(2, 1.0)
	reference.set_input("s1", Steer.Kind.LEFT)
	reference.set_input("s2", Steer.Kind.RIGHT)
	_picture(100)
	reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "left and right")


func _after_silence(silent_ms: int, held: Steer.Kind) -> void:
	var reference := _racing()
	race.input(1, -1.0)
	_picture(0)
	reference.set_input("s1", held)
	_picture(silent_ms)
	reference.run_for(silent_ms / 1000.0)
	eq(_spots(race.session), _spots(reference), "%d ms after the input" % silent_ms)


func test_the_input_still_holds_499_ms_after_it() -> void:
	_after_silence(499, Steer.Kind.LEFT)


func test_the_car_goes_straight_500_ms_after_the_last_input() -> void:
	_after_silence(500, Steer.Kind.NONE)


func test_straight_and_left_differ_in_six_steps() -> void:
	var reference := _racing()
	var other := _reference()
	for i in COUNTDOWN_PICTURES:
		other.run_for(0.1)
	reference.set_input("s1", Steer.Kind.LEFT)
	reference.run_for(0.1)
	other.run_for(0.1)
	check(_spots(reference) != _spots(other), "the two checks above can tell left from straight")


func test_values_other_than_minus_one_zero_and_one_change_nothing() -> void:
	var reference := _racing()
	race.input(1, -1.0)
	reference.set_input("s1", Steer.Kind.LEFT)
	_picture(100)
	race.input(1, 0.5)
	_picture(100)
	# A call each: one call makes up 0.1 s at most.
	reference.run_for(0.1)
	reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "still left")


func test_a_seat_without_a_car_changes_nothing() -> void:
	var reference := _racing()
	_join([3])
	race.input(3, -1.0)
	race.input(7, 1.0)
	race.gone(8)
	_picture(100, 3)
	for i in 3:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "the cars")
	eq(_last(3).get("phase"), "wait", "the late joiner")
	eq(_ids(), ["s1", "s2"] as Array[String], "no new car")


func test_a_gone_phone_is_driven_by_the_computer_until_its_first_input_back() -> void:
	var reference := _racing()
	race.gone(1)
	reference.set_away("s1", true)
	_picture(100, 3)
	race.joined(1, 1)
	_picture(100, 3)
	for i in 6:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "back but silent: still the computer")
	race.input(1, -1.0)
	reference.set_away("s1", false)
	reference.set_input("s1", Steer.Kind.LEFT)
	_picture(100, 3)
	for i in 3:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "the player steers again")


func test_a_new_player_on_a_gone_seat_gets_no_car_and_the_player_keeps_it_on_another_seat() -> void:
	var reference := _racing()
	race.gone(1)
	reference.set_away("s1", true)
	race.joined(1, 9)
	race.input(1, -1.0)
	_picture(100, 3)
	for i in 3:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "a stranger steers nothing")
	eq(_last(1).get("phase"), "wait", "and waits")
	race.joined(6, 1)
	race.input(6, 1.0)
	reference.set_away("s1", false)
	reference.set_input("s1", Steer.Kind.RIGHT)
	_picture(100, 3)
	for i in 3:
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "the same player on seat 6 steers s1")
	eq(_last(6).get("phase"), "race", "and sees the race")


func _feed(events: Array[HostEvent]) -> void:
	for event in events:
		match event.kind:
			HostEvent.Kind.JOINED:
				race.joined(event.seat, host.player_of(event.connection))
			HostEvent.Kind.GONE:
				race.gone(event.seat)
			HostEvent.Kind.INPUT:
				race.input(event.seat, event.message.x)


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


func lines_of_join(connection: int) -> Array[HostEvent]:
	host.open(connection, "phone%d" % connection)
	return host.receive(connection, Codec.encode(Message.join_with_code(host.code())).to_utf8_buffer())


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


func _scripted(held: Array[float]) -> Array[Vector2]:
	var other := HostRace.new(_take)
	other.joined(1, 1)
	other.joined(2, 2)
	other.start(_short(), SEED)
	for i in 90:
		other.input(1, held[(i / 7) % held.size()])
		other.input(2, held[(i / 11) % held.size()])
		other.step(50)
	return _spots(other.session)


func test_the_same_inputs_at_the_same_steps_give_the_same_race() -> void:
	var held: Array[float] = [0.0, 1.0, 0.0, -1.0]
	eq(_scripted(held), _scripted(held), "twice the same")
	check(_scripted(held) != _scripted([0.0] as Array[float]), "and the inputs do matter")


func test_again_picks_the_cars_anew_and_keeps_the_seats() -> void:
	_join([1, 2, 3, 4, 5])
	race.start(_short(), SEED)
	race.gone(2)
	race.start(_short(), SEED + 1)
	eq(_ids(), ["s1", "s3", "s4", "s5"] as Array[String], "the gone seat is out, the waiting one is in")


func test_start_twice_at_once_starts_one_race() -> void:
	_join([1, 2])
	eq(race.start(_short(), SEED), true, "started")
	var first := race.session
	eq(race.start(_short(), SEED + 1), false, "the second changes nothing")
	check(race.session == first, "the same race")


func test_again_after_the_race_is_over_starts_a_new_one() -> void:
	_join([1, 2])
	race.start(_short(), SEED)
	var first := race.session
	for i in 20000:
		if race.session.race_over():
			break
		race.session.run_for(0.25)
	check(race.session.race_over(), "over")
	_picture(100)
	eq(race.start(_short(), SEED + 1), true, "again")
	check(race.session != first, "a new race")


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
