## Settings' "Music": the loudness and each game's piece, on a page of its own, as Settings is full on a phone. The room
## under the last row is left for one line: the music maker's credit, once its words are approved.
extends Control

signal back_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const MusicRow := preload("res://scripts/party/screens/music_row.gd")
const Choices := preload("res://scripts/sound/music_choices.gd")
const StickLatch := preload("res://scripts/stick_latch.gd")

const TITLE_WORDS := "Music"
## Shares of the safe area: the title's text, the room under the corner button, a row's height, the room between two
## rows and a row's width.
const TITLE_TEXT := 0.075
const TOP_GAP := 0.08
const ROW_HIGH := 0.17
const ROW_GAP := 0.05
const ROW_WIDE := 0.86

var _title := Style.label(TITLE_WORDS, Style.title_font(), 16)
var _back := Parts.button("Back", "Back")
var _rows: Array[MusicRow] = []
var _latch := StickLatch.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.name = "Title"
	add_child(_title)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	for key: String in [Choices.VOLUME_KEY, "rally", "shape"]:
		var row := MusicRow.new(key)
		add_child(row)
		_rows.append(row)
	_latch.follow(self)


func _input(event: InputEvent) -> void:
	_latch.hold_back(event, self)


## Once, in the tree and laid out. The loudness has the focus, so that no piece starts by itself.
func show_page() -> void:
	_link_focus()
	_rows[0].value.grab_focus()


func lay_out(area: Rect2) -> void:
	var corner := Parts.left_corner_rect(area)
	Parts.place(_back, corner, Parts.CORNER_TEXT, area)
	_title.add_theme_font_size_override("font_size", int(area.size.y * TITLE_TEXT))
	Style.fit(_title)
	_title.position = Vector2(area.get_center().x - _title.size.x / 2.0, corner.get_center().y - _title.size.y / 2.0)
	var high := maxf(area.size.y * ROW_HIGH, Parts.Limits.MIN_TOUCH_PX)
	var wide := area.size.x * ROW_WIDE
	var top := corner.end.y + area.size.y * TOP_GAP
	for i in _rows.size():
		var at := Vector2(area.get_center().x - wide / 2.0, top + (high + area.size.y * ROW_GAP) * i)
		_rows[i].lay_out(Rect2(at, Vector2(wide, high)), area)


## Up and down go through Back and the rows and stop at the ends; Tab goes round them.
func _link_focus() -> void:
	var line: Array[Button] = [_back]
	for row in _rows:
		line.append(row.value)
	for i in line.size():
		var b := line[i]
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_right = NodePath(".")
		b.focus_neighbor_top = b.get_path_to(line[maxi(i - 1, 0)])
		b.focus_neighbor_bottom = b.get_path_to(line[mini(i + 1, line.size() - 1)])
		b.focus_next = b.get_path_to(line[(i + 1) % line.size()])
		b.focus_previous = b.get_path_to(line[i - 1])
