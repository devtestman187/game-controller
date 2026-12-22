## The party race from end to end over real loopback sockets: the Host page, one phone on the real Join page with real
## touches and one scripted join client. Time is fed to both ends as numbers, TICK_MS a picture, so a race takes a
## small part of its own length.
extends "res://tests/join_player_case.gd"

const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const SendPace := preload("res://scripts/join/send_pace.gd")
const Words := preload("res://scripts/race/race_words.gd")

const TICK := 20
## Time for a touch to reach the rules: the phone's picture, the socket and the host's next picture.
const ARRIVE_MS := 200
## The longest a race may take on the host's clock before the test gives up (the rules stop it at 150 s).
const RACE_LIMIT_MS := 180000
const PHONE := Vector2i(956, 440)

## The second phone.
var other := JoinClient.new()
var other_heard: Array[Message] = []
var _pace := SendPace.new()
var _other_x := 0.0
## -1, 0 or 1: the half the finger is on.
var _finger := 0
## Set while the first phone is locked or stalled: it gets no pictures.
var _phone_stopped := false
## The stopped time the first phone's next picture carries, as a stalled frame does.
var _owed_to_phone := 0


func tick(delta_ms: int) -> void:
	host.picture(delta_ms)
	if _phone_stopped:
		_owed_to_phone += delta_ms
	else:
		joiner.picture(delta_ms + _owed_to_phone)
		_owed_to_phone = 0
	other.step(delta_ms)
	if _pace.due(delta_ms) and other.state() == JoinClient.State.PLAYING:
		other.send_input(_other_x, 0.0, 0)
	OS.delay_msec(1)


func unmount() -> void:
	other.close()
	other.free()
	super()


## Both phones seated (the page's on seat 1) and the race past its count.
func _racing(car_speed := 1.0) -> void:
	seed(7)
	await open_host(Vector2i(1280, 800))
	host.rally.race_file = FakeRaceFile.new('{"car_speed":%.1f}' % car_speed)
	await open_join(server.port(), PHONE)
	seat_me()
	other.race_received.connect(func(message: Message) -> void: other_heard.append(message))
	eq(other.start(LOOPBACK, server.port(), server.code()), OK, "second phone started")
	check(until(func() -> bool: return other.seat() == 2), "second phone on seat 2")
	eq(joiner.client.seat(), 1, "the page's seat")
	host.rally.button.pressed.emit()
	check(host.rally.racing(), "race started")
	check(until(func() -> bool: return joiner.race.visible), "halves on the phone")
	while host.rally.race.session.countdown_left_s() > 0.0:
		tick(TICK)


func _car(seat: int) -> RallyCar:
	return host.rally.race.session.sim.cars["s%d" % seat]


func _away() -> bool:
	return host.rally.race.session._away["s1"]


func _run_ms(total: int) -> void:
	for i in total / TICK:
		tick(TICK)


