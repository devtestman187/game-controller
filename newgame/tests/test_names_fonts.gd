## Every character a name may have is in both fonts of style.gd, so no name shows as empty boxes.
extends "res://tests/case.gd"

const Names := preload("res://scripts/party/party_names.gd")
const Style := preload("res://scripts/style.gd")

const FIRST_PRINTING := 32
const FIRST_SURROGATE := 0xD800
const LAST_SURROGATE := 0xDFFF
const END_OF_PLANE := 0x10000
## 26 small and 26 big letters, 10 digits, space, hyphen, apostrophe.
const PLAIN_COUNT := 65


## Every character the rules take, asked one at a time between two plain letters.
func _allowed() -> Array[int]:
	var out: Array[int] = []
	for code in range(FIRST_PRINTING, END_OF_PLANE):
		if code >= FIRST_SURROGATE and code <= LAST_SURROGATE:
			continue
		var name := "a" + String.chr(code) + "a"
		if Names.clean(name) == name:
			out.append(code)
	return out


func _lacking(font: Font, codes: Array[int]) -> Array[String]:
	var out: Array[String] = []
	for code in codes:
		if not font.has_char(code):
			out.append("U+%04X" % code)
	return out


func test_both_fonts_have_every_allowed_character() -> void:
	var codes := _allowed()
	# Plain ones and at least the 62 accented letters of U+00C0 to U+00FF, or this test looks at nothing.
	check(codes.size() >= PLAIN_COUNT + 62, "only %d characters are allowed" % codes.size())
	for font: Font in [Style.title_font(), Style.number_font()]:
		eq(_lacking(font, codes), [] as Array[String], "allowed but not in the font")


func test_the_font_question_can_say_no() -> void:
	# Neither font has Chinese: if this finds it, has_char proves nothing above.
	for font: Font in [Style.title_font(), Style.number_font()]:
		eq(_lacking(font, [0x4E2D] as Array[int]), ["U+4E2D"] as Array[String], "a letter no font here has")
