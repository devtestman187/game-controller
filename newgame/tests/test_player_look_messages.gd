## Version 6 of the join messages: a look and the host's looks carry animal and face, an unknown value falls back and
## closes nothing, and the longest messages stay within 256 bytes.
extends "res://tests/case.gd"

const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


func _decoded(data: Dictionary) -> Message:
	var decoded := Codec.decode(JSON.stringify(data).to_utf8_buffer())
	eq(decoded.bad_field, "", "taken: %s" % data)
	return decoded.message if decoded.message != null else Message.new()


func _look_data(changes: Dictionary) -> Dictionary:
	var data := {"v": 7, "t": "look", "color": 5, "hat": "cap", "animal": "frog", "face": "wink"}
	data.merge(changes, true)
	return data


func _looks_data(changes: Dictionary) -> Dictionary:
	var data := {"v": 7, "t": "looks", "color": 2, "hat": "cap", "animal": "bunny", "face": "smile",
		"heads": "0-5----1", "animals": "4-2----7", "faces": "1-0----3", "picks": "--------"}
	data.merge(changes, true)
	return data


func test_the_version_is_6() -> void:
	eq(Codec.VERSION, 7, "version")
	var old := Codec.decode('{"v":5,"t":"ping","id":1,"reply":false}'.to_utf8_buffer())
	eq(old.bad_field, "v", "version 5 is refused for its version")


func test_a_look_carries_animal_and_face() -> void:
	var message := Message.look(PlayerLook.new(7, "antenna", "frog", "wink"))
	var want := '{"v":7,"t":"look","color":7,"hat":"antenna","animal":"frog","face":"wink"}'
	eq(JSON.parse_string(Codec.encode(message)), JSON.parse_string(want), "wire")
	var back := _decoded(JSON.parse_string(want))
	eq([back.color, back.hat, back.animal, back.face], [7, "antenna", "frog", "wink"], "read back")


func test_the_looks_carry_every_holder_s_animal_and_face() -> void:
	var own := PlayerLook.new(2, "cap", "bunny", "smile")
	var message := Message.looks(own, "0-5----1", "--------", "4-2----7", "1-0----3")
	eq(JSON.parse_string(Codec.encode(message)), JSON.parse_string(JSON.stringify(_looks_data({}))), "wire")
	var back := _decoded(_looks_data({}))
	eq([back.animal, back.face, back.animals, back.faces], ["bunny", "smile", "4-2----7", "1-0----3"], "read back")


func test_unknown_values_in_a_look_fall_back() -> void:
	# Color 5 is the elephant's.
	for bad: Variant in ["horse", "", 3, null]:
		var back := _decoded(_look_data({"hat": bad, "animal": bad, "face": bad}))
		eq([back.hat, back.animal, back.face], ["none", "elephant", "smile"], str(bad))
	var ears := _decoded(_look_data({"hat": "ears"}))
	eq([ears.hat, ears.animal, ears.face], ["none", "bear", "wink"], "the old ears")


func test_unknown_values_in_the_looks_fall_back() -> void:
	var back := _decoded(_looks_data({"hat": "helmet", "animal": "horse", "face": "frown",
		"heads": "6-x----1", "animals": "9-z----7", "faces": "8- ----3"}))
	eq([back.hat, back.animal, back.face], ["none", "bunny", "smile"], "own")
	# A held color with an unknown hat stays held, with no hat; an unknown animal or face is the color's.
	eq([back.heads, back.animals, back.faces], ["0-0----1", "------" + "-7", "------" + "-3"], "marks")


func test_a_look_of_the_wrong_length_is_still_refused() -> void:
	for field: String in ["heads", "animals", "faces"]:
		var data := _looks_data({field: "0000000"})
		eq(Codec.decode(JSON.stringify(data).to_utf8_buffer()).bad_field, field, field)


## The longest of each: "antenna", "elephant", "tongue" (6 letters, as "googly"), and all eight colors held. By hand:
## {"v":7, 7; "t":"looks", 12; "color":7, 10; "hat":"antenna", 16; "animal":"elephant", 20; "face":"tongue", 16;
## "heads", 19; "animals", 21; "faces", 19; "picks"} 19.
func test_the_longest_looks_are_159_bytes() -> void:
	var own := PlayerLook.new(7, "antenna", "elephant", "tongue")
	var message := Message.looks(own, "55555555", "33333333", "77777777", "77777777")
	var packet := Codec.encode(message).to_utf8_buffer()
	eq(packet.size(), 159, "bytes")
	eq(Codec.decode(packet).bad_field, "", "accepted")
	check(packet.size() <= Codec.MAX_BYTES, "within the limit")


## "ws" is the seat of the player "who" names.
func test_who_seat_is_a_seat_or_nobody() -> void:
	var data := {"v": 7, "t": "party", "turn": 1, "phase": "card", "paused": true, "lead": false, "ready": false,
		"can_start": false, "game": 1, "games": 3, "kind": "rally", "place": 0, "points": 0, "gain": 0, "who": "",
		"wc": -1, "ws": 8, "colors": 0}
	eq(_decoded(data).ws, 8, "the last seat")
	for bad: Variant in [-1, 9, 1.5, "2"]:
		data["ws"] = bad
		eq(Codec.decode(JSON.stringify(data).to_utf8_buffer()).bad_field, "ws", str(bad))
	data.erase("ws")
	eq(Codec.decode(JSON.stringify(data).to_utf8_buffer()).bad_field, "ws", "missing")
