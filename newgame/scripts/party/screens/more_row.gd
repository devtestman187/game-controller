## One row of More: a card with the setting's name and, under it, either one button a choice with the chosen one marked,
## or minus, the value and plus. A card too low for that has them beside the name, on one line. It holds no setting: the page says which step is shown, and hears what was pressed.
extends Panel

## A choice was pressed: its step.
signal picked(index: int)
## Minus or plus was pressed: -1 or 1.
signal stepped(by: int)

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

## Text sizes as shares of the safe height.
const NAME_TEXT := 0.048
const CHOICE_TEXT := 0.05
## The room around the parts: at the sides as a share of the row's width, above and below as a share of the safe
## height (more below, so a chosen button's thick frame stays off the card's), and between two buttons as a share of
## the row's width.
const SIDE := 0.03
const PAD_OVER := 0.002
const PAD_UNDER := 0.013
const GAP := 0.02
## Minus and plus, as a share of the room inside the row.
const STEP_WIDE := 0.3
## The most of an equal share a choice's word takes before the widths follow the words.
const WORD_WIDE := 0.85

## The choices left to right, or minus and plus.
var buttons: Array[Button] = []

var _texts: PackedStringArray
var _name: Label
## Null on a row of choices.
var _value: Label
var _index := -1
var _high := 0.0


func _init(key: String, words: String, texts: PackedStringArray, with_steps: bool) -> void:
	name = "Row_" + key
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts = texts
	_name = Style.label(words, Style.title_font(), 16)
	_name.name = key + "_name"
	add_child(_name)
	if with_steps:
		_value = Style.label("", Style.number_font(), 16)
		_value.name = key + "_value"
		_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_value)
		_add_step(key + "_minus", "-", -1)
		_add_step(key + "_plus", "+", 1)
		return
	for i in texts.size():
		var b := _add_button("%s_%d" % [key, i], texts[i])
		b.pressed.connect(func() -> void: picked.emit(i))


## The lowest a card can be and still hold its name over a button with a finger's room.
static func least_high(area: Rect2) -> float:
	var name_high := Style.title_font().get_height(int(area.size.y * NAME_TEXT))
	return ceilf(area.size.y * (PAD_OVER + PAD_UNDER) + name_high) + Parts.Limits.MIN_TOUCH_PX


## Shows that step. True when something on screen changed.
func put(index: int) -> bool:
	if index == _index:
		return false
	_index = index
	_show()
	return true


## The button a remote starts on: the chosen one.
func chosen() -> Button:
	return buttons[0] if _value != null else buttons[maxi(_index, 0)]


func lay_out(rect: Rect2, area: Rect2) -> void:
	position = rect.position
	size = rect.size
	_high = area.size.y
	add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(_high), _high))
	var side := rect.size.x * SIDE
	_name.add_theme_font_size_override("font_size", int(_high * NAME_TEXT))
	Style.fit(_name)
	_name.position = Vector2(side, _high * PAD_OVER)
	var top := _name.position.y + _name.size.y
	var left := side
	if rect.size.y < least_high(area):
		# One line: the name at the left, the buttons in what is left of the width, over the card's whole height.
		top = _high * PAD_OVER * 2.0
		left = ceilf(side * 2.0 + _name.size.x)
		_name.position.y = (rect.size.y - _name.size.y) / 2.0
	var room := Rect2(left, top, rect.size.x - side - left, rect.size.y - top - _high * PAD_UNDER)
	if _value != null:
		_lay_out_steps(room, area)
	else:
		_lay_out_choices(room, area)
	_show()


func _lay_out_choices(room: Rect2, area: Rect2) -> void:
	var gap := size.x * GAP
	var wides := _choice_wides(room.size.x - gap * (buttons.size() - 1), area)
	var left := room.position.x
	for i in buttons.size():
		var at := Vector2(left, room.position.y)
		Parts.place(buttons[i], Rect2(at, Vector2(wides[i], room.size.y)), CHOICE_TEXT, area)
		left += wides[i] + gap


## Equal widths, unless a word would fill its button: then each button is as wide as its word needs, plus an equal
## share of what is left.
func _choice_wides(room: float, area: Rect2) -> PackedFloat32Array:
	var needs := PackedFloat32Array()
	var sum := 0.0
	var widest := 0.0
	for b in buttons:
		Parts.place(b, Rect2(), CHOICE_TEXT, area)
		var need := b.get_minimum_size().x
		needs.append(need)
		sum += need
		widest = maxf(widest, need)
	var equal := room / buttons.size()
	var spare := (room - sum) / buttons.size()
	for i in needs.size():
		needs[i] = equal if widest <= equal * WORD_WIDE else needs[i] + spare
	return needs


func _lay_out_steps(room: Rect2, area: Rect2) -> void:
	# Never narrower than a finger, also where the name took part of the line.
	var step := Vector2(maxf(room.size.x * STEP_WIDE, Parts.Limits.MIN_TOUCH_PX), room.size.y)
	Parts.place(buttons[0], Rect2(room.position, step), CHOICE_TEXT, area)
	Parts.place(buttons[1], Rect2(Vector2(room.end.x - step.x, room.position.y), step), CHOICE_TEXT, area)
	_value.add_theme_font_size_override("font_size", int(_high * CHOICE_TEXT))
	# A pixel clear of both buttons, so that rounding never makes the value and one of them overlap.
	_value.position = Vector2(room.position.x + step.x + 1.0, room.position.y)
	_value.size = Vector2(room.size.x - step.x * 2.0 - 2.0, room.size.y)


## A minus or plus with nowhere to go is greyed; it keeps the focus.
func _show() -> void:
	if _index < 0:
		return
	if _value != null:
		_value.text = _texts[_index]
		Parts.set_off(buttons[0], _index == 0)
		Parts.set_off(buttons[1], _index == _texts.size() - 1)
	elif _high > 0.0:
		for i in buttons.size():
			Parts.mark(buttons[i], i == _index, _high)


func _add_step(node_name: String, sign_text: String, by: int) -> void:
	_add_button(node_name, sign_text).pressed.connect(func() -> void: stepped.emit(by))


func _add_button(node_name: String, words: String) -> Button:
	var b := Parts.button(node_name, words)
	add_child(b)
	buttons.append(b)
	return b