func _touch(side: int, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = Vector2(PHONE.x * (0.5 + 0.3 * side), PHONE.y * 0.5)
	event.pressed = down
	scene.get_viewport().push_input(event)


## The first phone's finger moves to the half of `side`, or lifts for 0.
func _hold(side: int) -> void:
	if side == _finger:
		return
	if _finger != 0:
		_touch(_finger, false)
	if side != 0:
		_touch(side, true)
	_finger = side


## Both phones steer as a good player would, reading the big screen, until `done` or the time is up.
func _drive(drivers: Array[RallyDriver], limit_ms: int, done: Callable) -> bool:
	for i in limit_ms / TICK:
		if done.call():
			return true
		var sim := host.rally.race.session.sim
		_hold(Steer.sign_of(drivers[0].steer(sim)))
		_other_x = Steer.sign_of(drivers[1].steer(sim))
		tick(TICK)
	return done.call()


func test_two_phones_finish_a_race_and_one_drops_out_and_comes_back() -> void:
	# Three times the usual pace keeps the five laps short.
	await _racing(3.0)
	var drivers: Array[RallyDriver] = [RallyDriver.new("s1", 1.0, 1), RallyDriver.new("s2", 1.0, 2)]
	_drive(drivers, 4000, func() -> bool: return false)
	_drop_out_for_5_s(drivers)
	_back_by_secret()
	_hold(1)
	_run_ms(ARRIVE_MS)
	eq(_car(1)._held, Steer.Kind.RIGHT, "steers again")
	var session := host.rally.race.session
	check(_drive(drivers, RACE_LIMIT_MS, session.race_over), "race finished")
	check(_car(1).finished or _car(2).finished, "a phone's car ran all its laps")
	_both_told_their_place()


# The phone locks: no pictures, so the host hears nothing more after its parting "straight".
func _drop_out_for_5_s(drivers: Array[RallyDriver]) -> void:
	_hold(0)
	joiner.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_phone_stopped = true
	var other_driver: RallyDriver = drivers[1]
	var held_by_computer: Dictionary[int, bool] = {}
	var from := 0.0
	for i in 5000 / TICK:
		_other_x = Steer.sign_of(other_driver.steer(host.rally.race.session.sim))
		tick(TICK)
		var t := (i + 1) * TICK
		if t == 3600:
			eq(_away(), false, "still the player's car before the host's 4 s of silence")
			eq(server.connection_of(1) != -1, true, "still connected at 3.6 s")
		if t == 4400:
			eq(_away(), true, "the computer's car once the host dropped the phone")
			from = _car(1).race_distance(host.rally.race.session.sim.track)
		if _away():
			held_by_computer[_car(1)._held] = true
	check(held_by_computer.has(Steer.Kind.LEFT) or held_by_computer.has(Steer.Kind.RIGHT), "the computer steers")
	# 0.6 s at 3 x 1.4 tiles/s is 2.5 tiles; half of that allows for a bump or a puddle.
	var moved := _car(1).race_distance(host.rally.race.session.sim.track) - from
	check(moved > 1.2, "the computer drives the car on, %.2f tiles" % moved)


func _back_by_secret() -> void:
	_phone_stopped = false
	_owed_to_phone = 0
	joiner.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(until(func() -> bool: return joiner.client.seat() == 1 and not _away()), "back on seat 1, and its driver")
	check(until(func() -> bool: return joiner.race.visible), "halves again")


func _both_told_their_place() -> void:
	var places := host.rally.race.session.places()
	eq(places.size(), 2, "two cars placed")
	var mine := Words.ordinal(places.find("s1") + 1)
	check(until(func() -> bool: return joiner.race.card_text() == mine), "phone 1 shows %s, got '%s'" % [
		mine, joiner.race.card_text()])
	check(until(func() -> bool: return other_heard.back().phase == Message.PHASE_DONE), "phone 2 told it is done")
	eq(other_heard.back().place, places.find("s2") + 1, "phone 2's place")
	check(host.rally.hud.card.visible, "places on the big screen")


func test_a_side_held_for_2_s_turns_the_car_the_whole_time() -> void:
	await _racing()
	var heading := _car(1).heading
	_hold(-1)
	_run_ms(ARRIVE_MS)
	var missed := 0
	for i in 2000 / TICK:
		tick(TICK)
		if _car(1)._held != Steer.Kind.LEFT:
			missed += 1
		if i * TICK == 200:
			# 2 rad/s from 0.6 of it: over 0.4 rad in the first 0.4 s of the hold, well past a tap's nudge.
			check(angle_difference(heading, _car(1).heading) < -0.4, "turned left, %.2f rad" %
				angle_difference(heading, _car(1).heading))
	eq(missed, 0, "rules steps without the held side")
	eq(_car(2)._held, Steer.Kind.NONE, "the other car goes straight")


func test_a_1_s_stall_with_a_side_held_never_makes_the_car_away() -> void:
	await _racing()
	_hold(-1)
	_run_ms(ARRIVE_MS)
	eq(_car(1)._held, Steer.Kind.LEFT, "turning before the stall")
	_phone_stopped = true
	var away := 0
	var turning_late := 0
	for i in 1000 / TICK:
		tick(TICK)
		away += int(_away())
		# 500 ms without an input, and a picture or two for the last one sent.
		if (i + 1) * TICK > 500 + ARRIVE_MS:
			turning_late += int(_car(1)._held != Steer.Kind.NONE)
	eq(turning_late, 0, "a silent car goes straight")
	_phone_stopped = false
	for i in 1000 / TICK:
		tick(TICK)
		away += int(_away())
		if (i + 1) * TICK == ARRIVE_MS:
			eq(_car(1)._held, Steer.Kind.LEFT, "the turn goes on, no new press")
	eq(away, 0, "pictures with the car away")
	eq(_car(1)._held, Steer.Kind.LEFT, "still turning 1 s later")
	eq(server.connection_of(1) != -1, true, "same connection")
