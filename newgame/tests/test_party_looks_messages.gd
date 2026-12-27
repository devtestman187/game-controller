## The looks over a real server: a phone's wish reaches the party, two wishes at once, the lobby only, and the phone's
## client taking the answer. Hats by their place: none 0, antenna 1, bow 2, cap 3. Joining gives color 0 and color 1
## with no hat: a bear and a cat.
extends "res://tests/party_host_case.gd"

const JoinClient := preload("res://scripts/join/join_client.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
## Pictures, each as long as the gap between two messages, so that whatever is waiting to be sent has been.
const SETTLE_PICTURES := 6


func _settle() -> void:
	for i in SETTLE_PICTURES:
		picture()


func _looks_of(client: Client) -> Array[Message]:
	var found: Array[Message] = []
	for text in client.messages:
		var message := Codec.decode(text.to_utf8_buffer()).message
		if message != null and message.type == Message.LOOKS:
			found.append(message)
	return found


## Color, hat, animal and heads of the last looks this phone has; empty when it has none.
func _last(client: Client) -> Array:
	var all := _looks_of(client)
	if all.is_empty():
		return []
	return [all[-1].color, all[-1].hat, all[-1].animal, all[-1].heads]


func _say_look(client: Client, color: int, hat: String) -> void:
	client.socket.send_text(Codec.encode(Message.look(PlayerLook.new(color, hat))))
	client.poll()


func _look_of(number: int) -> Array:
	var player := hosting.party.player(number)
	return [player.look.color, player.look.hat, player.look.animal]


func test_a_welcome_is_followed_by_looks() -> void:
	open_room(2)
	_settle()
	eq(_last(clients[0]), [0, "none", "bear", "00------"], "phone 1")
	eq(_last(clients[1]), [1, "none", "cat", "00------"], "phone 2")


func test_a_seated_phones_wish_reaches_the_party_and_everybody_hears() -> void:
	open_room(2)
	_settle()
	_say_look(clients[0], 3, "bow")
	_settle()
	eq(_look_of(1), [3, "bow", "dog"], "the party")
	eq(_last(clients[0]), [3, "bow", "dog", "-0-2----"], "the asker")
	eq(_last(clients[1]), [1, "none", "cat", "-0-2----"], "the other")


func test_a_wish_for_a_taken_color_changes_nothing_and_the_answer_shows_who_has_it() -> void:
	open_room(2)
	_settle()
	var before := [_looks_of(clients[0]).size(), _looks_of(clients[1]).size()]
	_say_look(clients[0], 1, "cap")
	_settle()
	eq(_look_of(1), [0, "none", "bear"], "unchanged")
	eq(_last(clients[0]), [0, "none", "bear", "00------"], "color 1 is phone 2's, with no hat")
	eq(_looks_of(clients[0]).size() - int(before[0]), 1, "the asker is answered once")
	eq(_looks_of(clients[1]).size() - int(before[1]), 0, "the other hears nothing")


## The server reads phone 1's connection first, so its wish is the one that counts.
func test_two_wishes_for_one_color_in_one_step_give_it_to_the_first_read_and_answer_both() -> void:
	open_room(2)
	_settle()
	var before := [_looks_of(clients[0]).size(), _looks_of(clients[1]).size()]
	_say_look(clients[1], 5, "cap")
	_say_look(clients[0], 5, "bow")
	OS.delay_msec(LINE_MS)
	tick(RACE_PICTURE_MS)
	_settle()
	eq(_look_of(1), [5, "bow", "elephant"], "phone 1 has it")
	eq(_look_of(2), [1, "none", "cat"], "phone 2 keeps theirs")
	eq(_last(clients[0]), [5, "bow", "elephant", "-0---2--"], "phone 1")
	eq(_last(clients[1]), [1, "none", "cat", "-0---2--"], "phone 2")
	eq(_looks_of(clients[0]).size() - int(before[0]), 1, "phone 1 is answered")
	eq(_looks_of(clients[1]).size() - int(before[1]), 1, "phone 2 is answered")


func test_a_wish_during_a_party_is_refused_and_answered_and_one_in_the_next_lobby_counts() -> void:
	open_room(2)
	_settle()
	check(screen(Asks.What.START), "started")
	_settle()
	var before := _looks_of(clients[1]).size()
	_say_look(clients[1], 4, "cap")
	_settle()
	eq(_look_of(2), [1, "none", "cat"], "ignored")
	eq(_looks_of(clients[1]).size() - before, 1, "and answered once")
	eq(_last(clients[1]), [1, "none", "cat", "00------"], "with the look they have")
	eq(clients[1].state(), WebSocketPeer.STATE_OPEN, "not turned away")
	check(screen(Asks.What.END), "ended")
	check(screen(Asks.What.FRESH), "new party")
	var secret := first_answer(clients[1]).secret
	drop(clients[1], 2)
	var back := arrive(Codec.encode(Message.join_with_secret(secret)))
	_settle()
	eq(_last(back), [1, "none", "cat", "00------"], "their own look, after the welcome")
	_say_look(back, 4, "cap")
	_settle()
	eq(_look_of(2), [4, "cap", "frog"], "counts now")


func test_a_phone_back_during_a_party_is_told_its_look() -> void:
	open_room(2)
	_settle()
	_say_look(clients[1], 6, "party")
	_settle()
	var secret := first_answer(clients[1]).secret
	check(screen(Asks.What.START), "started")
	drop(clients[1], 2)
	var back := arrive(Codec.encode(Message.join_with_secret(secret)))
	_settle()
	eq(_last(back), [6, "party", "lion", "0-----5-"], "the party hat is the sixth hat")


## The phone page's client has no use for looks yet; it must not take one for a bad message.
func test_the_phones_client_stays_seated_when_looks_arrive() -> void:
	open_room(1)
	var phone := JoinClient.new()
	tree.root.add_child(phone)
	var messages: Array[String] = []
	phone.party_received.connect(func(message: Message) -> void: messages.append(message.phase))
	eq(phone.start(LOOPBACK, server.port(), server.code()), OK, "started")
	for i in MOST_PICTURES:
		if phone.state() == JoinClient.State.PLAYING and hosting.party.players.size() == 2:
			break
		phone.step(TICK_MS)
		tick(TICK_MS)
	for i in SETTLE_PICTURES * 4:
		phone.step(RACE_PICTURE_MS / 4)
		tick(RACE_PICTURE_MS / 4)
	eq(phone.state(), JoinClient.State.PLAYING, "still seated")
	eq(phone.problem(), "", "no problem")
	check(not messages.is_empty(), "and it has the party")
	tree.root.remove_child(phone)
	phone.free()
