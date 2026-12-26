## The town's messages (look from a phone; looks and lot from the host): there and back, and every limit.
extends "res://tests/case.gd"

const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Limits := preload("res://scripts/limits.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## heads: one character a color, the holder's hat as its place in the pickable hats (none 0 to the sixth, 5), or "-".
const HEADS := "0-5----1"
## One good message of each new kind. "cap" is a pickable hat; 3 rewards are 3 entries, newest first.
const GOOD: Dictionary = {
	"look": {"color": 2, "hat": "cap", "animal": "frog", "face": "wink"},
	"looks": {"color": 2, "hat": "cap", "animal": "bunny", "face": "smile", "heads": HEADS, "animals": "4-2----7",
		"faces": "1-0----3", "picks": "01-23---"},
	"lot": {"count": 3, "won": "cup,statue:house,car", "floors": "lighthouse3,-1,boat2", "group": 2},
}
## A hat, animal or face of the wrong type is not here: it falls back (test_player_look_messages.gd).
const WRONG_TYPE: Dictionary = {
	"look": {"color": "2"},
	"looks": {"color": true, "heads": 8, "animals": 2, "faces": null, "picks": 1},
	"lot": {"count": "3", "won": ["cup"], "floors": ["-1"], "group": "1"},
}
## [kind, field, value] just outside a limit, or not one of the fixed set. 8 colors are 0 to 7; a party has at
## most 7 games, so 7 rewards; a puzzle id is 1 to 12 small letters.
const BAD_VALUES: Array = [
	["look", "color", -1], ["look", "color", 8], ["look", "color", 1.5],
	["looks", "color", -1], ["looks", "color", 8],
	["looks", "heads", ""], ["looks", "heads", "-------"], ["looks", "heads", "---------"],
	["looks", "animals", ""], ["looks", "animals", "---------"], ["looks", "faces", "-------"],
	["looks", "picks", ""], ["looks", "picks", "-------"], ["looks", "picks", "---------"],
	["looks", "picks", "------4-"], ["looks", "picks", "------x-"],
	["lot", "count", -1], ["lot", "count", 8], ["lot", "count", 2.5],
	["lot", "won", "cup,car,boat"], ["lot", "won", "cup,car,statue"], ["lot", "won", "cup,car,statue:"],
	["lot", "won", "cup,car,statue:House"], ["lot", "won", "cup,car,statue:aaaaaaaaaaaaa"],
	["lot", "won", "cup,car,cup:house"], ["lot", "won", "cup,car,"], ["lot", "won", "cup, car,cup"],
	# Floors: at most 7 entries of a puzzle id or "-" and 1 to 3 stars; only the last may end in "x".
	["lot", "floors", "-1,-1,-1,-1,-1,-1,-1,-1"], ["lot", "floors", "-4"], ["lot", "floors", "-0"],
	["lot", "floors", "lighthouse"], ["lot", "floors", "3"], ["lot", "floors", "-1,"], ["lot", "floors", "-1, -2"],
	["lot", "floors", "-1x,-2"], ["lot", "floors", "-1,-2x,-3"], ["lot", "floors", "-1xx"],
	["lot", "group", -1], ["lot", "group", 3], ["lot", "group", 1.5],
	["lot", "floors", "House3"], ["lot", "floors", "aaaaaaaaaaaaa3"], ["lot", "floors", "-3;-2"],
]
## [kind, changes] on the edges. The number of entries is the count, and never above the newest 4.
const ON_THE_EDGE: Array = [
	["look", {"color": 0}], ["look", {"color": 7}], ["look", {"hat": "ears"}], ["look", {"hat": "antenna"}],
	["looks", {"heads": "--------"}], ["looks", {"heads": "01234500"}],
	["looks", {"picks": "--------"}], ["looks", {"picks": "01230123"}],
	["lot", {"count": 0, "won": ""}], ["lot", {"count": 1, "won": "statue:a"}],
	["lot", {"count": 1, "won": "statue:aaaaaaaaaaaa"}],
	["lot", {"count": 4, "won": "cup,car,cup,car"}], ["lot", {"count": 7, "won": "cup,car,cup,car"}],
	["lot", {"floors": ""}], ["lot", {"floors": "-1"}], ["lot", {"floors": "aaaaaaaaaaaa3x"}],
	["lot", {"floors": "-1,-2,-3,a1,b2,c3,-1x"}],
]
## [count, won] whose number of entries does not fit the count.
const WRONG_NUMBER: Array = [[0, "cup"], [1, ""], [3, "cup,car"], [2, "cup,car,cup"], [5, "cup,car,cup"],
	[5, "cup,car,cup,car,cup"], [7, "cup,car,cup,car,cup,car,cup"]]


func _bytes(kind: String, changes: Dictionary = {}, dropped := "") -> PackedByteArray:
	var data: Dictionary = {"v": 6, "t": kind}
	data.merge(GOOD[kind])
	data.merge(changes, true)
	if dropped != "":
		data.erase(dropped)
	return JSON.stringify(data).to_utf8_buffer()


func _refused_on(packet: PackedByteArray) -> String:
	return Codec.decode(packet).bad_field


func _round_trip(message: Message, want: String) -> Message:
	eq(JSON.parse_string(Codec.encode(message)), JSON.parse_string(want), "wire text")
	var decoded := Codec.decode(want.to_utf8_buffer())
	eq(decoded.bad_field, "", "bad field of " + want)
	return decoded.message if decoded.message != null else Message.new()


func test_look() -> void:
	var read := _round_trip(Message.look(PlayerLook.new(7, "antenna")),
			'{"v":6,"t":"look","color":7,"hat":"antenna","animal":"dino","face":"smile"}')
	eq([read.type, read.color, read.hat], ["look", 7, "antenna"], "look")


func test_looks() -> void:
	var read := _round_trip(Message.looks(PlayerLook.new(2, "cap"), HEADS, "0-1----3"),
			'{"v":6,"t":"looks","color":2,"hat":"cap","animal":"bunny","face":"smile","heads":"0-5----1",'
			+ '"animals":"--------","faces":"--------","picks":"0-1----3"}')
	eq([read.type, read.color, read.hat, read.heads, read.picks], ["looks", 2, "cap", HEADS, "0-1----3"], "looks")


func test_looks_without_picks_says_that_nobody_picked() -> void:
	eq(Message.looks(PlayerLook.new(2, "cap"), HEADS).picks, "--------", "nobody")


func test_lot() -> void:
	var floors := "lighthouse3,-1,castle2,-3,boat1,-2,rocket3x"
	var read := _round_trip(Message.lot(6, "statue:lighthouse,cup,car,cup", floors),
			'{"v":6,"t":"lot","count":6,"won":"statue:lighthouse,cup,car,cup","floors":"%s","group":0}' % floors)
	eq([read.type, read.count, read.won, read.floors], ["lot", 6, "statue:lighthouse,cup,car,cup", floors], "lot")


## 7 entries of `id`, the last one double, and four statues of it in "won".
func _longest_lot(id: String) -> int:
	var won: Array[String] = []
	won.resize(4)
	won.fill("statue:" + id)
	var entries: Array[String] = []
	entries.resize(7)
	entries.fill(id + "3")
	var message := Message.lot(7, ",".join(won), ",".join(entries) + "x", 2)
	var packet := Codec.encode(message).to_utf8_buffer()
	eq(_refused_on(packet), "", "accepted: " + id)
	return packet.size()


## Around the values are 58 bytes (10 of them `,"group":2`). 12 letters: won is 4 x 19 + 3 commas = 79, floors 7 x 13 + 6 commas + "x" = 98.
## "lighthouse": won is 4 x 17 + 3 = 71, floors 7 x 11 + 6 + 1 = 84.
func test_the_longest_lot_is_under_256_bytes() -> void:
	var longest := _longest_lot("aaaaaaaaaaaa")
	eq(longest, 235, "58 + 79 + 98")
	check(longest <= Codec.MAX_BYTES, "fits")
	eq(_longest_lot("lighthouse"), 213, "58 + 71 + 84")


func test_each_missing_field_is_refused() -> void:
	for kind: String in GOOD:
		eq(_refused_on(_bytes(kind)), "", "control: the good %s" % kind)
		var fields: Dictionary = GOOD[kind]
		for field: String in fields:
			eq(_refused_on(_bytes(kind, {}, field)), field, "%s without %s" % [kind, field])


func test_each_field_of_the_wrong_type_is_refused() -> void:
	for kind: String in WRONG_TYPE:
		var wrong: Dictionary = WRONG_TYPE[kind]
		for field: String in wrong:
			eq(_refused_on(_bytes(kind, {field: wrong[field]})), field, "%s %s" % [kind, field])


func test_each_field_just_outside_its_limit_is_refused() -> void:
	for row: Array in BAD_VALUES:
		eq(_refused_on(_bytes(row[0], {row[1]: row[2]})), row[1], str(row))


func test_fields_on_the_edge_of_their_limits_are_accepted() -> void:
	for row: Array in ON_THE_EDGE:
		eq(_refused_on(_bytes(row[0], row[1])), "", str(row))


func test_rewards_that_do_not_fit_their_count_are_refused() -> void:
	for row: Array in WRONG_NUMBER:
		eq(_refused_on(_bytes("lot", {"count": row[0], "won": row[1]})), "won", str(row))


func test_an_unknown_field_is_refused() -> void:
	for kind: String in GOOD:
		eq(_refused_on(_bytes(kind, {"seat": 1})), "seat", kind)


## The codec keeps its own shape for a puzzle id; every puzzle that ships must fit it.
func test_every_shipped_puzzle_can_be_a_statue() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/shape/index.json"))
	var ids: Array = index["puzzles"]
	check(ids.size() >= 18, "puzzles: %d" % ids.size())
	for id: String in ids:
		eq(_refused_on(_bytes("lot", {"count": 1, "won": "statue:" + id})), "", id)


## One head and one color for each seat.
func test_there_are_as_many_colors_as_the_messages_take() -> void:
	eq([Limits.PLAYER_COLORS, PlayerColors.all().size()], [8, 8], "colors")
	check(CarParts.PICKABLE_HATS.size() <= 10, "a hat is one digit in heads")


func test_the_party_has_the_phase_reward() -> void:
	var text := ('{"v":6,"t":"party","turn":1,"phase":"reward","paused":false,"lead":false,"ready":false,'
			+ '"can_start":false,"game":1,"games":3,"kind":"rally","place":1,"points":4,"gain":0,"who":"",'
			+ '"wc":-1,"ws":0,"colors":0}')
	eq(_refused_on(text.to_utf8_buffer()), "", "phase reward")
