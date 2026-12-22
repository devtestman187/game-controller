## Words from the other side that no good partner sends now: a race message before the welcome, a flood of them, and
## wire version 1 (the version before this one) from a phone or from a host.
extends "res://tests/join_client_case.gd"

## Far more than the host's 10 a second.
const FLOOD := 500

var raced: Array[Message] = []


## The raw player of the version 1 test is read too.
func tick(delta_ms: int) -> void:
	super(delta_ms)
	for client in clients:
		client.poll()


func _race(bolts: int) -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = Message.PHASE_RACE
	message.place = 1
	message.of = 2
	message.lap = 1
	message.laps = 3
	message.bolts = bolts
	return message


func _listening(code := "1234") -> JoinClient:
	var player := facing_fake(code)
	player.race_received.connect(func(message: Message) -> void: raced.append(message))
	return player


func test_a_race_message_before_the_welcome_is_not_passed_on() -> void:
	for code: String in ["1234", ""]:
		var player := _listening(code)
		var was := player.state()
		fake.say(_race(5))
		for i in 30:
			tick(TICK_MS)
		eq([raced.size(), player.state(), player.problem()], [0, was, ""], "ignored, code '%s'" % code)
		fake.say(Message.welcome(1, secret_text()))
		if code == "":
			player.close()
			fake.listener.stop()
			continue
		check(reaches(player, JoinClient.State.PLAYING), "the welcome still works")
		eq(raced.size(), 0, "nothing was kept for later")
		fake.say(_race(6))
		check(until(func() -> bool: return raced.size() == 1), "and the next one is passed on")
		eq(raced[0].bolts, 6, "that one")
		player.close()
		fake.listener.stop()
		raced.clear()


# The phone does not step while they pile up, as when its game stalls. It may lose some or the line; it must come to
# the host's newest word and hold the seat.
func test_a_flood_of_race_messages_leaves_the_phone_playing_and_up_to_date() -> void:
	var player := _listening()
	fake.say(Message.welcome(1, secret_text()))
	check(reaches(player, JoinClient.State.PLAYING), "seated")
	for i in FLOOD:
		fake.say(_race(i % 500))
	for i in 100:
		fake.poll()
		OS.delay_msec(1)
	for i in MAX_TICKS:
		tick(TICK_MS)
	eq([player.state(), player.problem()], [JoinClient.State.PLAYING, ""], "still playing")
	var numbers: Array = raced.map(func(m: Message) -> int: return m.bolts)
	var sorted := numbers.duplicate()
	sorted.sort()
	eq(numbers, sorted, "passed on in the order sent, none made up")
	fake.say(_race(321))
	check(until(func() -> bool: return not raced.is_empty() and raced.back().bolts == 321), "the newest word arrives")


func _version_1(message: Message) -> String:
	return Codec.encode(message).replace('"v":2', '"v":1')


func test_a_version_1_welcome_or_refusal_is_reported_as_another_version() -> void:
	for message: Message in [Message.welcome(1, secret_text()), Message.refused(Message.WRONG_VERSION)]:
		var player := facing_fake()
		fake.socket.send_text(_version_1(message))
		check(reaches(player, JoinClient.State.FAILED), "gives up on %s" % message.type)
		eq([player.problem(), player.seat()], ["wrong_version", 0], message.type)
		player.close()
		fake.listener.stop()


# The refusal is in this version's words, which a version 1 phone cannot read; the close names the reason as well.
func test_a_version_1_phone_is_refused_and_the_close_says_why() -> void:
	start()
	var client := connect_client()
	client.socket.send_text(join_text().replace('"v":2', '"v":1'))
	check(shut(client), "closed")
	eq(client.messages, refused("wrong_version"), "refusal")
	eq(client.socket.get_close_reason(), "wrong_version", "reason of the close")
	eq(events, [] as Array[String], "no seat")
