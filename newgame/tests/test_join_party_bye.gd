## The host's server and the party: hello and ask reach the page, a party message reaches one player, and bye goes out
## to the seated phones before the host closes.
extends "res://tests/join_client_case.gd"

const FakeSecretFile := preload("res://tests/fake_secret_file.gd")

const BYE_CLOSING := '{"v":7,"t":"bye","reason":"closing"}'
const BYE_ENDED := '{"v":7,"t":"bye","reason":"ended"}'


## This base steps the host and the join clients; the raw clients are read here.
func tick(delta_ms: int) -> void:
	super(delta_ms)
	for client in clients:
		client.poll()


func _listen_to_party() -> void:
	server.player_named.connect(
		func(player: int, name: String) -> void: events.append("named %d %s" % [player, name]))
	server.player_asked.connect(
		func(player: int, what: String, turn: int) -> void: events.append("asked %d %s %d" % [player, what, turn]))


## A second player on seat 1: their number is 2.
func _second_player_on_the_first_seat() -> Client:
	var first := player()
	first.socket.close(-1)
	check(until(func() -> bool: return events.has("gone 1")), "gone")
	server.step(30000)
	return player()


func test_hello_and_ask_reach_the_page_by_player_number() -> void:
	start()
	_listen_to_party()
	var client := _second_player_on_the_first_seat()
	# "TGVv" is base64 of "Leo".
	client.socket.send_text('{"v":7,"t":"hello","name":"TGVv"}')
	client.socket.send_text('{"v":7,"t":"ask","what":"pause","turn":7}')
	check(until(func() -> bool: return events.has("asked 2 pause 7")), "asked: %s" % [events])
	check(events.has("named 2 Leo"), "named: %s" % [events])


func _party_in_turn(turn: int) -> Message:
	var message := Message.party()
	message.turn = turn
	message.phase = "lobby"
	message.games = 5
	return message


func test_a_party_message_reaches_only_its_player() -> void:
	start()
	var first := player()
	var second := player()
	check(server.send_party(2, _party_in_turn(3)), "sent")
	check(got(second, 2), "arrived")
	if second.messages.size() >= 2:
		check(second.messages[1].begins_with('{"v":7,"t":"party","turn":3,'), "party: " + second.messages[1])
	eq(first.messages.size(), 1, "the other got only its welcome")


func test_a_party_message_for_nobody_is_not_sent() -> void:
	start()
	player()
	eq(server.send_party(2, _party_in_turn(1)), false, "no such player")
	eq(server.send_party(0, _party_in_turn(1)), false, "no number")


## Runs `closing` while the phones read on a thread of their own, as a real phone does: one that only reads after the
## host has closed gets the message and the close together, and the engine then drops the message.
func _read_while(phones: Array[Client], closing: Callable) -> void:
	var reader := Thread.new()
	reader.start(func() -> void:
		for turn in MAX_TICKS:
			for phone in phones:
				phone.poll()
			# A poll that finds the line closed has read all that came before the close.
			if phones.all(func(phone: Client) -> bool: return phone.state() == WebSocketPeer.STATE_CLOSED):
				return
			OS.delay_msec(TICK_MS))
	closing.call()
	reader.wait_to_finish()


func test_closing_says_bye_to_every_seated_phone() -> void:
	start()
	var first := player()
	var second := player()
	var waiting := connect_client()
	_read_while([first, second, waiting], func() -> void: server.close("closing"))
	check(shut(first) and shut(second) and shut(waiting), "all closed")
	for client: Client in [first, second]:
		eq(client.messages.slice(1), [BYE_CLOSING] as Array[String], "bye")
		eq(client.socket.get_close_reason(), "closing", "and with the close")
	eq(waiting.messages, [] as Array[String], "a phone without a seat hears nothing")


## A bye is said on purpose only: a close with no reason looks to the phone like a lost line.
func test_a_close_with_no_reason_says_no_bye() -> void:
	start()
	var client := player()
	_read_while([client], func() -> void: server.close())
	check(shut(client), "closed")
	eq(client.messages.slice(1), [] as Array[String], "no bye")
	eq(client.socket.get_close_reason(), "", "nor with the close")


