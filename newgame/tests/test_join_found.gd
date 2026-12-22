## One found entry from another device, checked field by field. The values are made up.
extends "res://tests/case.gd"

const FoundHost := preload("res://scripts/join/found_host.gd")


func _entry(address: Variant, port: Variant, name: Variant) -> Dictionary:
	return {"address": address, "port": port, "name": name}


## The entry's address, port and name as read, or the field it was refused for.
func _read(entry: Variant) -> String:
	var host: FoundHost = FoundHost.read(entry)
	if host == null:
		return "bad " + FoundHost.bad_field(entry)
	return "%s %d '%s'" % [host.address, host.port, host.name]


func test_a_good_entry_is_read() -> void:
	eq(_read(_entry("192.168.1.20", 47810, "Den TV")), "192.168.1.20 47810 'Den TV'", "entry")
	eq(FoundHost.bad_field(_entry("10.0.0.4", 1, "a")), "", "no bad field")


func test_only_a_dictionary_is_an_entry() -> void:
	for entry: Variant in [null, "192.168.1.20", 5, ["192.168.1.20", 47810], RefCounted.new()]:
		eq(_read(entry), "bad entry", "entry %s" % type_string(typeof(entry)))


func test_a_missing_field_is_named() -> void:
	eq(_read({"port": 47810, "name": "a"}), "bad address", "no address")
	eq(_read({"address": "10.0.0.4", "name": "a"}), "bad port", "no port")
	eq(_read({"address": "10.0.0.4", "port": 47810}), "bad name", "no name")


func test_the_address_must_be_a_plain_ipv4_address_of_one_device() -> void:
	var bad: Array = [
		"", "den.local", "192.168.1", "192.168.1.256", "192.168.1.020", "192.168.1.+2", " 192.168.1.20",
		"192.168.1.20:80", "0.0.0.0", "224.0.0.251", "255.255.255.255", "fe80::1", 3232235796,
		PackedStringArray(["10.0.0.4"]),
	]
	for address: Variant in bad:
		eq(_read(_entry(address, 47810, "a")), "bad address", "address %s" % str(address))
	eq(_read(_entry("223.255.255.254", 2, "a")), "223.255.255.254 2 'a'", "last unicast address")
	eq(_read(_entry("1.0.0.0", 2, "a")), "1.0.0.0 2 'a'", "first network")


func test_the_port_must_be_a_whole_number_in_range() -> void:
	for port: Variant in [0, -1, 65536, 80.5, NAN, INF, "47810", true, null]:
		eq(_read(_entry("10.0.0.4", port, "a")), "bad port", "port %s" % str(port))
	eq(_read(_entry("10.0.0.4", 65535, "a")), "10.0.0.4 65535 'a'", "highest port")
	# JSON numbers arrive as floats.
	eq(_read(_entry("10.0.0.4", 47810.0, "a")), "10.0.0.4 47810 'a'", "whole float")


func test_the_name_must_be_text() -> void:
	for name: Variant in [7, null, ["a"], {"a": 1}, RefCounted.new()]:
		eq(_read(_entry("10.0.0.4", 80, name)), "bad name", "name %s" % type_string(typeof(name)))


func test_the_name_is_cut_to_printable_characters() -> void:
	var dirty := " De\nn\t TV" + String.chr(127) + String.chr(0x202e) + String.chr(233) + " "
	eq(_read(_entry("10.0.0.4", 80, dirty)), "10.0.0.4 80 'Den TV'", "printable ASCII only, ends trimmed")
	eq(_read(_entry("10.0.0.4", 80, "\n\n")), "10.0.0.4 80 ''", "nothing printable")


func test_the_name_is_cut_short() -> void:
	# 24 characters are kept: "abcdefghij" twice and "abcd".
	var long := "abcdefghij".repeat(100000)
	eq(_read(_entry("10.0.0.4", 80, long)), "10.0.0.4 80 'abcdefghijabcdefghijabcd'", "24 characters")


func test_no_more_than_256_characters_of_a_name_are_looked_at() -> void:
	eq(_read(_entry("10.0.0.4", 80, "\n".repeat(255) + "ab")), "10.0.0.4 80 'a'", "the 257th is not reached")


func test_extra_fields_are_not_taken() -> void:
	var entry := _entry("10.0.0.4", 80, "a")
	entry["code"] = "1234"
	entry["script"] = RefCounted.new()
	eq(_read(entry), "10.0.0.4 80 'a'", "only the three fields")
