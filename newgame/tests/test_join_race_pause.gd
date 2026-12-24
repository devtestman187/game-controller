## The pause of the host's party race: no time passes for the race, and the phones are still heard and told.
extends "res://tests/join_case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceState := preload("res://tests/race_state.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const SEED := 3
## A picture of three of the rules' steps.
const STEP_MS := 50
const STEP_S := 0.05
## More than any race of one short lap takes.
const MOST_PICTURES := 3000
const PAUSES := 10
## Up to 3 s, so that pauses both shorter and far longer than an input holds (500 ms) come up.
const LONGEST_PAUSE := 60

var race: HostRace
## What was sent, as [seat, decoded message].
var sent: Array[Array] = []


func _init() -> void:
	super()
	race = HostRace.new(_take)


func _take(seat: int, message: Message) -> bool:
	sent.append([seat, JSON.parse_string(Codec.encode(message))])
	return true


func _short() -> Options:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	return options


func _start(phones: int) -> void:
	race = HostRace.new(_take)
	for seat in range(1, phones + 1):
		race.joined(seat, seat)
	race.start(_short(), SEED)


func _picture(delta_ms: int, count := 1) -> void:
	for i in count:
		race.step(delta_ms, delta_ms / 1000.0)


## The phones send what `held` says; a picture of the race, not paused.
func _race_picture(held: Dictionary[int, float]) -> void:
	for seat: int in held.keys():
		race.input(seat, held[seat])
	_picture(STEP_MS)


## One whole race by a script of the phones' fingers. `pauses` holds, by race picture, how many pictures the race is
## paused before it; the fingers move as they like meanwhile. Seat 2's phone is lost before picture `lost_at`, in the
## middle of that picture's pause if there is one. Returns the number of race pictures.
func _whole_race(phones: int, pauses: Dictionary[int, int], lost_at: int) -> int:
	_start(phones)
	var fingers := RandomNumberGenerator.new()
	fingers.seed = 11
	var meanwhile := RandomNumberGenerator.new()
	meanwhile.seed = 12
	var held: Dictionary[int, float] = {}
	for seat in range(1, phones + 1):
		held[seat] = 0.0
	for k in MOST_PICTURES:
		if race.session.race_over():
			return k
		for seat: int in held.keys():
			if fingers.randi_range(0, 7) == 0:
				held[seat] = float(fingers.randi_range(-1, 1))
		var still: int = pauses.get(k, 0)
		race.paused = true
		for i in still:
			if k == lost_at and i == still / 2:
				race.gone(2)
				held.erase(2)
			for seat: int in held.keys():
				race.input(seat, float(meanwhile.randi_range(-1, 1)))
			_picture(STEP_MS)
		race.paused = false
		if k == lost_at and still == 0:
			race.gone(2)
			held.erase(2)
		_race_picture(held)
	return MOST_PICTURES


