## While a race is steered the phone says its side when it changes, else every 100 ms; a change is never later than at
## 60 sends a second. Everywhere else the page keeps those 60 a second.
extends "res://tests/join_player_case.gd"

const SendPace := preload("res://scripts/join/send_pace.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## One twentieth of a second of pictures at 60 a second and at 120 a second, in whole ms (50 ms and 25 ms).
const AT_60: Array[int] = [16, 17, 17]
const AT_120: Array[int] = [8, 8, 9]
const PHONE := Vector2i(956, 440)

var _pace := SendPace.new()
var _race: HostRace
## Messages still to be lost on the way to the host.
var _lose := 0
## Pictures the modelled phone has drawn.
var _pictures := 0


## `count` pictures of the pattern, from its picture number `from`.
func _delta(pattern: Array[int], from: int) -> int:
	return pattern[from % pattern.size()]


## Sends in the second after the first 100 ms (so past the repeats of a first side) of the pace on its own.
func _sends_in_a_second(pattern: Array[int], x: float, steering: bool) -> int:
	var pace := SendPace.new()
	var count := 0
	var total := 0
	var i := 0
	while total < 1100:
		var delta_ms := _delta(pattern, i)
		total += delta_ms
		i += 1
		if pace.wants(delta_ms, x, steering):
			pace.sent(x)
			count += int(total > 100)
	return count


## When a pace in a race says its side, in ms of picture time up to `end_ms`. Each change is [ms, side]: the side held
## from the first picture that ends at that time or later, straight before the first. A change to null is a let-go sent
## past the pace after the last picture before that time, straight from then on.
func _times(pattern: Array[int], changes: Array[Array], end_ms: int) -> Array[int]:
	var pace := SendPace.new()
	var times: Array[int] = []
	var x := 0.0
	var next := 0
	var total := 0
	var i := 0
	while total + _delta(pattern, i) <= end_ms:
		var delta_ms := _delta(pattern, i)
		total += delta_ms
		i += 1
		while next < changes.size() and changes[next][0] <= total:
			if changes[next][1] == null:
				x = 0.0
				pace.sent(x)
			else:
				x = changes[next][1]
			next += 1
		if pace.wants(delta_ms, x, true):
			pace.sent(x)
			times.append(total)
	return times


## Pictures of 60 a second end at 16, 33, 50, 66, 83, 100, 116 ... ms. The change at 133 is said at once, again at the
## next three, then 100 ms after 183.
func test_a_change_of_side_is_said_again_at_the_next_3_turns() -> void:
	eq(_times(AT_60, [[133, 1.0]], 400), [16, 116, 133, 150, 166, 183, 283, 383], "times")


## Left again at 166, after one repeat of the right: three more from there (183, 200, 216), then 316.
func test_a_new_change_starts_the_3_repeats_anew() -> void:
	eq(_times(AT_60, [[133, 1.0], [166, -1.0]], 400), [16, 116, 133, 150, 166, 183, 200, 216, 316], "times")


## A side held from the first turn is a change from straight: 16, then 33, 50, 66, then 166. The let-go after the
## picture at 183 is said past the pace, again at 200, 216 and 233, then 333.
func test_a_let_go_past_the_pace_is_said_again_at_the_next_3_turns() -> void:
	eq(_times(AT_60, [[0, 1.0], [190, null]], 350), [16, 33, 50, 66, 166, 200, 216, 233, 333], "times")


## Pictures end at 33, 66, 100, 133 ... 400, 433, 466 ms and each is a turn. The change at 266 is repeated at 300, 333
## and 366, then said at 466.
func test_at_30_pictures_the_repeats_are_the_next_3_pictures() -> void:
	var at_30: Array[int] = [33, 33, 34]
	eq(_times(at_30, [[266, 1.0]], 500), [33, 133, 233, 266, 300, 333, 366, 466], "times")


## Turns at 120 are every other picture: 16, 33, 50 ... ms. The change in the picture at 125 is said at the turn at
## 133, again at 150, 166 and 183, then 283.
func test_at_120_pictures_the_repeats_are_the_next_3_turns() -> void:
	eq(_times(AT_120, [[125, 1.0]], 300), [16, 116, 133, 150, 166, 183, 283], "times")


## Sends at 116, 216 ... 1016 ms: ten.
func test_a_held_side_is_sent_10_times_a_second_at_60_pictures() -> void:
	eq(_sends_in_a_second(AT_60, 1.0, true), 10, "sends from 100 to 1100 ms")


## The same count with turns at every other picture.
func test_a_held_side_is_sent_10_times_a_second_at_120_pictures() -> void:
	eq(_sends_in_a_second(AT_120, 1.0, true), 10, "sends from 100 to 1100 ms")


func test_straight_in_a_race_is_sent_10_times_a_second() -> void:
	eq(_sends_in_a_second(AT_60, 0.0, true), 10, "sends in 1000 ms")


func test_outside_a_race_it_stays_60_a_second() -> void:
	eq(_sends_in_a_second(AT_60, 0.0, false), 60, "sends in 1000 ms at 60")
	eq(_sends_in_a_second(AT_120, 0.0, false), 60, "sends in 1000 ms at 120")


## Holds `sides` one after another, each from every place in the pace's turn, and asks that the line has the side held
## on every picture where 60 sends a second would say it. The side at `direct` is sent past the pace, as let_go() does.
func _changes_are_not_late(sides: Array[float], direct: int) -> void:
	for pattern: Array[int] in [AT_60, AT_120]:
		for held_for in range(1, 25):
			var pace := SendPace.new()
			var today := SendPace.new()
			var picture := 0
			var told := NAN
			for n in sides.size():
				if n == direct:
					pace.sent(sides[n])
					told = sides[n]
					continue
				for i in held_for:
					var delta_ms := _delta(pattern, picture)
					picture += 1
					var turn := today.due(delta_ms)
					if pace.wants(delta_ms, sides[n], true):
						pace.sent(sides[n])
						told = sides[n]
					if turn and told != sides[n]:
						check(false, "side %d after %d pictures of %s: late" % [n, held_for, pattern])
						return
	check(true, "no change was late")


func test_a_change_of_side_is_never_later_than_at_60_a_second() -> void:
	_changes_are_not_late([-1.0, 1.0, -1.0, 1.0], -1)


func test_a_let_go_is_never_later_than_at_60_a_second() -> void:
	_changes_are_not_late([1.0, 0.0, -1.0, 0.0], -1)


## The page's let_go() sends 0 itself; the same side held again is then a change.
func test_the_same_side_right_after_a_direct_let_go_is_not_late() -> void:
	_changes_are_not_late([1.0, 0.0, 1.0], 1)


func test_a_message_the_line_did_not_take_is_wanted_again_at_the_next_turn() -> void:
	var pace := SendPace.new()
	check(pace.wants(16, 1.0, true), "first turn")
	pace.sent(1.0)
	check(pace.wants(17, -1.0, true), "the change")
	check(pace.wants(17, -1.0, true), "not taken, so wanted again")


## A new race, seat or connection starts the halves anew, straight as before them.
func test_the_first_turn_of_a_race_sends_at_once() -> void:
	var pace := SendPace.new()
	check(pace.wants(16, 0.0, false), "a turn outside a race")
	pace.sent(0.0)
	check(pace.wants(17, 0.0, true), "the first turn with the halves")


func _start_race() -> void:
	_race = HostRace.new(func(_seat: int, _message: Message) -> bool: return true)
	_race.joined(1, 1)
	check(_race.start(Options.new(), 3), "race started")
	# The 3 s countdown.
	for i in 30:
		_race.step(100)


## One picture of a phone that steers `x`, and of the host after it; returns its ms. The pictures go on from one call to
## the next, as a phone's do.
func _steer_picture(pattern: Array[int], x: float) -> int:
	var delta_ms := _delta(pattern, _pictures)
	_pictures += 1
	if _pace.wants(delta_ms, x, true):
		_pace.sent(x)
		if _lose > 0:
			_lose -= 1
		else:
			_race.input(1, x)
	_race.step(delta_ms)
	return delta_ms


func _held() -> Steer.Kind:
	return _race.session._held["s1"]


## Pictures until the host hands the rules `wanted`; returns the ms it took, at most 1000.
func _ms_until(pattern: Array[int], x: float, wanted: Steer.Kind) -> int:
	var total := 0
	while _held() != wanted and total < 1000:
		total += _steer_picture(pattern, x)
	return total


## Pictures until `count` messages of a phone that steers `x` are lost; the line is back after the last.
func _lose_messages(pattern: Array[int], x: float, count: int) -> void:
	_lose = count
	for i in 200:
		if _lose > 0:
			_steer_picture(pattern, x)
	eq(_lose, 0, "%d lost" % count)


## Steering left when the line goes, right from then on.
func test_after_five_lost_messages_the_host_steers_right_within_100_ms() -> void:
	for pattern: Array[int] in [AT_60, AT_120]:
		_pace = SendPace.new()
		_start_race()
		_ms_until(pattern, -1.0, Steer.Kind.LEFT)
		_lose_messages(pattern, 1.0, 5)
		check(_held() != Steer.Kind.RIGHT, "the host has not heard of the right")
		var took := _ms_until(pattern, 1.0, Steer.Kind.RIGHT)
		check(took <= 100, "%s: right after %d ms" % [pattern, took])


func test_a_car_goes_straight_within_100_ms_when_the_let_go_message_is_lost() -> void:
	for pattern: Array[int] in [AT_60, AT_120]:
		_pace = SendPace.new()
		_start_race()
		_ms_until(pattern, 1.0, Steer.Kind.RIGHT)
		_lose_messages(pattern, 0.0, 1)
		eq(_held(), Steer.Kind.RIGHT, "the host still steers right")
		var took := _ms_until(pattern, 0.0, Steer.Kind.NONE)
		check(took <= 100, "%s: straight after %d ms" % [pattern, took])


func _phase(phase: String) -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = phase
	message.place = 1
	message.of = 2
	message.lap = 1
	message.laps = 3
	return message


## The real Join page on a phone, seated, with the halves of a race up.
func _open_racing() -> void:
	start()
	await open_join(server.port(), PHONE)
	seat_me()
	joiner.race.take(_phase(Message.PHASE_RACE))
	check(joiner.race.driving(), "halves up")


func _touch_right(down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = Vector2(PHONE.x * 0.8, PHONE.y * 0.5)
	event.pressed = down
	scene.get_viewport().push_input(event)


## Inputs the page's client sent in one second of pictures at 60 a second.
func _page_sends_in_a_second() -> int:
	var before := joiner.client._input_seq
	for i in 60:
		tick(_delta(AT_60, i))
	return joiner.client._input_seq - before


func test_the_page_sends_a_held_side_10_times_a_second_in_a_race() -> void:
	await _open_racing()
	_touch_right(true)
	eq(joiner.race.x(), 1.0, "right held")
	# 100 ms of pictures: past the repeats of the new side.
	for i in 6:
		tick(_delta(AT_60, i))
	eq(_page_sends_in_a_second(), 10, "inputs in 1000 ms")


func test_the_page_keeps_60_a_second_once_the_race_is_done() -> void:
	await _open_racing()
	joiner.race.take(_phase(Message.PHASE_DONE))
	eq(_page_sends_in_a_second(), 60, "inputs in 1000 ms")


func test_the_page_sends_the_same_side_at_once_after_its_own_let_go() -> void:
	await _open_racing()
	_touch_right(true)
	tick(16)
	var sent_before := joiner.client._input_seq
	var i := 0
	while joiner.client._input_seq == sent_before and i < 20:
		tick(17)
		i += 1
	check(joiner.client._input_seq > sent_before, "said again while held")
	joiner.let_go()
	_touch_right(false)
	_touch_right(true)
	var after_let_go := joiner.client._input_seq
	tick(17)
	eq(joiner.client._input_seq - after_let_go, 1, "sent on the next picture")
