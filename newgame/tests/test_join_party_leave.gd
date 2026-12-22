## The party race when a phone leaves at the edges of a race (in the countdown, in the last call), and when a phone
## sends the host a race message, which only a host sends. Cars are compared with a RaceSession the test drives itself.
extends "res://tests/join_case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const SEED := 3
const PICTURE_MS := 100
## The 3 s countdown in pictures of 100 ms.
const COUNTDOWN_PICTURES := 30

var race: HostRace
## The newest race message sent to each seat.
var told: Dictionary[int, Message] = {}
var reference: RaceSession


func _init() -> void:
	super()
	race = HostRace.new(_take)


func _take(seat: int, message: Message) -> bool:
	told[seat] = message
	return true


func _short() -> Options:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	return options


# Two phones in seats 1 and 2, the race started, and a reference of the same seed and players.
func _start_two() -> void:
	race.joined(1, 1)
	race.joined(2, 2)
	race.start(_short(), SEED)
	var players: Array[RacePlayer] = [RacePlayer.new("s1", 0), RacePlayer.new("s2", 1)]
	reference = RaceSession.new(_short(), SEED, players)


func _pictures(count: int) -> void:
	for i in count:
		race.step(PICTURE_MS)
		reference.run_for(PICTURE_MS / 1000.0)


func _spots(of_session: RaceSession) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for car: RallyCar in of_session.sim.cars.values():
		out.append(Vector2(car.x, car.y))
	return out


# Gone 1 s into the 3 s countdown: 2 s are left, the car stays and the computer drives it from the start.
func test_a_phone_that_leaves_in_the_countdown_keeps_its_car_for_the_computer() -> void:
	_start_two()
	_pictures(10)
	race.gone(1)
	reference.set_away("s1", true)
	told.clear()
	_pictures(10)
	eq([race.session.sim.cars.size(), race.session.players.size()], [2, 2], "no car is taken away")
	check(absf(race.session.countdown_left_s() - 1.0) < 0.02, "the count runs on: %s" % race.session.countdown_left_s())
	eq([told[2].phase, told[2].of], ["count", 2], "the other phone still counts down")
	check(not told.has(1), "the gone phone is sent nothing")
	var start_spot := _spots(race.session)[0]
	_pictures(10 + 20)
	eq(_spots(race.session), _spots(reference), "the computer drives it")
	check(_spots(race.session)[0].distance_to(start_spot) > 1.0, "and it drove off the grid")
	race.joined(1, 1)
	told.clear()
	_pictures(1)
	eq([told[1].phase, told[1].color], ["race", 0], "back to the same car")


# Phone 1 is gone from the start, so the computer drives s1 home; phone 2 never steers and is still out on the track.
# The last call is 20 s: 200 pictures of 100 ms.
func _to_the_last_call() -> void:
	_start_two()
	race.gone(1)
	reference.set_away("s1", true)
	for i in 3000:
		if race.session.last_call_left_s() > 0.0:
			break
		_pictures(1)
	check(race.session.last_call_left_s() > 19.8, "the last call has just begun: %s" % race.session.last_call_left_s())


func test_a_drop_in_the_last_call_leaves_the_clock_running_and_the_phone_hears_its_place() -> void:
	_to_the_last_call()
	var left := race.session.last_call_left_s()
	race.gone(2)
	reference.set_away("s2", true)
	_pictures(10)
	check(absf(left - race.session.last_call_left_s() - 1.0) < 0.02, "1 s off the clock in 1 s: %s to %s" % [
		left, race.session.last_call_left_s()])
	eq(_spots(race.session), _spots(reference), "the computer drives the dropped car")
	var pictures := 10
	for i in 300:
		if race.session.race_over():
			break
		_pictures(1)
		pictures += 1
	check(race.session.race_over() and pictures <= 200, "over within the 20 s, after %d pictures" % pictures)
	eq(race.session.places(), ["s1", "s2"] as Array[String], "both have a place")
	told.clear()
	race.joined(2, 2)
	_pictures(1)
	eq([told[2].phase, told[2].place, told[2].of], ["done", 2, 2], "told its place when back")


func _feed(events: Array[HostEvent]) -> void:
	for event in events:
		match event.kind:
			HostEvent.Kind.JOINED:
				race.joined(event.seat, host.player_of(event.connection))
			HostEvent.Kind.GONE:
				race.gone(event.seat)
			HostEvent.Kind.INPUT:
				race.input(event.seat, event.message.x)


func _claim_of_first_place() -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = Message.PHASE_DONE
	message.place = 1
	message.of = 2
	message.lap = 3
	message.laps = 3
	message.bolts = 99
	return message


# Only a host sends "race": a phone that does is turned away like for any other host-only message, and nothing it
# claims reaches the race.
func test_a_race_message_from_a_phone_changes_nothing_and_turns_it_away() -> void:
	start()
	for connection: int in [10, 11]:
		open(connection)
		_feed(host.receive(connection, Codec.encode(Message.join_with_code(host.code())).to_utf8_buffer()))
	race.start(_short(), SEED)
	var players: Array[RacePlayer] = [RacePlayer.new("s1", 0), RacePlayer.new("s2", 1)]
	reference = RaceSession.new(_short(), SEED, players)
	_pictures(COUNTDOWN_PICTURES + 10)
	var before := [_spots(race.session), race.session.places(), race.session.bolts_of("s1"), race.session.lap_of("s1")]
	var events := host.receive(10, Codec.encode(_claim_of_first_place()).to_utf8_buffer())
	var want := turned_away(10, "bad_message")
	want.append("gone 1 on 10")
	eq(lines(events), want, "no input, no more than a turning away")
	_feed(events)
	eq([_spots(race.session), race.session.places(), race.session.bolts_of("s1"), race.session.lap_of("s1")], before,
		"the race is as it was")
	check(not race.session.race_over(), "and it goes on")
	told.clear()
	reference.set_away("s1", true)
	_pictures(10)
	eq(_spots(race.session), _spots(reference), "the computer has the car, as for any dropped phone")
	eq(told[2].phase, "race", "the other phone races on")
