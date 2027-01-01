## The party's messages (hello, ask, party, bye) and the refusal party_on: written as the wire text given here, read
## back into their fields, and refused for a missing, wrong or out-of-range field.
extends "res://tests/case.gd"

const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The wire form of a name is the base64 of its UTF-8, worked out by hand: "Leo" is 4C 65 6F.
const LEO := "TGVv"
## "Zoë" is 5A 6F C3 AB; its base64 has a slash.
const ZOE := "Wm/Dqw=="
## The longest wire form: ten "é" (C3 A9) are 20 bytes, 28 characters of base64.
const LONGEST := "w6nDqcOpw6nDqcOpw6nDqcOpw6k="
## 2^31 - 1.
const TOP := 2147483647

## One good message of each new kind. Each test changes, drops or adds one field of them.
const GOOD: Dictionary = {
	"hello": {"name": LEO},
	"ask": {"what": "next", "turn": 4},
	"party": {"turn": 4, "phase": "card", "paused": false, "lead": true, "ready": false, "can_start": false,
		"game": 2, "games": 5, "kind": "rally", "place": 1, "points": 6, "gain": 3, "who": LEO,
		"wc": 7, "ws": 3, "colors": 0},
	"bye": {"reason": "ended"},
}
## Each field with a value of the wrong JSON type.
const WRONG_TYPE: Dictionary = {
	"hello": {"name": 3},
	"ask": {"what": 1, "turn": "4"},
	"party": {"turn": null, "phase": 1, "paused": 0, "lead": "true", "ready": 1, "can_start": "false", "game": [2],
		"games": "5", "kind": null, "place": true, "points": "6", "gain": {}, "who": false,
		"wc": "7", "ws": "3", "colors": "1"},
	"bye": {"reason": 1},
}
## [kind, field, value] just outside each range, or not one of the fixed set.
const BAD_VALUES: Array = [
	["ask", "what", ""], ["ask", "what", "quit"], ["ask", "what", "next "], ["ask", "what", "pick_4"],["ask", "turn", -1],
	["ask", "turn", 2147483648], ["ask", "turn", 1.5],
	["party", "turn", -1], ["party", "turn", 2147483648], ["party", "phase", "paused"], ["party", "phase", "race"],
	["party", "game", -1], ["party", "game", 8], ["party", "games", 0], ["party", "games", 8], ["party", "kind", "golf"],
	["party", "place", -1], ["party", "place", 9], ["party", "points", -1], ["party", "points", 1000],
	["party", "gain", -1], ["party", "gain", 100], ["party", "wc", -2], ["party", "wc", 8],
	["party", "ws", -1], ["party", "ws", 9],
	["bye", "reason", ""], ["bye", "reason", "full"], ["bye", "reason", "closing now"],
]
## [kind, changes] on the edges of the ranges.
const ON_THE_EDGE: Array = [
	["ask", {"turn": 0}], ["ask", {"turn": TOP}],
	["party", {"turn": 0}], ["party", {"turn": TOP}], ["party", {"game": 0}], ["party", {"game": 1, "games": 1}],
	["party", {"game": 7, "games": 7}], ["party", {"place": 0}], ["party", {"place": 8}], ["party", {"points": 0}],
	["party", {"points": 999}], ["party", {"gain": 0}], ["party", {"gain": 99}], ["party", {"kind": ""}],
	["party", {"who": ""}], ["party", {"wc": -1}], ["party", {"wc": 0}],
	["party", {"ws": 0}], ["party", {"ws": 8}], ["party", {"who": LONGEST}], ["hello", {"name": LONGEST}],
	["hello", {"name": ZOE}],
]
## Wire forms no name may have: none, not base64, "<", a zero byte, eleven "W".
const BAD_NAMES: Array[String] = ["", "Leo", "!!!!", "PA==", "AA==", "V1dXV1dXV1dXV1c="]


## The packet of a good message of this kind, with some fields changed or added and one dropped.
func _bytes(kind: String, changes: Dictionary = {}, dropped := "") -> PackedByteArray:
	var data: Dictionary = {"v": 7, "t": kind}
	data.merge(GOOD[kind])
	data.merge(changes, true)
	if dropped != "":
		data.erase(dropped)
	return JSON.stringify(data).to_utf8_buffer()


func _refused_on(packet: PackedByteArray) -> String:
	return Codec.decode(packet).bad_field


## Writes the message, checks the wire text, and reads the text back.
func _round_trip(message: Message, want: String) -> Message:
	var got := Codec.encode(message)
	eq(JSON.parse_string(got), JSON.parse_string(want), "wire text")
	var decoded := Codec.decode(want.to_utf8_buffer())
	eq(decoded.bad_field, "", "bad field of " + want)
	return decoded.message if decoded.message != null else Message.new()


