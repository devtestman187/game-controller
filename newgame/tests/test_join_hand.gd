## The message "hand", from the host to one phone: on the wire, sent only when it changed, and kept by the phone.
extends "res://tests/join_client_case.gd"

## A held piece's color, #E91E63: 233 x 65536 + 30 x 256 + 99.
const PINK := 15277667
const GOOD_TEXT := '{"v":6,"t":"hand","phase":"race","holding":true,"side":1,"rgb":15277667,"heavy":2}'
const GOOD: Dictionary = {"v": 6, "t": "hand", "phase": "race", "holding": true, "side": 1, "rgb": PINK, "heavy": 2}
const FIELD_NAMES: Array[String] = ["phase", "holding", "side", "rgb", "heavy"]
const BAD_VALUES: Array = [["phase", "card"], ["phase", 1], ["holding", 1], ["side", -1], ["side", 2], ["side", 0.5],
		["rgb", -1], ["rgb", 16777216], ["rgb", "E91E63"], ["heavy", -1], ["heavy", 3]]
const ON_THE_EDGE: Array = [{"side": 0}, {"rgb": 0}, {"rgb": 16777215}, {"heavy": 0}, {"holding": false},
		{"phase": "wait"}, {"phase": "count"}, {"phase": "done"}]


func _hand(phase: String, holding: bool, side: int, rgb: int, heavy: int) -> Message:
	var message := Message.hand()
	message.phase = phase
	message.holding = holding
	message.side = side
	message.rgb = rgb
	message.heavy = heavy
	return message


func _bytes(changes: Dictionary, dropped := "") -> PackedByteArray:
	var data: Dictionary = GOOD.duplicate()
	data.merge(changes, true)
	if dropped != "":
		data.erase(dropped)
	return JSON.stringify(data).to_utf8_buffer()


func _fields(message: Message) -> Array:
	return [] if message == null else [message.phase, message.holding, message.side, message.rgb, message.heavy]


func test_a_hand_is_written_and_read_back() -> void:
	eq(JSON.parse_string(Codec.encode(_hand("race", true, 1, PINK, 2))), JSON.parse_string(GOOD_TEXT), "wire text")
	var decoded := Codec.decode(GOOD_TEXT.to_utf8_buffer())
	eq(decoded.bad_field, "", "bad field")
	eq(_fields(decoded.message), ["race", true, 1, PINK, 2], "fields")


func test_a_hand_with_a_field_missing_or_wrong_is_refused() -> void:
	for field in FIELD_NAMES:
		eq(Codec.decode(_bytes({}, field)).bad_field, field, "without " + field)
	for row: Array in BAD_VALUES:
		eq(Codec.decode(_bytes({row[0]: row[1]})).bad_field, row[0], str(row))
	for changes: Dictionary in ON_THE_EDGE:
		eq(Codec.decode(_bytes(changes)).bad_field, "", str(changes))


## {"v":6, 7; "t":"hand", 11; "phase":"count", 16; "holding":false, 16; "side":1, 9; "rgb":16777215, 15;
## "heavy":2} 10: 84 bytes.
func test_the_longest_hand_is_84_bytes() -> void:
	var packet := Codec.encode(_hand("count", false, 1, 16777215, 2)).to_utf8_buffer()
	eq(packet.size(), 84, "bytes")
	eq(Codec.decode(packet).bad_field, "", "accepted")


func test_two_hands_are_the_same_only_with_every_field_the_same() -> void:
	var one := _hand("race", true, 1, PINK, 2)
	check(one.same_hand(_hand("race", true, 1, PINK, 2)), "the same")
	for other: Message in [_hand("done", true, 1, PINK, 2), _hand("race", false, 1, PINK, 2),
			_hand("race", true, 0, PINK, 2), _hand("race", true, 1, 0, 2), _hand("race", true, 1, PINK, 1)]:
		check(not one.same_hand(other), "differs: %s" % [_fields(other)])


func test_the_host_sends_a_hand_only_when_it_changed() -> void:
	start()
	var heard: Array = []
	var player := seated()
	player.hand_received.connect(func(message: Message) -> void: heard.append(_fields(message)))
	check(player.hand() == null, "none said yet")
	# One object that the caller keeps and changes, as a game does.
	var hand := _hand("race", false, 0, 0, 0)
	check(server.send_hand(1, hand), "the first is sent")
	check(not server.send_hand(1, hand), "unchanged")
	hand.holding = true
	hand.rgb = PINK
	check(server.send_hand(1, hand), "changed")
	check(until(func() -> bool: return heard.size() >= 2), "both arrive")
	eq(heard, [["race", false, 0, 0, 0], ["race", true, 0, PINK, 0]], "heard")
	eq(_fields(player.hand()), ["race", true, 0, PINK, 0], "kept")


func test_a_seat_without_a_player_is_sent_no_hand() -> void:
	start()
	check(not server.send_hand(1, _hand("race", false, 0, 0, 0)), "nobody there")


func test_a_phone_that_comes_back_is_told_its_hand_again() -> void:
	start()
	var player := seated()
	var hand := _hand("race", true, 1, PINK, 1)
	check(server.send_hand(1, hand), "sent")
	check(until(func() -> bool: return player.hand() != null), "arrives")
	player.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "gone")
	eq(player.start(LOOPBACK, server.port()), OK, "back")
	check(reaches(player, JoinClient.State.PLAYING), "seated again")
	check(player.hand() == null, "nothing kept from before")
	check(server.send_hand(1, hand), "the same hand, on a new connection")
	check(until(func() -> bool: return player.hand() != null), "arrives again")
