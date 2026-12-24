## Race messages: the host's state for a phone, one flat message with seven checked fields.
extends "res://tests/case.gd"

const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")

## A race message that every field accepts. Each test changes or drops one field of it.
const GOOD: Dictionary = {"v": 3, "t": "race", "phase": "race", "place": 2, "of": 3, "lap": 1, "laps": 3, "bolts": 4, "color": 1}
const GOOD_TEXT := '{"v":3,"t":"race","phase":"race","place":2,"of":3,"lap":1,"laps":3,"bolts":4,"color":1}'
## Every field at its largest value: 4 places, 99 laps, 6 bolts a lap for 99 laps is 594 bolts, seat color 3.
const LARGEST_TEXT := '{"v":3,"t":"race","phase":"race","place":4,"of":4,"lap":99,"laps":99,"bolts":594,"color":3}'
const FIELD_NAMES: Array[String] = ["phase", "place", "of", "lap", "laps", "bolts", "color"]
## Each field with a value of the wrong JSON type.
const WRONG_TYPE: Dictionary = {"phase": 1, "place": "2", "of": "3", "lap": true, "laps": "3", "bolts": [4], "color": null}
## [field, value] pairs just outside each range.
const OUT_OF_RANGE: Array = [["place", 0], ["place", 5], ["of", 0], ["of", 5], ["lap", -1], ["laps", 0],
		["laps", 100], ["bolts", -1], ["bolts", 595], ["color", -1], ["color", 4]]
## Changes that sit on the edges of their ranges and must be accepted.
const ON_THE_EDGE: Array = [{"place": 1, "of": 1}, {"place": 4, "of": 4}, {"lap": 0}, {"laps": 1, "lap": 0},
		{"laps": 99}, {"bolts": 0}, {"bolts": 594}, {"color": 0}, {"color": 3}, {"lap": 3, "laps": 3}]


## The packet text with some fields changed and some dropped, as bytes.
func _bytes(changes: Dictionary, dropped := "") -> PackedByteArray:
	var data: Dictionary = GOOD.duplicate()
	data.merge(changes, true)
	if dropped != "":
		data.erase(dropped)
	return JSON.stringify(data).to_utf8_buffer()


## The field the codec refused, or "" when it accepted the packet.
func _refused_on(packet: PackedByteArray) -> String:
	return Codec.decode(packet).bad_field


func test_race_good_text_reads_back_into_its_fields() -> void:
	var decoded := Codec.decode(GOOD_TEXT.to_utf8_buffer())
	eq(decoded.bad_field, "", "bad field of the good race text")
	var message := decoded.message if decoded.message != null else Message.new()
	eq([message.type, message.phase, message.place, message.of, message.lap, message.laps, message.bolts, message.color],
			["race", "race", 2, 3, 1, 3, 4, 1], "race fields")


func test_race_message_writes_the_wire_text() -> void:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = "race"
	message.place = 2
	message.of = 3
	message.lap = 1
	message.laps = 3
	message.bolts = 4
	message.color = 1
	eq(JSON.parse_string(Codec.encode(message)), JSON.parse_string(GOOD_TEXT), "race wire text")


func test_race_every_phase_is_accepted() -> void:
	for phase: String in ["wait", "count", "race", "done"]:
		eq(_refused_on(_bytes({"phase": phase})), "", "phase " + phase)


func test_race_unknown_phase_is_refused() -> void:
	eq(_refused_on(_bytes({})), "", "control: the good packet is accepted")
	eq(_refused_on(_bytes({"phase": "finish"})), "phase", "phase finish")


func test_race_each_missing_field_is_refused() -> void:
	eq(_refused_on(_bytes({})), "", "control: the good packet is accepted")
	for field: String in FIELD_NAMES:
		eq(_refused_on(_bytes({}, field)), field, "missing " + field)


func test_race_each_field_of_the_wrong_type_is_refused() -> void:
	eq(_refused_on(_bytes({})), "", "control: the good packet is accepted")
	for field: String in WRONG_TYPE:
		var changes: Dictionary = {field: WRONG_TYPE[field]}
		eq(_refused_on(_bytes(changes)), field, "wrong type of " + field)


func test_race_fractional_count_is_refused() -> void:
	eq(_refused_on(_bytes({"place": 1.5})), "place", "place 1.5")


func test_race_each_field_just_outside_its_range_is_refused() -> void:
	eq(_refused_on(_bytes({})), "", "control: the good packet is accepted")
	for pair: Array in OUT_OF_RANGE:
		var changes: Dictionary = {pair[0]: pair[1]}
		eq(_refused_on(_bytes(changes)), pair[0], "%s = %s" % [pair[0], str(pair[1])])


func test_race_fields_on_the_edge_of_their_ranges_are_accepted() -> void:
	for changes: Dictionary in ON_THE_EDGE:
		eq(_refused_on(_bytes(changes)), "", "edge " + str(changes))


func test_race_place_above_of_is_refused() -> void:
	eq(_refused_on(_bytes({})), "", "control: the good packet is accepted")
	eq(_refused_on(_bytes({"place": 3, "of": 2})), "place", "place 3 of 2")


func test_race_lap_above_laps_is_refused() -> void:
	eq(_refused_on(_bytes({})), "", "control: the good packet is accepted")
	eq(_refused_on(_bytes({"lap": 4, "laps": 3})), "lap", "lap 4 of 3")


func test_race_largest_values_fit_under_256_bytes() -> void:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = "race"
	message.place = 4
	message.of = 4
	message.lap = 99
	message.laps = 99
	message.bolts = 594
	message.color = 3
	var packet := Codec.encode(message).to_utf8_buffer()
	eq(JSON.parse_string(packet.get_string_from_utf8()), JSON.parse_string(LARGEST_TEXT), "largest race wire text")
	# About 91 bytes by hand; the limit is the 256 bytes the packet is checked against.
	check(packet.size() < 256, "size %d under 256" % packet.size())
	eq(_refused_on(packet), "", "the largest race message is accepted")
