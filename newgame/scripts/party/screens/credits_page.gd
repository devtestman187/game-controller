## "Credits", from the end of Settings: who made what the game ships, and "Licenses" to their full texts.
extends Control

signal back_chosen
signal licenses_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Focus := preload("res://scripts/party/screens/party_focus.gd")
const CreditWords := preload("res://scripts/party/screens/credit_words.gd")
const PageStick := preload("res://scripts/party/screens/page_stick.gd")

const TITLE_WORDS := "Credits"
const LICENSES_WORDS := "Licenses"
## Shares of the safe area: a line's text, as the words of Settings' switches; its width; the room at the foot.
const TEXT := 0.05
const WIDE := 0.94
const FOOT := 0.04
const LEAST_PX := 14

var _title := Style.label(TITLE_WORDS, Style.title_font(), 16)
var _back := Parts.button("Back", "Back")
var _licenses := Parts.button("Licenses", LICENSES_WORDS)
var _lines: Array[Label] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.name = "Title"
	add_child(_title)
	for i in CreditWords.LINES.size():
		var line := Parts.line("Line%d" % i, CreditWords.LINES[i])
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(line)
		_lines.append(line)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	_licenses.pressed.connect(licenses_chosen.emit)
	add_child(_licenses)
	PageStick.new(self)


## Once, in the tree and laid out.
func show_page() -> void:
	Focus.column([_back, _licenses])
	_back.grab_focus()


## Back from "Licenses".
func focus_licenses() -> void:
	_licenses.grab_focus()


func lay_out(area: Rect2) -> void:
	var corner := Parts.left_corner_rect(area)
	Parts.place(_back, corner, Parts.CORNER_TEXT, area)
	Parts.place_title(_title, area, corner)
	var size := Parts.corner_rect(area).size
	var foot := Vector2(area.get_center().x - size.x / 2.0, area.end.y - area.size.y * FOOT - size.y)
	Parts.place(_licenses, Rect2(foot, size), Parts.CORNER_TEXT, area)
	_lay_out_lines(area, corner.end.y, foot.y)


# One size for all the lines: the largest, up to px, at which each stays whole on one line, and never under the floor.
func _text_px(px: int, wide: float) -> int:
	for line in _lines:
		var font := line.get_theme_font("font")
		while px > LEAST_PX and font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
			px -= 1
	return maxi(px, LEAST_PX)


# The lines share the room between the top line and the button; each stands in the middle of its share.
func _lay_out_lines(area: Rect2, top: float, bottom: float) -> void:
	var wide := area.size.x * WIDE
	var share := (bottom - top) / _lines.size()
	var px := _text_px(int(area.size.y * TEXT), wide)
	for i in _lines.size():
		var line := _lines[i]
		line.add_theme_font_size_override("font_size", px)
		line.size = Vector2(wide, 0.0)
		var high := line.get_line_count() * float(line.get_line_height())
		line.size = Vector2(wide, high)
		line.position = Vector2(area.get_center().x - wide / 2.0, top + share * i + (share - high) / 2.0)
