## Packets from other devices that must be turned away, each naming what was wrong; and the last value let through
## beside each limit.
extends "res://tests/case.gd"

const Codec := preload("res://scripts/join/codec.gd")

const SECRET := "0123456789abcdef0123456789abcdef"
const PING := '{"v":3,"t":"ping","id":1,"reply":false}'
## 2^31 - 1, the largest count a message may carry.
const TOP := "2147483647"
const PAST_TOP := "2147483648"


func _refused_bytes(packet: PackedByteArray, field: String, what: String) -> void:
	var decoded := Codec.decode(packet)
	eq(decoded.bad_field, field, "bad field of " + what)
	check(decoded.message == null, "no message from " + what)


func _refused(text: String, field: String) -> void:
	_refused_bytes(text.to_utf8_buffer(), field, text)


func _accepted(text: String) -> void:
	var decoded := Codec.decode(text.to_utf8_buffer())
	eq(decoded.bad_field, "", "bad field of " + text)
	check(decoded.message != null, "a message from " + text)


## The message with this one field written as the given JSON value.
func _with(field: String, value: String) -> String:
	var fields: Dictionary[String, String] = {}
	match field:
		"seat", "secret":
			fields = {"t": '"welcome"', "seat": "1", "secret": '"%s"' % SECRET}
		"seq", "x", "y", "buttons":
			fields = {"t": '"input"', "seq": "1", "x": "0", "y": "0", "buttons": "0"}
		"ack", "got":
			fields = {"t": '"state"', "seq": "1", "ack": "0", "got": "0"}
		"id", "reply":
			fields = {"t": '"ping"', "id": "1", "reply": "false"}
		"code":
			fields = {"t": '"join"', "code": '"1234"'}
		"reason":
			fields = {"t": '"refused"', "reason": '"full"'}
	fields[field] = value
	var out := '{"v":3'
	for key in fields:
		out += ',"%s":%s' % [key, fields[key]]
	return out + "}"


func _limits(field: String, good: Array, bad: Array) -> void:
	for value: String in good:
		_accepted(_with(field, value))
	for value: String in bad:
		_refused(_with(field, value), field)


func test_the_size_limit_is_256_bytes() -> void:
	# Spaces after the object are legal JSON, so only the length differs.
	_accepted(PING + " ".repeat(256 - PING.length()))
	_refused(PING + " ".repeat(257 - PING.length()), "size")


func test_size_is_checked_before_parsing() -> void:
	_refused("{".repeat(100000), "size")


func test_an_empty_packet_is_refused() -> void:
	_refused("", "json")


func test_text_that_is_not_one_json_object_is_refused() -> void:
	for text: String in ["hello", "[1]", "1", "null", '"ping"', "{", PING + PING, "[".repeat(256)]:
		_refused(text, "json")


func test_bytes_outside_plain_ascii_are_refused() -> void:
	for bad: int in [0, 1, 127, 128, 195, 255]:
		var packet := PING.to_utf8_buffer()
		packet.insert(1, bad)
		_refused_bytes(packet, "bytes", "byte %d" % bad)


func test_escapes_are_refused() -> void:
	# No field needs one, and \u escapes can make text the engine complains about.
	_refused('{"v":3,"t":"join","code":"\\u0000"}', "bytes")
	_refused('{"v":3,"t":"join","code":"\\ud800"}', "bytes")


func test_the_version_is_checked() -> void:
	for text: String in ['{"t":"ping","id":1,"reply":false}', '{"v":4,"t":"ping","id":1,"reply":false}',
			'{"v":0,"t":"ping","id":1,"reply":false}', '{"v":"1","t":"ping","id":1,"reply":false}',
			'{"v":3.5,"t":"ping","id":1,"reply":false}', '{"v":true,"t":"ping","id":1,"reply":false}']:
		_refused(text, "v")


func test_another_version_is_named_before_its_unknown_fields() -> void:
	_refused('{"v":4,"t":"new_type","colour":1}', "v")


func test_an_unknown_type_is_refused() -> void:
	for text: String in ['{"v":3}', '{"v":3,"t":"pong"}', '{"v":3,"t":""}', '{"v":3,"t":3}',
			'{"v":3,"t":["ping"]}']:
		_refused(text, "t")


func test_an_extra_field_is_refused_by_name() -> void:
	_refused('{"v":3,"t":"ping","id":1,"reply":false,"name":"a"}', "name")
	# A field of another type of message is extra too.
	_refused('{"v":3,"t":"state","seq":1,"ack":0,"seat":1}', "seat")


func test_an_extra_field_name_is_cut_short_and_kept_to_one_line() -> void:
	# The name goes into a log: 24 characters at most and no line break.
	_refused('{"v":3,"t":"ping","abcdefghij\nklmnopqrstuvwxyz":1}', "abcdefghijklmnopqrstuvwx")


