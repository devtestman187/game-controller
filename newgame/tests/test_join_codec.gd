## Good join messages: each type is written as the wire text given here and read back into its typed fields.
extends "res://tests/case.gd"

const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")

const SECRET := "0123456789abcdef0123456789abcdef"


func _read(text: String) -> Message:
	var decoded := Codec.decode(text.to_utf8_buffer())
	eq(decoded.bad_field, "", "bad field of " + text)
	check(decoded.message != null, "a message from " + text)
	return decoded.message if decoded.message != null else Message.new()


## Compares what the two texts hold, so the order of keys does not matter.
func _writes(message: Message, want: String) -> void:
	var got := Codec.encode(message)
	var parser := JSON.new()
	eq(parser.parse(got), OK, "the text parses: " + got)
	eq(parser.data, JSON.parse_string(want), "wire text")


func test_join_with_a_code() -> void:
	var text := '{"v":3,"t":"join","code":"0042"}'
	_writes(Message.join_with_code("0042"), text)
	var message := _read(text)
	eq([message.type, message.code, message.secret], ["join", "0042", ""], "join")


func test_join_with_a_secret() -> void:
	var text := '{"v":3,"t":"join","secret":"%s"}' % SECRET
	_writes(Message.join_with_secret(SECRET), text)
	var message := _read(text)
	eq([message.type, message.code, message.secret], ["join", "", SECRET], "join")


func test_welcome() -> void:
	var text := '{"v":3,"t":"welcome","seat":8,"secret":"%s"}' % SECRET
	_writes(Message.welcome(8, SECRET), text)
	var message := _read(text)
	eq([message.type, message.seat, message.secret], ["welcome", 8, SECRET], "welcome")


func test_every_refusal_reason() -> void:
	for reason: String in ["wrong_code", "too_many_attempts", "wrong_version", "full", "unknown_secret",
			"bad_message"]:
		var text := '{"v":3,"t":"refused","reason":"%s"}' % reason
		_writes(Message.refused(reason), text)
		var message := _read(text)
		eq([message.type, message.reason], ["refused", reason], reason)


func test_input() -> void:
	var text := '{"v":3,"t":"input","seq":5,"x":0.5,"y":-1,"buttons":3}'
	_writes(Message.input(5, 0.5, -1.0, 3), text)
	var message := _read(text)
	eq([message.type, message.seq, message.x, message.y, message.buttons], ["input", 5, 0.5, -1.0, 3], "input")


func test_state() -> void:
	var text := '{"v":3,"t":"state","seq":9,"ack":7,"got":6}'
	_writes(Message.state(9, 7, 6), text)
	var message := _read(text)
	eq([message.type, message.seq, message.ack, message.got], ["state", 9, 7, 6], "state")


func test_ping_and_its_answer() -> void:
	for answer: bool in [false, true]:
		var text := '{"v":3,"t":"ping","id":12,"reply":%s}' % str(answer)
		_writes(Message.ping(12, answer), text)
		var message := _read(text)
		eq([message.type, message.id, message.reply], ["ping", 12, answer], "ping")


func test_the_wire_version_is_three() -> void:
	eq(Codec.VERSION, 3, "the wire version")
	var decoded := Codec.decode('{"v":2,"t":"ping","id":1,"reply":false}'.to_utf8_buffer())
	eq(decoded.bad_field, "v", "version 2 is refused")


## The field a message is refused for, when the packet is sent as text.
func _refused_field(text: String) -> String:
	return Codec.decode(text.to_utf8_buffer()).bad_field


## A host's text fields (reason, phase, secret, code) take only their fixed set or digits: free text, a link or a
## picture's name is refused at each one, so a host cannot put words or links on a phone's screen.
func test_every_text_field_a_host_sends_takes_only_its_fixed_set() -> void:
	var free := "see http://example.com"
	eq(_refused_field('{"v":3,"t":"refused","reason":"%s"}' % free), "reason", "reason")
	eq(_refused_field('{"v":3,"t":"refused","reason":"wrong_code "}'), "reason", "reason with a space")
	eq(_refused_field('{"v":3,"t":"race","phase":"%s","place":1,"of":1,"lap":0,"laps":1,"bolts":0,"color":0}' % free),
			"phase", "phase")
	eq(_refused_field('{"v":3,"t":"welcome","seat":1,"secret":"%s"}' % free), "secret", "secret")
	eq(_refused_field('{"v":3,"t":"welcome","seat":1,"secret":"%s"}' % SECRET.to_upper()), "secret",
			"secret in capitals")
	eq(_refused_field('{"v":3,"t":"join","code":"%s"}' % free), "code", "code")
	eq(_refused_field('{"v":3,"t":"join","code":"12a4"}'), "code", "code with a letter")


func test_whole_numbers_are_written_without_a_point() -> void:
	var got := Codec.encode(Message.state(9, 7))
	check(got.contains('"seq":9') and not got.contains("9.0"), "whole numbers: got " + got)
