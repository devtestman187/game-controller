## The play stats on the wire: the codec's share and tally, and the phone's facts made into messages of at most 256
## bytes, also at the largest numbers.
extends "res://tests/case.gd"

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const Wire := preload("res://scripts/stats/stats_wire.gd")
const PingTimes := preload("res://scripts/stats/ping_times.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")

const GAMES: Array[String] = ["rally", "shape"]
## 12 names of 16 characters, the most TouchCount takes and the longest a message does.
const BUTTONS := 12
const FAILS: Array[String] = ["wrong_code", "too_many_attempts", "wrong_version", "full", "unknown_secret",
	"bad_message", "wait", "party_on", "lost"]
const INSTALL := "0123456789abcdef0123456789abcdef"


static func button(i: int) -> String:
	return "abcdefghijklm_%02d" % i


## Every number at its most, every map full.
static func largest() -> Wire.Facts:
	var facts := Wire.Facts.new()
	facts.share = true
	for game in GAMES:
		var counts := {}
		var seconds := {}
		for i in BUTTONS:
			counts[button(i)] = 100000
			seconds[button(i)] = 35999.99
		var cells := {}
		for column in 6:
			for row in 3:
				cells["%d,%d" % [column, row]] = 100000
		var taps := counts.duplicate()
		taps["empty"] = 100000
		facts.touch[game] = {"t": 100000, "pr": counts, "hs": seconds, "hm": seconds, "em": cells, "nm": counts,
			"so": counts, "rp": taps, "ss": 35999.99, "se": 35999.99, "ps": 35999.99}
	facts.device = {"kind": "tablet", "model": "M".repeat(40), "os": "O".repeat(32), "screen": "S".repeat(16),
		"install": INSTALL, "camera": 9, "tilt": 90, "stick": 500, "floating": false}
	var failed := {}
	for reason in FAILS:
		failed[reason] = 1000
	facts.join = {"tries": 1000, "tookS": 35999.99, "failed": failed}
	facts.errors = 100000
	facts.fun = 3
	facts.ping = {"median": 5000, "p95": 5000}
	return facts


## The entries of all the messages of one part and game, put together.
func _entries(messages: Array[Message], part: String, mode := "") -> Dictionary:
	var out := {}
	for message in messages:
		if message.type == Message.TALLY and message.part == part and message.mode == mode:
			out.merge(message.data)
	return out


func test_every_message_fits_256_bytes_and_is_read_at_the_largest_numbers() -> void:
	var messages := Wire.messages(largest(), 2147000000)
	check(messages.size() > 20, "split into several: got %d, want more than 20" % messages.size())
	var longest := 0
	var bad: Array[String] = []
	var numbers := {}
	for message in messages:
		var bytes := Codec.encode(message).to_utf8_buffer()
		longest = maxi(longest, bytes.size())
		var decoded := Codec.decode(bytes)
		if decoded.message == null:
			bad.append("%s %s: %s" % [message.type, message.part, decoded.bad_field])
		if message.type == Message.TALLY:
			numbers[message.n] = true
	eq(bad, [] as Array[String], "all read")
	check(longest > 0 and longest <= 256, "longest: got %d, want 1 to 256" % longest)
	eq(numbers.size(), messages.size() - 1, "each tally a number of its own")


func test_nothing_is_lost_in_the_split() -> void:
	var messages := Wire.messages(largest(), 1)
	for game in GAMES:
		eq(_entries(messages, "pr", game).size(), 12, "presses of " + game)
		eq(_entries(messages, "hs", game).size(), 12, "hold seconds of " + game)
		eq(_entries(messages, "hm", game).size(), 12, "longest holds of " + game)
		eq(_entries(messages, "em", game).size(), 18, "cells of " + game)
		eq(_entries(messages, "nm", game).size(), 12, "near misses of " + game)
		eq(_entries(messages, "so", game).size(), 12, "slide-offs of " + game)
		eq(_entries(messages, "rp", game).size(), 13, "rapid taps of " + game)
		eq(_entries(messages, "play", game), {"t": 100000, "ss": 35999.99, "se": 35999.99, "ps": 35999.99},
				"play of " + game)
	eq(_entries(messages, "device").size(), 9, "device facts")
	eq(_entries(messages, "join"), {"tries": 1000, "tookS": 35999.99}, "join")
	eq(_entries(messages, "fail").size(), 9, "join failures")
	eq(_entries(messages, "more"), {"errors": 100000, "fun": 3}, "more")
	eq(_entries(messages, "ping"), {"median": 5000, "p95": 5000}, "ping")


func test_the_messages_as_text() -> void:
	var facts := Wire.Facts.new()
	facts.share = true
	facts.touch["rally"] = {"t": 3, "pr": {"a": 2}, "ss": 1.5}
	var texts: Array[String] = []
	for message in Wire.messages(facts, 7):
		texts.append(Codec.encode(message))
	eq(texts, [
		'{"v":7,"t":"share","yes":true}',
		'{"v":7,"t":"tally","n":7,"part":"play","mode":"rally","data":{"t":3,"ss":1.5}}',
		'{"v":7,"t":"tally","n":8,"part":"pr","mode":"rally","data":{"a":2}}',
	] as Array[String], "share first, then the parts")


