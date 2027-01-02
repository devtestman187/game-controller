## The phone's side of the party: it says its name, asks, and keeps the host's last word on the party.
extends "res://tests/join_client_case.gd"

## "Zoë" is 5A 6F C3 AB in UTF-8; "Max" is 4D 61 78. Their base64, worked out by hand.
const ZOE_HELLO := '{"v":7,"t":"hello","name":"Wm/Dqw=="}'
const MAX_HELLO := '{"v":7,"t":"hello","name":"TWF4"}'
## "O'Neil" with the straight apostrophe is 4F 27 4E 65 69 6C in UTF-8; its base64, worked out by hand.
const O_NEIL_HELLO := '{"v":7,"t":"hello","name":"TydOZWls"}'
## "Player 1" is 50 6C 61 79 65 72 20 31; its base64, worked out by hand.
const PLAYER_1 := "UGxheWVyIDE="
const PLAYER_1_HELLO := '{"v":7,"t":"hello","name":"UGxheWVyIDE="}'


func _welcomed(player: JoinClient) -> void:
	fake.say(Message.welcome(1, secret_text()))
	check(reaches(player, JoinClient.State.PLAYING), "seated")


## What the fake host heard, joins, pings and the share (test_stats_phone.gd's) aside, after the line has been quiet a moment.
func _said() -> Array[String]:
	for i in 40:
		tick(5)
	var said: Array[String] = []
	for packet in fake.heard:
		if not ['"t":"join"', '"t":"ping"', '"t":"share"'].any(func(t: String) -> bool: return packet.contains(t)):
			said.append(packet)
	return said


func _party_at(turn: int) -> Message:
	var message := Message.party()
	message.turn = turn
	message.phase = "lobby"
	message.games = 5
	return message


func test_hello_follows_every_welcome() -> void:
	var player := facing_fake()
	check(player.set_player_name("  Zoë "), "name taken")
	_welcomed(player)
	eq(_said(), [ZOE_HELLO] as Array[String], "after the first welcome")
	fake.socket.close()
	check(reaches(player, JoinClient.State.RECONNECTING), "notices")
	check(reaches(player, JoinClient.State.JOINING), "joins again")
	fake.heard.clear()
	_welcomed(player)
	eq(_said(), [ZOE_HELLO] as Array[String], "after the second welcome")


func test_no_hello_without_a_name() -> void:
	var player := facing_fake()
	_welcomed(player)
	eq(_said(), [] as Array[String], "nothing said")


func test_a_name_changed_while_seated_is_said_once() -> void:
	var player := facing_fake()
	_welcomed(player)
	check(player.set_player_name("Zoë"), "name taken")
	check(player.set_player_name("Zoë "), "same name again")
	check(player.set_player_name("Max"), "new name")
	eq(_said(), [ZOE_HELLO, MAX_HELLO] as Array[String], "each change once")


## An iPhone's curly apostrophe goes over the wire as the straight one.
func test_a_curly_apostrophe_is_said_straight() -> void:
	var player := facing_fake()
	_welcomed(player)
	check(player.set_player_name("O\u2019Neil"), "name taken")
	eq(_said(), [O_NEIL_HELLO] as Array[String], "said with the straight apostrophe")


## An emoji is not a letter the rules allow: refused on the phone, nothing sent.
func test_an_emoji_name_is_refused_and_not_sent() -> void:
	var player := facing_fake()
	_welcomed(player)
	check(not player.set_player_name("Leo\U0001F600"), "emoji refused")
	eq(_said(), [] as Array[String], "nothing said")


func test_a_refused_name_changes_nothing() -> void:
	var player := facing_fake()
	_welcomed(player)
	check(player.set_player_name("Max"), "name taken")
	check(not player.set_player_name("Maximiliano"), "11 characters")
	check(not player.set_player_name("Max!"), "a sign")
	eq(_said(), [MAX_HELLO] as Array[String], "only the good one")


## The host knows a phone without a name as "Player N"; the phone is told its seat, and shows and says the same.
func test_without_a_name_the_phone_is_player_and_its_seat() -> void:
	var player := facing_fake()
	eq(player.wire_name(), "", "no seat yet")
	_welcomed(player)
	eq(player.wire_name(), PLAYER_1, "seat 1")


