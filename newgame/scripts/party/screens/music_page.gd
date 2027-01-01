## Settings' "Sound": the music's and the sounds' loudness, the voices and each game's piece, on a page of its own, as
## Settings is full on a phone. Two columns, so that a phone needs no scrolling, and the credits under them.
extends Control

signal back_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const MusicRow := preload("res://scripts/party/screens/music_row.gd")
const Choices := preload("res://scripts/sound/music_choices.gd")
const StickLatch := preload("res://scripts/stick_latch.gd")

const TITLE_WORDS := "Sound"
const CREDIT_WORDS := "Music made with ACE Music - acemusic.ai"
const VOICES_CREDIT_WORDS := "Hosts' voices made with AI: Qwen3-TTS and dots.tts"
## The left column's rows, whose choices are short; the others stand in the right one, names over their buttons.
const LEFT: Array[String] = [Choices.VOLUME_KEY, Choices.SOUNDS_KEY, Choices.VOICES_KEY]
## Buttons here are at least this high and wide.
const TOUCH_PX := 56.0
## Shares of the safe area's height: the title's and the credit's text, the room under the corner button, a left row's
## height, the room between two rows and the room at the foot.
const TITLE_TEXT := 0.075
const CREDIT_TEXT := 0.028
const TOP_GAP := 0.04
const ROW_HIGH := 0.17
const ROW_GAP := 0.03
const FOOT := 0.02
## The credit's text is never smaller than this.
const CREDIT_LEAST_PX := 14
## Shares of the safe area's width at the sides and between the columns, and of a left row's width for its name.
const SIDE := 0.02
const NAME_WIDE := 0.3

var _title := Style.label(TITLE_WORDS, Style.title_font(), 16)
var _credit := Style.label(CREDIT_WORDS, Style.title_font(), 16)
var _voices_credit := Style.label(VOICES_CREDIT_WORDS, Style.title_font(), 16)
var _back := Parts.button("Back", "Back")
var _rows: Array[MusicRow] = []
var _latch := StickLatch.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.name = "Title"
	add_child(_title)
	_credit.name = "Credit"
	add_child(_credit)
	_voices_credit.name = "VoicesCredit"
	add_child(_voices_credit)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	for key: String in LEFT + MusicRow.GAMES:
		var row := MusicRow.new(key)
		row.step_least_px = TOUCH_PX
		add_child(row)
		_rows.append(row)
	_latch.follow(self)


func _input(event: InputEvent) -> void:
	_latch.hold_back(event, self)


## Once, in the tree and laid out. The music's loudness has the focus, so that no piece starts by itself.
func show_page() -> void:
	_link_focus()
	_rows[0].value.grab_focus()


func lay_out(area: Rect2) -> void:
	var high := area.size.y
	var corner := Parts.left_corner_rect(area)
	corner.size.y = maxf(corner.size.y, TOUCH_PX)
	Parts.place(_back, corner, Parts.CORNER_TEXT, area)
	_title.add_theme_font_size_override("font_size", int(high * TITLE_TEXT))
	Style.fit(_title)
	_title.position = Vector2(area.get_center().x - _title.size.x / 2.0, corner.get_center().y - _title.size.y / 2.0)
	var bottom := area.end.y - high * FOOT
	for line: Label in [_voices_credit, _credit]:
		line.add_theme_font_size_override("font_size", maxi(int(high * CREDIT_TEXT), CREDIT_LEAST_PX))
		Style.fit(line)
		bottom -= line.size.y
		line.position = Vector2(area.get_center().x - line.size.x / 2.0, bottom)
	var top := corner.end.y + high * TOP_GAP
	_lay_out_rows(area, top, _credit.position.y - high * FOOT)


# Both columns are as high together, in the middle of the room from `top` to `bottom`.
func _lay_out_rows(area: Rect2, top: float, bottom: float) -> void:
	var high := area.size.y
	var gap := high * ROW_GAP
	var count := LEFT.size()
	var least := TOUCH_PX + high * MusicRow.PAD * 2.0
	var tall := maxf(minf(high * ROW_HIGH, (bottom - top - gap * (count - 1)) / count), least)
	var block := tall * count + gap * (count - 1)
	var at := Vector2(area.position.x + area.size.x * SIDE, top + maxf(bottom - top - block, 0.0) / 2.0)
	var wide := area.size.x * (1.0 - SIDE * 3.0) / 2.0
	for i in count:
		var rect := Rect2(at + Vector2(0.0, (tall + gap) * i), Vector2(wide, tall))
		_rows[i].lay_out(rect, area, NAME_WIDE)
	var games := MusicRow.GAMES.size()
	var game_tall := (block - gap * (games - 1)) / games
	for i in games:
		var from := at + Vector2(wide + area.size.x * SIDE, (game_tall + gap) * i)
		_rows[count + i].lay_out(Rect2(from, Vector2(wide, game_tall)), area, 0.0)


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
