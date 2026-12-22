## The words on the air for finding a host: the question, the answer, and whose packets count.
extends "res://tests/case.gd"

const Words := preload("res://scripts/join/finder_words.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")

const SENDER := "192.168.0.7"
const GOOD := '{"t":"tp-host","v":1,"port":47810,"name":"TV"}'


func _read(text: String, sender := SENDER) -> Dictionary:
	return Words.read_answer(text.to_utf8_buffer(), sender)


func _entry(address: String, port: int, name: String) -> Dictionary:
	return {"address": address, "port": port, "name": name}


## The good answer with one piece of it swapped.
func _with(old: String, new: String) -> Dictionary:
	return _read(GOOD.replace(old, new))


func test_only_the_4_bytes_tpq1_are_the_question() -> void:
	eq(Words.is_question("TPQ1".to_ascii_buffer()), true, "TPQ1")
	for other: String in ["", "TPQ", "TPQ11", "TPQ1\n", "tpq1", "TPQ2", " TPQ1"]:
		eq(Words.is_question(other.to_ascii_buffer()), false, "'%s'" % other.c_escape())


func test_the_answer_is_the_json_of_the_design() -> void:
	eq(Words.make_answer(47810, "TV").get_string_from_ascii(), GOOD, "answer")


func test_the_answer_name_is_cut_to_24_plain_characters() -> void:
	# 26 letters after the unprintable and escape-needing ones are dropped; the first 24 stay.
	var made := Words.make_answer(1, "a\n\"\\\u00e9bcdefghijklmnopqrstuvwxyz").get_string_from_ascii()
	eq(made, '{"t":"tp-host","v":1,"port":1,"name":"abcdefghijklmnopqrstuvwx"}', "answer")


func test_no_answer_is_made_for_a_port_outside_1_to_65535() -> void:
	for port: int in [0, -1, 65536]:
		eq(Words.make_answer(port, "TV").size(), 0, "port %d" % port)


func test_a_good_answer_gives_the_entry_with_the_senders_address() -> void:
	var entry := _read(GOOD)
	eq(entry, _entry(SENDER, 47810, "TV"), "entry")
	eq(FoundHost.bad_field(entry), "", "the finder's own check")


func test_the_longest_real_answer_is_read() -> void:
	var name := "Computer"
	var made := Words.make_answer(65535, name)
	# 15 ({"t":"tp-host",) + 6 ("v":1,) + 13 ("port":65535,) + 8 ("name":") + 8 (Computer) + 2 ("}) = 52.
	eq(made.size(), 52, "bytes")
	eq(Words.read_answer(made, SENDER), _entry(SENDER, 65535, name), "entry")


func test_an_answer_over_the_size_cap_is_refused() -> void:
	var full := GOOD + " ".repeat(Words.MAX_BYTES - GOOD.length())
	eq(_read(full), _entry(SENDER, 47810, "TV"), "at the cap")
	eq(_read(full + " "), {}, "one byte over")


func test_bytes_that_are_not_a_plain_json_object_are_refused() -> void:
	for text: String in ["", "TPQ1", "[1]", "\"tp-host\"", "{", GOOD.replace("TV", "T\\u0056"),
			GOOD.replace("TV", "T\u00e9"), GOOD.replace("TV", "T\tV")]:
		eq(_read(text), {}, "'%s'" % text.c_escape())


func test_only_version_1_is_read() -> void:
	for version: String in ["0", "2", "1.5", "\"1\"", "true", "null"]:
		eq(_with('"v":1', '"v":' + version), {}, "v " + version)
	eq(_with('"v":1,', ''), {}, "no v")


func test_only_type_tp_host_is_read() -> void:
	for kind: String in ['"tp-phone"', '"TP-HOST"', '1', 'null']:
		eq(_with('"tp-host"', kind), {}, "t " + kind)
	eq(_with('"t":"tp-host",', ''), {}, "no t")


func test_the_port_is_a_whole_number_from_1_to_65535() -> void:
	eq(_with("47810", "1"), _entry(SENDER, 1, "TV"), "lowest")
	eq(_with("47810", "65535"), _entry(SENDER, 65535, "TV"), "highest")
	for port: String in ["0", "65536", "-1", "1.5", "1e999", "\"47810\"", "true", "[1]"]:
		eq(_with("47810", port), {}, "port " + port)
	eq(_with('"port":47810,', ''), {}, "no port")


func test_the_name_is_one_of_the_three_kinds() -> void:
	for kind: String in ["TV", "Phone", "Computer"]:
		eq(_with('"TV"', '"%s"' % kind), _entry(SENDER, 47810, kind), kind)


func test_a_name_outside_the_three_kinds_is_refused_when_read() -> void:
	# A host's name is free text to us: anything but the fixed list is refused, not only hidden on the screen.
	for name: String in ["", "Laptop", "tv", "TV ", "Phone2", "TV\u00e9", "Phone Computer"]:
		eq(_with('"TV"', '"%s"' % name), {}, "name '%s'" % name)


func test_the_name_is_at_most_24_characters() -> void:
	eq(_with("TV", "a".repeat(25)), {}, "25 characters")
	for name: String in ['1', 'null', '{}', '["TV"]']:
		eq(_with('"TV"', name), {}, "name " + name)
	eq(_with(',"name":"TV"', ''), {}, "no name")


func test_an_answer_with_another_field_is_refused() -> void:
	eq(_with("}", ',"address":"10.0.0.1"}'), {}, "address in the text")
	eq(_with("}", ',"code":"1234"}'), {}, "unknown field")


func test_only_a_private_sender_is_read() -> void:
	eq(_read(GOOD, "172.16.0.1"), _entry("172.16.0.1", 47810, "TV"), "private")
	for sender: String in ["8.8.8.8", "172.32.0.1", "127.0.0.1", "", "fe80::1"]:
		eq(_read(GOOD, sender), {}, "from " + sender)


func test_loopback_is_read_only_when_the_caller_says_so() -> void:
	var packet := GOOD.to_ascii_buffer()
	eq(Words.read_answer(packet, "127.0.0.1", true), _entry("127.0.0.1", 47810, "TV"), "allowed")
	eq(Words.read_answer(packet, "8.8.8.8", true), {}, "public stays out")


func test_private_means_the_three_home_ranges() -> void:
	for address: String in ["10.0.0.0", "10.255.255.255", "172.16.0.0", "172.31.255.255", "192.168.0.0",
			"192.168.255.255"]:
		eq(Words.is_private(address), true, address)
	for address: String in ["9.255.255.255", "11.0.0.0", "172.15.255.255", "172.32.0.0", "192.167.255.255",
			"192.169.0.0", "127.0.0.1", "169.254.0.1", "10.0.0.256", "10.0.0", "::1", ""]:
		eq(Words.is_private(address), false, address)


func test_loopback_counts_as_private_only_when_asked() -> void:
	eq(Words.is_private("127.0.0.1", true), true, "lowest used")
	eq(Words.is_private("127.255.255.255", true), true, "top of 127")
	for address: String in ["126.0.0.1", "128.0.0.1", "127.0.0.256", "127.0.1"]:
		eq(Words.is_private(address, true), false, address)
