## A name on the wire: the base64 of its UTF-8, checked again with every rule when it arrives (plan, "Messages").
## The runner fails a test on any engine error, so these also show that a refusal writes nothing.
extends "res://tests/case.gd"

const Names := preload("res://scripts/party/party_names.gd")


# Base64 worked out from the UTF-8 bytes: Leo = 4C 65 6F; Zoë = 5A 6F C3 AB; José = 4A 6F 73 C3 A9.
func test_wire_form_is_base64_of_utf8() -> void:
	eq(Names.to_wire("Leo"), "TGVv", "Leo")
	eq(Names.to_wire("Zoë"), "Wm/Dqw==", "Zoë")
	eq(Names.to_wire(" José "), "Sm9zw6k=", "trimmed José")


func test_a_refused_name_has_no_wire_form() -> void:
	eq(Names.to_wire("a.b"), "", "a sign")
	eq(Names.to_wire("Abcdefghijk"), "", "11 characters")


func test_wire_form_decodes_back() -> void:
	eq(Names.from_wire("TGVv"), "Leo", "Leo")
	eq(Names.from_wire("Wm/Dqw=="), "Zoë", "Zoë")
	eq(Names.from_wire("Sm9zw6k="), "José", "José")
	# 20 4C 65 6F 20
	eq(Names.from_wire("IExlbyA="), "Leo", "spaces trimmed on arrival")


func test_longest_name_goes_both_ways() -> void:
	# Ten times ë = C3 AB.
	var wire := "w6vDq8Orw6vDq8Orw6vDq8Orw6s="
	eq(Names.to_wire("ëëëëëëëëëë"), wire, "to the wire")
	eq(Names.from_wire(wire), "ëëëëëëëëëë", "from the wire")


func test_bad_base64_is_refused() -> void:
	for wire: String in ["", "TGV", "TGVv=", "TG=v", "T===", "====", "TGV*", "TG Vv", "TGVv\n", "Wm_Dqw==",
			"Sm9zTA==TGVv"]:
		eq(Names.from_wire(wire), "", "bad base64")


func test_bad_utf8_is_refused() -> void:
	# In order: FF; a lone 80; C3 cut off; C3 28; overlong C0 AF; surrogate ED A0 80; "Leo" then C3.
	for wire: String in ["/w==", "gA==", "ww==", "wyg=", "wK8=", "7aCA", "TGVvww=="]:
		eq(Names.from_wire(wire), "", "bad UTF-8")


func test_control_characters_on_the_wire_are_refused() -> void:
	# In order: Leo 00; 00; Leo 00 x; Leo 0A; 09 Leo; Leo 7F; Leo C2 85.
	for wire: String in ["TGVvAA==", "AA==", "TGVvAHg=", "TGVvCg==", "CUxlbw==", "TGVvfw==", "TGVvwoU="]:
		eq(Names.from_wire(wire), "", "control character")


func test_every_rule_is_checked_again_on_arrival() -> void:
	# In order: 11 letters; "a.b"; three spaces; Hebrew alef D7 90; U+1F600 F0 9F 98 80.
	for wire: String in ["QWJjZGVmZ2hpams=", "YS5i", "ICAg", "15A=", "8J+YgA=="]:
		eq(Names.from_wire(wire), "", "rule broken")