func test_a_cleared_name_is_said_as_the_number_name() -> void:
	var player := facing_fake()
	_welcomed(player)
	check(player.set_player_name("Max"), "name taken")
	check(player.set_player_name("  "), "no name is allowed")
	eq(player.wire_name(), PLAYER_1, "shown")
	eq(_said(), [MAX_HELLO, PLAYER_1_HELLO] as Array[String], "the host is told")


func test_a_name_cleared_before_the_welcome_is_said_after_it() -> void:
	var player := facing_fake()
	check(player.set_player_name(""), "no name is allowed")
	_welcomed(player)
	eq(_said(), [PLAYER_1_HELLO] as Array[String], "as the host may still hold an old one")


func test_asks_while_seated() -> void:
	var player := facing_fake()
	check(not player.ask("ready", 7), "not seated yet")
	_welcomed(player)
	check(player.ask("ready", 7), "asked")
	eq(_said(), ['{"v":7,"t":"ask","what":"ready","turn":7}'] as Array[String], "heard")


## The host takes an ask it cannot read as a bad message and drops the player, so none is sent.
func test_an_impossible_ask_is_not_sent() -> void:
	var player := facing_fake()
	_welcomed(player)
	check(not player.ask("dance", 1), "unknown what")
	check(not player.ask("ready", -1), "turn below 0")
	check(not player.ask("ready", 2147483648), "turn past the limit")
	eq(_said(), [] as Array[String], "nothing said")


func test_the_last_party_message_is_kept_and_signalled() -> void:
	var player := facing_fake()
	_welcomed(player)
	var turns: Array[int] = []
	player.party_received.connect(func(message: Message) -> void: turns.append(message.turn))
	check(player.party() == null, "none yet")
	fake.say(_party_at(4))
	fake.say(_party_at(5))
	check(until(func() -> bool: return turns.size() >= 2), "both arrive")
	eq(turns, [4, 5] as Array[int], "signals")
	eq(player.party().turn if player.party() != null else -1, 5, "the last one")
	eq(player.state(), JoinClient.State.PLAYING, "still seated")


func test_a_party_message_before_the_welcome_changes_nothing() -> void:
	var player := facing_fake()
	fake.say(_party_at(4))
	for i in 40:
		tick(5)
	check(player.party() == null, "not kept")
	eq(player.state(), JoinClient.State.JOINING, "still joining")


func test_a_join_to_another_host_shows_no_old_party() -> void:
	var player := facing_fake()
	_welcomed(player)
	fake.say(_party_at(4))
	check(until(func() -> bool: return player.party() != null), "arrives")
	eq(player.start(LOOPBACK, 1), OK, "another host")
	check(player.party() == null, "gone at once")


## A new host at the same address answers the join: the old party is not its own.
func test_a_new_welcome_starts_without_a_party() -> void:
	var player := facing_fake()
	_welcomed(player)
	fake.say(_party_at(4))
	check(until(func() -> bool: return player.party() != null), "arrives")
	fake.socket.close()
	check(reaches(player, JoinClient.State.JOINING), "joins again")
	_welcomed(player)
	check(player.party() == null, "none until the host says it")


func test_the_lot_is_kept_and_said() -> void:
	var player := facing_fake()
	var said: Array[int] = []
	player.lot_received.connect(func(message: Message) -> void: said.append(message.count))
	_welcomed(player)
	check(player.lot() == null, "none before the host says it")
	fake.say(Message.lot(5, "car,statue:house,cup,car", "-3,house2"))
	check(until(func() -> bool: return player.lot() != null), "arrives")
	if player.lot() == null:
		return
	eq([player.lot().count, player.lot().won, said], [5, "car,statue:house,cup,car", [5] as Array[int]], "lot")
	eq(player.lot().floors, "-3,house2", "floors")
	fake.socket.close()
	check(reaches(player, JoinClient.State.JOINING), "joins again")
	_welcomed(player)
	check(player.lot() == null, "forgotten on a new welcome")