func _ten_pauses(pictures: int) -> Dictionary[int, int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var pauses: Dictionary[int, int] = {}
	while pauses.size() < PAUSES:
		pauses[rng.randi_range(0, pictures - 1)] = rng.randi_range(1, LONGEST_PAUSE)
	return pauses


func _same_with_and_without_pauses(phones: int, lost: bool) -> void:
	var pictures := _whole_race(phones, {}, -1)
	check(race.session.race_over() and pictures > 100, "a whole race ran: %d pictures" % pictures)
	var pauses := _ten_pauses(pictures)
	# The lost phone goes during the third pause.
	var moments := pauses.keys()
	moments.sort()
	var lost_at: int = moments[2] if lost else -1
	_whole_race(phones, {}, lost_at)
	var plain := RaceState.of(race.session)
	_whole_race(phones, pauses, lost_at)
	check(RaceState.of(race.session) == plain, "%d phones, lost at %d: the same race" % [phones, lost_at])


func test_two_phones_end_the_same_race_after_ten_pauses() -> void:
	_same_with_and_without_pauses(2, false)


func test_one_phone_and_computer_cars_end_the_same_race_after_ten_pauses() -> void:
	_same_with_and_without_pauses(1, false)


func test_a_phone_lost_in_a_pause_ends_the_same_race_as_one_lost_without() -> void:
	_same_with_and_without_pauses(2, true)


# 600 pictures are 30 s: longer than the countdown, the last call and every stand-in's patience.
func _stands_still(what: String) -> void:
	var before := RaceState.of(race.session)
	race.paused = true
	_picture(STEP_MS, 600)
	check(RaceState.of(race.session) == before, "%s: nothing moved in 30 s" % what)
	race.paused = false
	_picture(STEP_MS)
	check(RaceState.of(race.session) != before, "%s: it goes on" % what)


func test_no_time_passes_in_the_countdown_the_race_or_the_last_call() -> void:
	_start(2)
	race.gone(2)
	_picture(STEP_MS, 10)
	check(race.session.countdown_left_s() > 0.0, "in the countdown")
	_stands_still("countdown")
	_picture(STEP_MS, 100)
	check(race.session.countdown_left_s() == 0.0 and not race.session.race_over(), "in the race, a stand-in driving")
	_stands_still("race")
	for i in MOST_PICTURES:
		if race.session.last_call_left_s() > 0.0:
			break
		_picture(STEP_MS)
	check(race.session.last_call_left_s() > 0.0, "in the last call")
	_stands_still("last call")


# The first picture tells both; nothing changes after it, so each is told again every 1000 ms: 3 times in 3000 ms.
func test_phones_are_told_while_paused() -> void:
	_start(2)
	_picture(100)
	sent.clear()
	race.paused = true
	_picture(100, 30)
	eq(sent.filter(func(e: Array) -> bool: return e[0] == 1).size(), 3, "seat 1")
	eq(sent.filter(func(e: Array) -> bool: return e[0] == 2).size(), 3, "seat 2")


func test_a_lost_phone_is_told_nothing_and_one_come_back_is_told_at_once() -> void:
	_start(2)
	_picture(100)
	race.paused = true
	race.gone(2)
	sent.clear()
	_picture(100, 30)
	eq(sent.filter(func(e: Array) -> bool: return e[0] == 2).size(), 0, "while lost")
	race.joined(2, 2)
	sent.clear()
	_picture(100)
	eq(sent.filter(func(e: Array) -> bool: return e[0] == 2).size(), 1, "back")


## A race of two phones past its countdown, and the same race driven by hand.
func _racing_beside_reference() -> RaceSession:
	_start(2)
	var reference := RaceSession.new(_short(), SEED, [RacePlayer.new("s1", 0), RacePlayer.new("s2", 1)])
	_picture(100, 30)
	for i in 30:
		reference.run_for(0.1)
	return reference


func _go_on_and_compare(reference: RaceSession, what: String) -> void:
	race.paused = false
	_picture(100)
	reference.run_for(0.1)
	check(RaceState.of(race.session) == RaceState.of(reference), what)


func test_a_phone_that_comes_back_and_presses_in_a_pause_drives_on_go_on() -> void:
	var reference := _racing_beside_reference()
	race.gone(1)
	_picture(100)
	reference.set_away("s1", true)
	reference.run_for(0.1)
	race.paused = true
	race.joined(1, 1)
	race.input(1, -1.0)
	_picture(100)
	reference.set_away("s1", false)
	reference.set_input("s1", Steer.Kind.LEFT)
	_go_on_and_compare(reference, "the phone drives, not the stand-in")


func test_a_phone_lost_in_a_pause_has_its_stand_in_drive_on_go_on() -> void:
	var reference := _racing_beside_reference()
	race.paused = true
	race.gone(1)
	_picture(100, 10)
	reference.set_away("s1", true)
	_go_on_and_compare(reference, "the stand-in drives")


# The press is 1100 ms old on go-on, past the 500 ms an input holds.
func test_a_press_long_before_go_on_has_run_out() -> void:
	var reference := _racing_beside_reference()
	race.paused = true
	race.input(1, -1.0)
	_picture(100, 11)
	_go_on_and_compare(reference, "straight")


func test_a_press_just_before_go_on_steers() -> void:
	var reference := _racing_beside_reference()
	race.paused = true
	race.input(1, -1.0)
	_picture(100)
	reference.set_input("s1", Steer.Kind.LEFT)
	_go_on_and_compare(reference, "left")


func test_a_new_race_and_back_are_not_paused() -> void:
	_start(1)
	_picture(100)
	race.paused = true
	race.start(_short(), SEED)
	eq(race.paused, false, "a new race")
	race.paused = true
	race.stop()
	eq(race.paused, false, "Back")
