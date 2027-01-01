## A player's name: what is allowed, the number a double gets, and its form on the wire. Rules only. A refused name
## comes back as "" and nothing is written anywhere: names never go into logs or error texts. Each name that passes is
## noted in memory (heard_names.gd), so that error_notes.gd can take it out of an error text.
extends RefCounted

const Limits := preload("res://scripts/limits.gd")
const HeardNames := preload("res://scripts/stats/heard_names.gd")

## What a player without a name of their own is called, before their number (owner).
const UNNAMED := "Player"

## Longest name, in characters: what a 6-year-old's screen holds in large letters.
const MAX_CHARS := 10
## A double is cut to this before its number, so " 2" still fits in MAX_CHARS.
const CUT_CHARS := 8
## A party has at most this many players, so no number goes higher.
const MAX_PLAYERS := Limits.SEATS

## Every character a name may have, as ranges of code points (first, last). Both fonts of style.gd must have them all
## (test_names_fonts.gd), so a new range needs that test.
const ALLOWED: Array[Vector2i] = [
	Vector2i(0x20, 0x20), Vector2i(0x27, 0x27), Vector2i(0x2D, 0x2D),  # space, apostrophe, hyphen
	Vector2i(0x30, 0x39), Vector2i(0x41, 0x5A), Vector2i(0x61, 0x7A),  # digits, A-Z, a-z
	# Accented letters of Latin-1, without the two signs among them (multiply, divide).
	Vector2i(0xC0, 0xD6), Vector2i(0xD8, 0xF6), Vector2i(0xF8, 0xFF),
	# The only letters past Latin-1 that the title font (Fredoka) has: dotless i, L with stroke, OE, S and Z with caron,
	# Y with diaeresis.
	Vector2i(0x131, 0x131), Vector2i(0x141, 0x142), Vector2i(0x152, 0x153), Vector2i(0x160, 0x161),
	Vector2i(0x178, 0x178), Vector2i(0x17D, 0x17E),
]

## UTF-8 bytes. Every allowed character takes one byte or two, so a longer form is refused without reading it.
const ONE_BYTE_END := 0x80
const TWO_BYTE_FIRST := 0xC2  # C0 and C1 would spell a one-byte character the long way
const TWO_BYTE_LAST := 0xDF
const FOLLOW_FIRST := 0x80
const FOLLOW_LAST := 0xBF
const FOLLOW_BITS := 6
const LEAD_MASK := 0x1F
const FOLLOW_MASK := 0x3F
const FIRST_PRINTING := 0x20
## Whole groups of four, padded only at the end; \z, because $ would let a last line break through.
const BASE64 := "^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?\\z"


## Compiled once: names are read in every party message.
static var _base64 := RegEx.create_from_string(BASE64)

## The curly apostrophe an iPhone types by itself, and the straight one the rules keep.
const CURLY_APOSTROPHE := "\u2019"
const STRAIGHT_APOSTROPHE := "'"

## The name with the spaces around it gone, or "" when a rule refuses it.
static func clean(text: String) -> String:
	# Spaces only: other blank or control characters are refused, not trimmed away.
	# The curly one is made straight first, so the check below sees the one it allows.
	var name := text.lstrip(" ").rstrip(" ").replace(CURLY_APOSTROPHE, STRAIGHT_APOSTROPHE)
	if name.length() > MAX_CHARS:
		return ""
	for i in name.length():
		if not _allowed(name.unicode_at(i)):
			return ""
	HeardNames.note(name)
	return name


## The name of a player who has none: "Player 3", or "Player" while no number (0) is known.
static func nameless(number: int) -> String:
	return "%s %d" % [UNNAMED, number] if number > 0 else UNNAMED


## The name a player gets beside the others' names (both cleaned): itself, or with the first free number from 2.
## "" when every number up to MAX_PLAYERS is taken.
static func unique(cleaned: String, others: Array[String]) -> String:
	var taken: Array[String] = []
	for other in others:
		taken.append(other.to_lower())
	if not taken.has(cleaned.to_lower()):
		return cleaned
	var base := cleaned.left(CUT_CHARS).rstrip(" ")
	for number in range(2, MAX_PLAYERS + 1):
		var numbered := "%s %d" % [base, number]
		if not taken.has(numbered.to_lower()):
			HeardNames.note(numbered)
			return numbered
	return ""


## Base64 of the name's UTF-8, or "" for a refused name.
static func to_wire(text: String) -> String:
	var name := clean(text)
	if name == "":
		return ""
	return Marshalls.raw_to_base64(name.to_utf8_buffer())


## The name a wire form holds, checked with every rule again, or "".
static func from_wire(wire: String) -> String:
	# Checked before decoding: the engine writes an error for bad input.
	if wire == "" or _base64.search(wire) == null:
		return ""
	return clean(_from_utf8(Marshalls.base64_to_raw(wire)))


static func _allowed(code: int) -> bool:
	for span in ALLOWED:
		if code >= span.x and code <= span.y:
			return true
	return false


## Reads UTF-8 of one and two byte characters; "" for anything else. The engine's own reader stops at a zero byte and
## writes an error for bad bytes, so it is not used on what a phone sends.
static func _from_utf8(bytes: PackedByteArray) -> String:
	var out := ""
	var i := 0
	while i < bytes.size():
		var code := bytes[i]
		if code >= ONE_BYTE_END:
			if code < TWO_BYTE_FIRST or code > TWO_BYTE_LAST or i + 1 >= bytes.size():
				return ""
			i += 1
			if bytes[i] < FOLLOW_FIRST or bytes[i] > FOLLOW_LAST:
				return ""
			code = ((code & LEAD_MASK) << FOLLOW_BITS) | (bytes[i] & FOLLOW_MASK)
		if code < FIRST_PRINTING:
			return ""
		out += String.chr(code)
		i += 1
	return out
