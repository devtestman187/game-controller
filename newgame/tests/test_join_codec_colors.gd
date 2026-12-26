## The party message's "colors": the host's player color set, a whole number 0 to 2, and required.
extends "res://tests/case.gd"

const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")

## A good party message without "colors".
const PARTY := {"v": 6, "t": "party", "turn": 4, "phase": "card", "paused": false, "lead": true, "ready": false,
	"can_start": false, "game": 2, "games": 5, "kind": "rally", "place": 1, "points": 6, "gain": 3, "who": "",
	"wc": -1, "ws": 0}
## Missing is tried apart. Each is no set, or no whole number.
const BAD: Array = [-1, 3, 1.5, "1", true, null, [1]]
## The longest wire form of a name (ten "é"), and 2^31 - 1.
const LONGEST := "w6nDqcOpw6nDqcOpw6nDqcOpw6k="
const TOP := 2147483647


func _packet(changes: Dictionary) -> PackedByteArray:
	var data := PARTY.duplicate()
	data.merge(changes, true)
	return JSON.stringify(data).to_utf8_buffer()


func test_each_set_is_written_and_read_back() -> void:
	for set_number: int in [0, 1, 2]:
		var decoded := Codec.decode(_packet({"colors": set_number}))
		eq(decoded.bad_field, "", "set %d is taken" % set_number)
		if decoded.message == null:
			continue
		eq(decoded.message.colors, set_number, "read back")
		var wire: Dictionary = JSON.parse_string(Codec.encode(decoded.message))
		eq(wire.get("colors"), float(set_number), "written")


func test_a_party_message_without_it_is_refused() -> void:
	eq(Codec.decode(_packet({})).bad_field, "colors", "missing")


func test_a_wrong_value_is_refused() -> void:
	for value: Variant in BAD:
		eq(Codec.decode(_packet({"colors": value})).bad_field, "colors", "colors " + str(value))


func test_the_longest_party_message_stays_under_256_bytes() -> void:
	var message := Message.party()
	message.turn = TOP
	message.phase = "results"
	message.game = 7
	message.games = 7
	message.kind = "rally"
	message.place = 8
	message.points = 999
	message.gain = 99
	message.who = LONGEST
	message.wc = 7
	message.ws = 8
	message.colors = 2
	var text := Codec.encode(message)
	check(text.contains('"colors":2'), "it carries the set")
	check(text.to_utf8_buffer().size() < 256, "%d bytes" % text.to_utf8_buffer().size())
	eq(Codec.decode(text.to_utf8_buffer()).bad_field, "", "and is accepted")
	print("SIZE party %d" % text.to_utf8_buffer().size())