func _party(numbers: Array, texts: Array, flags: Array) -> Message:
	var message := Message.party()
	message.turn = numbers[0]
	message.game = numbers[1]
	message.games = numbers[2]
	message.place = numbers[3]
	message.points = numbers[4]
	message.gain = numbers[5]
	message.phase = texts[0]
	message.kind = texts[1]
	message.who = texts[2]
	message.paused = flags[0]
	message.lead = flags[1]
	message.ready = flags[2]
	message.can_start = flags[3]
	message.colors = 2
	return message


func test_hello() -> void:
	var read := _round_trip(Message.hello(LEO), '{"v":7,"t":"hello","name":"TGVv"}')
	eq([read.type, read.name], ["hello", LEO], "hello")


func test_every_ask() -> void:
	for what: String in ["ready", "unready", "start", "next", "pause", "go_on", "skip", "end", "again", "fresh",
			"pick_0", "pick_1", "pick_2", "pick_3"]:
		var read := _round_trip(Message.ask(what, 12), '{"v":7,"t":"ask","what":"%s","turn":12}' % what)
		eq([read.type, read.what, read.turn], ["ask", what, 12], what)


func test_party_in_every_phase() -> void:
	for phase: String in ["lobby", "card", "game", "results", "board", "end", "reward",
			"goal"]:
		var want := ('{"v":7,"t":"party","turn":1004,"phase":"%s","paused":true,"lead":false,"ready":true,'
				+ '"can_start":false,"game":2,"games":5,"kind":"shape","place":3,"points":7,"gain":2,'
				+ '"who":"Wm/Dqw==","wc":-1,"ws":0,"colors":2}') % phase
		var read := _round_trip(_party([1004, 2, 5, 3, 7, 2], [phase, "shape", ZOE], [true, false, true, false]), want)
		eq(read.colors, 2, "party, the color set")
		eq([read.type, read.turn, read.phase, read.paused, read.lead, read.game, read.games],
				["party", 1004, phase, true, false, 2, 5], "party")
		eq([read.ready, read.can_start], [true, false], "party, the lobby's two")
		eq([read.kind, read.place, read.points, read.gain, read.who], ["shape", 3, 7, 2, ZOE], "party, the rest")


func test_bye() -> void:
	for why: String in ["ended", "closing"]:
		var read := _round_trip(Message.bye(why), '{"v":7,"t":"bye","reason":"%s"}' % why)
		eq([read.type, read.reason], ["bye", why], why)


func test_party_on_is_a_refusal_reason() -> void:
	var read := _round_trip(Message.refused("party_on"), '{"v":7,"t":"refused","reason":"party_on"}')
	eq([read.type, read.reason], ["refused", "party_on"], "party_on")


# bye's reasons are its own: a refusal can't say them, and a bye can't say a refusal's.
func test_a_refusal_does_not_take_a_bye_reason() -> void:
	eq(_refused_on('{"v":7,"t":"refused","reason":"ended"}'.to_utf8_buffer()), "reason", "refused ended")


func test_each_missing_field_is_refused() -> void:
	for kind: String in GOOD:
		eq(_refused_on(_bytes(kind)), "", "control: the good %s" % kind)
		var fields: Dictionary = GOOD[kind]
		for field: String in fields:
			eq(_refused_on(_bytes(kind, {}, field)), field, "%s without %s" % [kind, field])


func test_each_field_of_the_wrong_type_is_refused() -> void:
	for kind: String in WRONG_TYPE:
		var wrong: Dictionary = WRONG_TYPE[kind]
		var fields: Dictionary = GOOD[kind]
		eq(wrong.keys(), fields.keys(), "every field of %s is tried" % kind)
		for field: String in wrong:
			eq(_refused_on(_bytes(kind, {field: wrong[field]})), field, "%s %s" % [kind, field])


func test_each_field_just_outside_its_range_is_refused() -> void:
	for row: Array in BAD_VALUES:
		eq(_refused_on(_bytes(row[0], {row[1]: row[2]})), row[1], str(row))


func test_fields_on_the_edge_of_their_ranges_are_accepted() -> void:
	for row: Array in ON_THE_EDGE:
		eq(_refused_on(_bytes(row[0], row[1])), "", str(row))


func test_a_game_above_the_number_of_games_is_refused() -> void:
	eq(_refused_on(_bytes("party", {"game": 4, "games": 3})), "game", "game 4 of 3")


func test_a_bad_name_is_refused_by_its_field_and_never_shown() -> void:
	for wire in BAD_NAMES:
		if wire != "":
			eq(_refused_on(_bytes("party", {"who": wire})), "who", "who " + wire)
		eq(_refused_on(_bytes("hello", {"name": wire})), "name", "name " + wire)


