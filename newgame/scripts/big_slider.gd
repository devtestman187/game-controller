## The slider of every settings page: a word and a value, big enough for a child's finger. It comes two ways. With a
## bar: the word and number on top, under them a thick bar with a round knob; a finger or the mouse presses or drags
## anywhere on it, and with the focus, left and right (keys, remote or pad) move it one step, and up and down go to the
## next control. With buttons: the word, minus, the value and plus on one line; the buttons take the focus and the
## finger.
extends Range

const Style := preload("res://scripts/style.gd")
const StickLatch := preload("res://scripts/stick_latch.gd")

## The least height of the control with a bar.
const MIN_HEIGHT_PX := 64.0
## Shares of the height of the control with a bar: the words' text and row.
const FONT_SHARE := 0.22
const WORDS_SHARE := 0.4
## Shares of the bar's height: the knob's radius and the track's thickness.
const KNOB_SHARE := 0.42
const TRACK_SHARE := 0.3
const EDGE_PX := 3.0
const FOCUS_PX := 6.0
const CORNERS := 40

var word_label: Label
var number_label: Label
## Null on a slider with a bar.
var minus: Button
var plus: Button

var _suffix := ""
## What each value reads as, from value 0 on; empty when the value reads as a number.
var _texts := PackedStringArray()
var _pressed := false
var _stick := StickLatch.new()


func _init(with_buttons := false) -> void:
	word_label = Style.label("", Style.number_font() if with_buttons else Style.title_font(), 16)
	number_label = Style.label("", Style.number_font(), 16)
	add_child(word_label)
	value_changed.connect(func(_value: float) -> void: _refresh())
	if with_buttons:
		_add_buttons()
	else:
		_add_bar()


## A slider with a bar. The ends and step are Range's min_value, max_value and step; set those first.
func setup(word: String, suffix: String) -> void:
	word_label.text = word
	_suffix = suffix
	_refresh()


## A slider whose values are a list: value 0 reads as the first text, each step is the next one.
func setup_choices(word: String, texts: PackedStringArray) -> void:
	word_label.text = word
	_texts = texts
	max_value = texts.size() - 1
	_refresh()


func shown_text() -> String:
	return number_label.text


## Shows a value without saying that the player changed it.
func put(number: float) -> void:
	set_value_no_signal(number)
	_refresh()


## Places the parts of a slider with buttons: the word at the left, then minus, the value and plus at the right end.
## The labels have their text size already.
func lay_line(value_wide: float, button: Vector2, gap: float) -> void:
	plus.position = Vector2(size.x - button.x, 0)
	number_label.size = Vector2(value_wide, number_label.size.y)
	number_label.position = Vector2(plus.position.x - gap - value_wide, (button.y - number_label.size.y) / 2.0)
	minus.position = Vector2(number_label.position.x - gap - button.x, 0)
	word_label.size = word_label.get_minimum_size()
	word_label.position = Vector2(0, (button.y - word_label.size.y) / 2.0)
	for b: Button in [minus, plus]:
		b.size = button


## For a column too narrow for one line: minus at the left, plus at the right and, between them, the word over the
## value. As high as the two texts, or as a button where that is more.
func lay_beside(button: Vector2, gap: float) -> void:
	minus.position = Vector2(0, (size.y - button.y) / 2.0)
	plus.position = Vector2(size.x - button.x, minus.position.y)
	var top := (size.y - word_label.size.y - number_label.size.y) / 2.0
	var wide := size.x - (button.x + gap) * 2.0
	for label: Label in [word_label, number_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(button.x + gap, top)
		label.size = Vector2(wide, label.size.y)
		top += label.size.y
	for b: Button in [minus, plus]:
		b.size = button


## Greys out a slider with buttons whose value does nothing just now: its buttons take no press and no focus.
func set_off(off: bool) -> void:
	for b: Button in [minus, plus]:
		b.disabled = off
		b.focus_mode = Control.FOCUS_NONE if off else Control.FOCUS_ALL
	for label: Label in [word_label, number_label]:
		label.add_theme_color_override("font_color", Style.DISABLED_INK if off else Style.INK)


func _add_buttons() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	minus = _button("-", -1)
	add_child(number_label)
	plus = _button("+", 1)


func _button(sign_text: String, by: int) -> Button:
	var b := Style.button(sign_text)
	b.pressed.connect(func() -> void: value += by * step)
	add_child(b)
	return b


func _add_bar() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(MIN_HEIGHT_PX, MIN_HEIGHT_PX)
	word_label.name = "SliderWord"
	number_label.name = "SliderNumber"
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(number_label)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	# A stick let go while the focus is elsewhere is never heard here.
	focus_exited.connect(_stick.clear)
	resized.connect(_place)


func _refresh() -> void:
	number_label.text = str(roundi(value)) + _suffix if _texts.is_empty() else _texts[roundi(value)]
	queue_redraw()


func _place() -> void:
	var row := size.y * WORDS_SHARE
	for label: Label in [word_label, number_label]:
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
	var stick := event as InputEventJoypadMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_pressed = button.pressed
		if _pressed:
			grab_focus()
			_take(button.position.x)
		accept_event()
	elif motion != null and _pressed:
		_take(motion.position.x)
		accept_event()
	elif stick != null and stick.axis == JOY_AXIS_LEFT_X:
		_on_stick(stick)
	elif event.is_action_pressed("ui_left", true):
		value -= step
		accept_event()
	elif event.is_action_pressed("ui_right", true):
		value += step
		accept_event()


# A stick sends an event for every move while it is pushed; only the start of a push steps. All of the push is taken,
# so the focus stays on the bar.
func _on_stick(motion: InputEventJoypadMotion) -> void:
	var way := StickLatch.way_of(motion)
	if not _stick.repeats(motion):
		value += way * step
	if way != 0:
		accept_event()


## The knob's middle goes where the finger is; the ends of its way are a knob's radius in.
func _take(x: float) -> void:
	var radius := _bar().size.y * KNOB_SHARE
	var share := clampf((x - radius) / maxf(1.0, size.x - 2.0 * radius), 0.0, 1.0)
	value = min_value + share * (max_value - min_value)


func _draw() -> void:
	if minus != null:
		return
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
