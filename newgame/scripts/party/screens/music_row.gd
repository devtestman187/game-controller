## One row that chooses what is heard: its name, minus, the choice and plus. The choice is the one thing that takes the
## focus, so that left and right step it with a remote or a pad; a finger on minus or plus steps it and chooses the row,
## and a press on the voices' choice turns them over. A step is saved at once, and the music gate follows the saved
## choices.
extends Panel

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const MusicList := preload("res://scripts/sound/music_list.gd")
const Choices := preload("res://scripts/sound/music_choices.gd")

## On a game's choice: the game, "rally" or "shape", which is heard while it has the focus.
const GAME_META := &"music_game"
const WORDS: Dictionary[String, String] = {
	Choices.VOLUME_KEY: "Music", Choices.SOUNDS_KEY: "Sounds", Choices.VOICES_KEY: "Voices",
	"rally": "Rally music", "shape": "Shape Race music"}
## The rows that choose a game's piece.
const GAMES: Array[String] = ["rally", "shape"]
## A stacked row's name, in text sizes.
const NAME_LINE := 1.35
## Text sizes as shares of the safe height, and the smallest the choice shrinks to for a long name.
const NAME_TEXT := 0.048
const CHOICE_TEXT := 0.048
const LEAST_TEXT := 0.04
## Shares of the row's width: the room at the sides and between parts, the name, and minus and plus.
const SIDE := 0.02
const GAP := 0.015
const NAME_WIDE := 0.38
const STEP_WIDE := 0.12
## The room above and below the buttons, as a share of the safe height.
const PAD := 0.008

var value: Button
var minus: Button
var plus: Button
## The least width of minus and plus; a page with room to spare asks for more.
var step_least_px := Parts.Limits.MIN_TOUCH_PX

var _key: String
var _name: Label


func _init(key: String) -> void:
	_key = key
	name = "music_" + key
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = Style.label(WORDS[key], Style.title_font(), 16)
	_name.name = "music_%s_name" % key
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_name)
	minus = _add("minus", "-")
	value = _add("value", "")
	plus = _add("plus", "+")
	if GAMES.has(key):
		value.set_meta(GAME_META, key)
	if key == Choices.VOICES_KEY:
		value.pressed.connect(func() -> void: step(-1 if Choices.current().voices else 1))
	value.gui_input.connect(_on_value_input)
	for side: Button in [minus, plus]:
		side.focus_mode = Control.FOCUS_NONE
		side.pressed.connect(_on_side.bind(-1 if side == minus else 1))


func step(by: int) -> void:
	var choices := Choices.current()
	if choices.at_end(_key, by, MusicList.shared()):
		return
	choices.step(_key, by, MusicList.shared())
	var error := choices.save()
	if error != OK:
		push_error("cannot save the music choice: " + error_string(error))
	refresh()


func refresh() -> void:
	var choices := Choices.current()
	var list := MusicList.shared()
	value.text = choices.shown(_key, list)
	Parts.set_off(minus, choices.at_end(_key, -1, list))
	Parts.set_off(plus, choices.at_end(_key, 1, list))


## The name stands `name_wide` of the row's width beside the buttons; 0 puts it over them, for a narrow row with long
## choices.
func lay_out(rect: Rect2, area: Rect2, name_wide := NAME_WIDE) -> void:
	position = rect.position
	size = rect.size
	var high := area.size.y
	add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	var side := rect.size.x * SIDE
	var gap := rect.size.x * GAP
	var step_wide := maxf(rect.size.x * STEP_WIDE, step_least_px)
	var top := high * PAD
	var left := side
	var line := 0.0
	if name_wide > 0.0:
		left += rect.size.x * name_wide + gap
	else:
		line = high * NAME_TEXT * NAME_LINE
	var tall := rect.size.y - top * 2.0 - line
	_name.add_theme_font_size_override("font_size", int(high * NAME_TEXT))
	_name.position = Vector2(side, top)
	_name.size = Vector2(rect.size.x * name_wide, tall) if name_wide > 0.0 else Vector2(rect.size.x - side * 2.0, line)
	top += line
	var value_wide := rect.size.x - left - step_wide * 2.0 - gap * 2.0 - side
	Parts.place(minus, Rect2(left, top, step_wide, tall), CHOICE_TEXT, area)
	Parts.place(value, Rect2(left + step_wide + gap, top, value_wide, tall), CHOICE_TEXT, area)
	Parts.place(plus, Rect2(rect.size.x - side - step_wide, top, step_wide, tall), CHOICE_TEXT, area)
	refresh()
	_fit_value(high)


## The choice's text is as large as the longest choice still fits in.
func _fit_value(high: float) -> void:
	var words: Array[String] = [Choices.OFF_WORDS, value.text]
	if GAMES.has(_key):
		var pieces := MusicList.shared().of_game(_key)
		for i in pieces.size():
			words.append("%d %s" % [i + 1, pieces[i].title])
	var font := value.get_theme_font("font")
	var room := value.size.x - value.get_theme_stylebox("normal").get_minimum_size().x
	var px := int(high * CHOICE_TEXT)
	for text in words:
		while px > int(high * LEAST_TEXT) \
				and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
	value.add_theme_font_size_override("font_size", px)


func _add(part: String, words: String) -> Button:
	var b := Parts.button("music_%s_%s" % [_key, part], words)
	add_child(b)
	return b


func _on_side(by: int) -> void:
	value.grab_focus()
	step(by)


func _on_value_input(event: InputEvent) -> void:
	for way: Array in [["ui_left", -1], ["ui_right", 1]]:
		var action: String = way[0]
		var by: int = way[1]
		if event.is_action_pressed(action, true):
			step(by)
			value.accept_event()
