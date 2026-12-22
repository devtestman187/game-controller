## A slider big enough for a child's finger: its word and plain number on top, under them a thick bar with a round
## knob. A finger or the mouse presses or drags anywhere on it; with the focus, left and right (keys, remote or pad)
## move it one step, and up and down go to the next control.
extends Range

const Style := preload("res://scripts/style.gd")

## The least height of the whole control.
const MIN_HEIGHT_PX := 64.0
## Shares of the control's height: the words' text and row.
const FONT_SHARE := 0.22
const WORDS_SHARE := 0.4
## Shares of the bar's height: the knob's radius and the track's thickness.
const KNOB_SHARE := 0.42
const TRACK_SHARE := 0.3
const EDGE_PX := 3.0
const FOCUS_PX := 6.0
const CORNERS := 40

var _word := Style.label("", Style.title_font(), 16)
var _number := Style.label("", Style.number_font(), 16)
var _suffix := ""
var _pressed := false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(MIN_HEIGHT_PX, MIN_HEIGHT_PX)
	_word.name = "SliderWord"
	_number.name = "SliderNumber"
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_word)
	add_child(_number)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(_place)
	value_changed.connect(func(_value: float) -> void: _refresh())


## The ends and step are Range's min_value, max_value and step; set those first.
func setup(word: String, suffix: String) -> void:
	_word.text = word
	_suffix = suffix
	_refresh()


func shown_text() -> String:
	return _number.text


## Shows a value without saying that the player changed it.
func put(number: float) -> void:
	set_value_no_signal(number)
	_refresh()


func _refresh() -> void:
	_number.text = str(roundi(value)) + _suffix
	queue_redraw()


func _place() -> void:
	var row := size.y * WORDS_SHARE
	for label: Label in [_word, _number]:
		label.add_theme_font_size_override("font_size", roundi(size.y * FONT_SHARE))
		label.position = Vector2.ZERO
		label.size = Vector2(size.x, row)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	queue_redraw()


## The bar under the words.
func _bar() -> Rect2:
	var top := size.y * WORDS_SHARE
	return Rect2(0, top, size.x, size.y - top)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_pressed = button.pressed
		if _pressed:
			grab_focus()
			_take(button.position.x)
		accept_event()
	elif motion != null and _pressed:
		_take(motion.position.x)
		accept_event()
	elif event.is_action_pressed("ui_left", true):
		value -= step
		accept_event()
	elif event.is_action_pressed("ui_right", true):
		value += step
		accept_event()


## The knob's middle goes where the finger is; the ends of its way are a knob's radius in.
func _take(x: float) -> void:
	var radius := _bar().size.y * KNOB_SHARE
	var share := clampf((x - radius) / maxf(1.0, size.x - 2.0 * radius), 0.0, 1.0)
	value = min_value + share * (max_value - min_value)


func _draw() -> void:
	var bar := _bar()
	var radius := bar.size.y * KNOB_SHARE
	var middle := bar.get_center().y
	var thick := bar.size.y * TRACK_SHARE
	var track := Rect2(radius, middle - thick / 2.0, size.x - 2.0 * radius, thick)
	draw_rect(track, Style.CARD)
	draw_rect(Rect2(track.position, Vector2(track.size.x * ratio, thick)), Style.ACCENT)
	draw_rect(track, Style.INK, false, EDGE_PX)
	var knob := Vector2(radius + track.size.x * ratio, middle)
	draw_circle(knob, radius, Style.CARD)
	var edge := FOCUS_PX if has_focus() else EDGE_PX
	draw_arc(knob, radius - edge / 2.0, 0.0, TAU, CORNERS, Style.ACCENT if has_focus() else Style.INK, edge, true)