func test_without_a_yes_only_the_no_is_sent() -> void:
	var facts := largest()
	facts.share = false
	var texts: Array[String] = []
	for message in Wire.messages(facts, 1):
		texts.append(Codec.encode(message))
	eq(texts, ['{"v":7,"t":"share","yes":false}'] as Array[String], "one message")


func test_numbers_stop_at_their_most() -> void:
	var facts := Wire.Facts.new()
	facts.share = true
	facts.touch["shape"] = {"t": 5000000, "ps": 1.0e9, "pr": {"a": 100001}}
	facts.join = {"tries": 5000, "tookS": -3.0, "failed": {}}
	facts.errors = 9999999
	facts.ping = {"median": 20, "p95": 90000}
	var messages := Wire.messages(facts, 1)
	eq(_entries(messages, "play", "shape"), {"t": 100000, "ps": 36000.0}, "play")
	eq(_entries(messages, "pr", "shape"), {"a": 100000}, "presses")
	eq(_entries(messages, "join"), {"tries": 1000, "tookS": 0.0}, "join")
	eq(_entries(messages, "more"), {"errors": 100000}, "errors")
	eq(_entries(messages, "ping"), {"median": 20, "p95": 5000}, "ping")


## A model name is the device's own text: nothing that needs an escape goes out. What cannot be sent at all is left out.
func test_text_is_cleaned_and_what_is_unknown_is_left_out() -> void:
	var facts := Wire.Facts.new()
	facts.share = true
	facts.device = {"model": 'Pi"x\\el é 9' + "z".repeat(60), "kind": "fridge", "install": "not hex", "name": "Ann's"}
	facts.join = {"failed": {"192.168.0.1": 2, "full": 1}}
	facts.touch["chess"] = {"t": 1}
	var messages := Wire.messages(facts, 1)
	# The quote, the backslash and the é go; then 40 characters: "Pixel  9" is 8, and 32 z.
	eq(_entries(messages, "device"), {"model": "Pixel  9" + "z".repeat(32)}, "device")
	eq(_entries(messages, "fail"), {"full": 1}, "only a known reason")
	eq(messages.size(), 3, "share, device, fail: no game that is not one")


func test_the_lost_reason_is_the_clients_own() -> void:
	var facts := Wire.Facts.new()
	facts.share = true
	facts.join = {"failed": {JoinClient.LOST: 1}}
	eq(_entries(Wire.messages(facts, 1), "fail"), {"lost": 1}, "lost")


func _refused(text: String) -> String:
	return Codec.decode(text.to_utf8_buffer()).bad_field


func test_the_codec_refuses_a_wrong_share_or_tally() -> void:
	eq(Codec.VERSION, 7, "the wire version")
	var head := '{"v":7,"t":"tally","n":1,'
	var cases: Array[Array] = [
		['{"v":7,"t":"share","yes":1}', "yes"],
		['{"v":7,"t":"share"}', "yes"],
		['{"v":7,"t":"tally","n":0,"part":"more","mode":"","data":{"fun":1}}', "n"],
		[head + '"part":"nope","mode":"","data":{"fun":1}}', "part"],
		[head + '"part":"more","mode":"chess","data":{"fun":1}}', "mode"],
		[head + '"part":"more","mode":"rally","data":{"fun":1}}', "mode"],
		[head + '"part":"pr","mode":"","data":{"a":1}}', "mode"],
		[head + '"part":"more","mode":"","data":{}}', "data"],
		[head + '"part":"more","mode":"","data":[1]}', "data"],
		[head + '"part":"more","mode":"","data":{"fun":4}}', "data"],
		[head + '"part":"more","mode":"","data":{"fun":0}}', "data"],
		[head + '"part":"more","mode":"","data":{"errors":1.5}}', "data"],
		[head + '"part":"more","mode":"","data":{"name":"x"}}', "data"],
		[head + '"part":"pr","mode":"rally","data":{"a":{"b":1}}}', "data"],
		[head + '"part":"pr","mode":"rally","data":{"A b":1}}', "data"],
		[head + '"part":"pr","mode":"rally","data":{"a":100001}}', "data"],
		[head + '"part":"em","mode":"rally","data":{"6,0":1}}', "data"],
		[head + '"part":"em","mode":"rally","data":{"0,3":1}}', "data"],
		[head + '"part":"fail","mode":"","data":{"10.0.0.1":1}}', "data"],
		[head + '"part":"device","mode":"","data":{"install":"abc"}}', "data"],
		[head + '"part":"device","mode":"","data":{"floating":1}}', "data"],
	]
	for row in cases:
		var text: String = row[0]
		eq(_refused(text), row[1], text)
	eq(_refused(head + '"part":"em","mode":"shape","data":{"5,2":100000}}'), "", "the last cell is read")
	eq(_refused('{"v":7,"t":"share","yes":false}'), "", "a no is read")


## The last 100 of 120: 21 to 120. Nearest rank: the 50th of them is 70, the 95th is 115.
func test_ping_is_the_median_and_95th_of_the_last_100() -> void:
	var pings := PingTimes.new()
	eq(pings.result(), {} as Dictionary[String, int], "nothing yet")
	for i in range(1, 121):
		pings.add(i)
	eq(pings.result(), {"median": 70, "p95": 115} as Dictionary[String, int], "the last 100")


func test_one_ping_is_both() -> void:
	var pings := PingTimes.new()
	pings.add(12)
	eq(pings.result(), {"median": 12, "p95": 12} as Dictionary[String, int], "one")