func test_an_extra_field_with_no_printable_name_still_has_a_bad_field() -> void:
	# An empty bad field means accepted, so a nameless field is called "?".
	_refused('{"v":3,"t":"ping","id":1,"reply":false,"":1}', "?")
	_refused('{"v":3,"t":"ping","id":1,"reply":false,"\n\t":1}', "?")


func test_a_missing_field_is_refused_by_name() -> void:
	_refused('{"v":3,"t":"welcome","secret":"%s"}' % SECRET, "seat")
	_refused('{"v":3,"t":"welcome","seat":1}', "secret")
	_refused('{"v":3,"t":"refused"}', "reason")
	_refused('{"v":3,"t":"input","x":0,"y":0,"buttons":0}', "seq")
	_refused('{"v":3,"t":"input","seq":1,"y":0,"buttons":0}', "x")
	_refused('{"v":3,"t":"input","seq":1,"x":0,"buttons":0}', "y")
	_refused('{"v":3,"t":"input","seq":1,"x":0,"y":0}', "buttons")
	_refused('{"v":3,"t":"state","seq":1}', "ack")
	_refused('{"v":3,"t":"ping","reply":false}', "id")
	_refused('{"v":3,"t":"ping","id":1}', "reply")


func test_a_join_carries_a_code_or_a_secret_and_not_both() -> void:
	_refused('{"v":3,"t":"join"}', "code")
	_refused('{"v":3,"t":"join","code":"1234","secret":"%s"}' % SECRET, "secret")


func test_seat_is_1_to_8() -> void:
	_limits("seat", ["1", "8"], ["0", "9", "-1", "1.5", '"1"', "true", "null", "[1]", "{}", "1e999"])


func test_seq_is_1_to_the_top() -> void:
	_limits("seq", ["1", TOP], ["0", PAST_TOP, "-1", "1.5", '"1"', "null", "1e999", "-1e999", "1e300"])


func test_ack_is_0_to_the_top() -> void:
	_limits("ack", ["0", TOP], ["-1", PAST_TOP, "0.5", '"0"', "false"])


func test_the_input_count_is_0_to_the_top() -> void:
	_limits("got", ["0", TOP], ["-1", PAST_TOP, "0.5", '"0"', "false"])


func test_the_ping_id_is_0_to_the_top() -> void:
	_limits("id", ["0", TOP], ["-1", PAST_TOP, "0.5", '"0"'])


func test_not_a_number_and_infinity_are_not_json() -> void:
	for value: String in ["nan", "inf", "NaN", "Infinity"]:
		_refused(_with("x", value), "json")


func test_the_axes_are_minus_1_to_1() -> void:
	for axis: String in ["x", "y"]:
		_limits(axis, ["-1", "0", "1", "0.999"],
			["-1.001", "1.001", "1e999", "-1e999", '"0"', "true", "null", "[0]"])


func test_buttons_are_0_to_255() -> void:
	_limits("buttons", ["0", "255"], ["-1", "256", "0.5", '"1"', "null"])


func test_reply_is_true_or_false() -> void:
	_limits("reply", ["true", "false"], ["0", "1", '"true"', "null"])


func test_a_code_is_4_digits() -> void:
	_limits("code", ['"0000"', '"9999"'], ['""', '"123"', '"12345"', '"12a4"', '"-123"', '"+123"', '" 123"',
		'"1.50"', "1234", "null"])


func test_a_secret_is_32_lowercase_hex_digits() -> void:
	_limits("secret", ['"%s"' % SECRET], ['""', '"%s"' % SECRET.left(31), '"%sa"' % SECRET,
		'"%s"' % SECRET.to_upper(), '"%sg"' % SECRET.left(31), "1", "null"])


func test_a_reason_is_one_of_the_list() -> void:
	_limits("reason", ['"full"'], ['""', '"Full"', '"because"', "1", "null", '["full"]'])


func test_the_bytes_of_an_encoded_object_are_refused() -> void:
	_refused_bytes(var_to_bytes_with_objects(RefCounted.new()), "bytes", "an encoded object")


func test_the_text_of_an_encoded_object_is_refused() -> void:
	# What var_to_str writes for an object.
	_refused(var_to_str(RefCounted.new()), "json")
	_refused('Object(RefCounted,"script":null)', "json")


func test_a_field_holding_an_encoded_object_is_refused() -> void:
	# The shape the engine's own JSON.from_native writes for an object.
	var object := '{"type":"Object:RefCounted","props":[]}'
	_refused(_with("x", object), "x")
	_refused(_with("code", object), "code")
	_refused(_with("code", "\"Resource('res://a.gd')\""), "code")
	_refused('{"v":3,"t":"ping","id":1,"reply":false,"script":%s}' % object, "script")