func test_the_page_can_say_the_party_ended() -> void:
	start()
	var client := player()
	_read_while([client], func() -> void: server.close("ended"))
	check(shut(client), "closed")
	eq(client.messages.slice(1), [BYE_ENDED] as Array[String], "bye")
	eq(client.socket.get_close_reason(), "ended", "and with the close")


func test_leaving_the_tree_says_bye() -> void:
	start()
	tree.root.add_child(server)
	var client := player()
	_read_while([client], func() -> void: tree.root.remove_child(server))
	check(shut(client), "closed")
	eq(client.messages.slice(1), [BYE_CLOSING] as Array[String], "bye")


## A phone seated at the fake host, its secret kept in `file`.
func _seated_at_fake(file: FakeSecretFile) -> JoinClient:
	var phone := facing_fake()
	phone.secret_file = file
	fake.say(Message.welcome(1, secret_text()))
	check(reaches(phone, JoinClient.State.PLAYING), "seated")
	return phone


## 60 s of the game: past every wait between tries and the 30 s of looking. The fake takes any new connection.
func _a_minute_passes() -> void:
	for i in 40:
		tick(1500)


## The join has ended for `reason`: no new try, also after the app comes back, and the seat's secret is kept.
func _check_ended(phone: JoinClient, file: FakeSecretFile, reason: String) -> void:
	var changes: Array[int] = []
	phone.state_changed.connect(func(state: JoinClient.State) -> void: changes.append(state))
	_a_minute_passes()
	phone.pause()
	phone.resume()
	_a_minute_passes()
	eq([phone.state(), phone.problem()], [JoinClient.State.FAILED, reason], "still ended")
	eq(changes, [] as Array[int], "nothing changed since")
	eq(fake.accepted, 1, "no new try")
	eq(file.kept, "ws://127.0.0.1:%d\n%s" % [fake.listener.get_local_port(), secret_text()], "secret kept")


## The message alone ends the join; the close that follows it changes nothing.
func _bye_ends_the_join(reason: String) -> void:
	var file := FakeSecretFile.new()
	var phone := _seated_at_fake(file)
	fake.say(Message.bye(reason))
	check(reaches(phone, JoinClient.State.FAILED), "ended by the bye: state %d" % phone.state())
	eq(phone.problem(), reason, "why")
	fake.socket.close(1000, reason)
	_check_ended(phone, file, reason)


func test_a_bye_that_the_party_ended_ends_the_join() -> void:
	_bye_ends_the_join("ended")


func test_a_bye_that_the_host_is_closing_ends_the_join() -> void:
	_bye_ends_the_join("closing")


## The engine drops a message it reads together with the close, so the close's own words say the bye too.
func _close_alone_ends_the_join(reason: String) -> void:
	var file := FakeSecretFile.new()
	var phone := _seated_at_fake(file)
	fake.socket.close(1000, reason)
	check(reaches(phone, JoinClient.State.FAILED), "ended by the close: state %d" % phone.state())
	eq(phone.problem(), reason, "why")
	_check_ended(phone, file, reason)


func test_a_close_that_says_ended_ends_the_join() -> void:
	_close_alone_ends_the_join("ended")


func test_a_close_that_says_closing_ends_the_join() -> void:
	_close_alone_ends_the_join("closing")


## Only a seated phone is told the party is over: one still joining goes on looking.
func test_a_bye_before_the_welcome_ends_nothing() -> void:
	var phone := facing_fake()
	fake.say(Message.bye("closing"))
	for i in 40:
		tick(TICK_MS)
	eq([phone.state(), phone.problem()], [JoinClient.State.JOINING, ""], "still joining")
	fake.socket.close(1000, "closing")
	check(reaches(phone, JoinClient.State.RECONNECTING), "looks again: state %d" % phone.state())