func test_a_name_that_is_not_in_wire_form_is_refused() -> void:
	eq(_refused_on(_bytes("hello", {"name": "Leo Smith"})), "name", "a plain name")


func test_an_unknown_field_is_refused() -> void:
	for kind: String in GOOD:
		eq(_refused_on(_bytes(kind, {"seat": 1})), "seat", kind)


func test_a_version_4_party_message_is_refused_for_its_version() -> void:
	for kind: String in GOOD:
		eq(_refused_on(_bytes(kind, {"v": 4})), "v", kind)


func _longest_messages() -> Array[Message]:
	var longest: Array[Message] = [
		Message.hello(LONGEST),
		Message.ask("unready", TOP),
		# "false" is one byte longer than "true".
		_party([TOP, 7, 7, 8, 999, 99], ["results", "rally", LONGEST], [false, false, false, false]),
		Message.bye("closing"),
		Message.join_with_secret("f".repeat(32)),
		Message.join_with_code("9999"),
		Message.welcome(8, "f".repeat(32)),
		Message.refused("too_many_attempts"),
		Message.input(TOP, -0.1234567890123456, -0.1234567890123456, 255),
		Message.state(TOP, TOP),
		Message.ping(TOP, false),
		_longest_race(),
		Message.look(PlayerLook.new(7, "antenna", "elephant", "tongue")),
		# The longest hat, animal and face, and every color held.
		Message.looks(PlayerLook.new(7, "antenna", "elephant", "tongue"), "55555555", "33333333", "77777777",
				"77777777"),
		_longest_hand(),
		# Four statues and seven floors with the longest puzzle id the codec takes, 12 letters; the last is double.
		Message.lot(7, ",".join(["statue:aaaaaaaaaaaa", "statue:aaaaaaaaaaaa", "statue:aaaaaaaaaaaa",
				"statue:aaaaaaaaaaaa"]), "aaaaaaaaaaaa3,".repeat(6) + "aaaaaaaaaaaa3x"),
		Message.share(false),
		# The longest a tally can be is held in test_stats_wire.gd: its sender fills it up to the limit.
		Message.tally(TOP, "device", "", {"install": "f".repeat(32), "model": "M".repeat(40)}),
	]
	return longest


## The longest phase, "false" and every number at its most.
func _longest_hand() -> Message:
	var message := Message.hand()
	message.phase = "count"
	message.side = 1
	message.rgb = 16777215
	message.heavy = 2
	return message


## 8 cars, 99 laps, 594 bolts, the last color, and the longest phase ("count").
func _longest_race() -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = "count"
	message.place = 8
	message.of = 8
	message.lap = 99
	message.laps = 99
	message.bolts = 594
	message.color = 7
	return message


## The phase in which sides are picked: the phone takes the message, and it keeps the party's size budget.
func test_the_phase_teams_passes_the_codec_within_256_bytes() -> void:
	var message := _party([TOP, 7, 7, 8, 999, 99], ["teams", "shape", LONGEST], [false, false, false, false])
	var packet := Codec.encode(message).to_utf8_buffer()
	check(packet.size() < 256, "%d bytes" % packet.size())
	eq(_refused_on(packet), "", "taken")
	var decoded := Codec.decode(packet).message
	eq("" if decoded == null else decoded.phase, "teams", "the phase arrives")


func test_the_longest_party_message_of_any_phase_is_at_most_245_bytes() -> void:
	for phase: String in Message.PARTY_PHASES:
		var message := _party([TOP, 7, 7, 8, 999, 99], [phase, "rally", LONGEST], [false, false, false, false])
		var size := Codec.encode(message).to_utf8_buffer().size()
		check(size <= 245, "%s: %d bytes" % [phase, size])


func test_the_longest_message_of_every_kind_stays_under_256_bytes() -> void:
	var kinds: Array[String] = []
	for message in _longest_messages():
		var packet := Codec.encode(message).to_utf8_buffer()
		check(packet.size() < 256, "%s: %d bytes under 256" % [message.type, packet.size()])
		eq(_refused_on(packet), "", "the longest %s is accepted" % message.type)
		kinds.append(message.type)
		print("SIZE %s %d" % [message.type, packet.size()])
	for kind: String in ["hello", "ask", "party", "bye", "join", "welcome", "refused", "input", "state", "ping",
			"race", "look", "looks", "lot", "hand", "share", "tally"]:
		check(kinds.has(kind), "a longest %s is built" % kind)
	eq(Codec.FIELDS.size(), 17, "kinds of message, each measured here")
