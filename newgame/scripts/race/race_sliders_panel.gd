## The sliders panel, in the middle of the safe area: Reset, the title and Back, then a row for each slider with its
## label, minus, the value and plus. Touch, mouse, keys, remote and pad all press the same buttons.
extends Control

const Style := preload("res://scripts/style.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const SliderRow := preload("res://scripts/race/race_slider.gd")
const Options := preload("res://scripts/race/race_options.gd")

## by: -1 for minus, 1 for plus.
signal stepped(row: int, by: int)
signal reset_pressed
signal back_pressed

## Sizes as shares of the safe height. Six lines of ROW_TALL with their gaps fit in it; on a 369 px high safe area a
## button is 48 px, what a finger can hit.
const ROW_TALL := 0.132
const GAP := 0.02
const TEXT_HIGH := 0.055
const TITLE_HIGH := 0.08
## Minus and plus, as shares of a row's height: wider than high, so that a small finger does not miss.
const STEP_WIDE := 1.5

var title: Label
var reset: Button
var back: Button
var names: Array[Label] = []
var shown: Array[Label] = []
var minus: Array[Button] = []
var plus: Array[Button] = []

var _panel := Panel.new()
var _rows: Array[SliderRow] = Sliders.all()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.name = "Card"
	var box := StyleBoxFlat.new()
	box.bg_color = Style.CARD
	box.border_color = Style.INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(20)
	_panel.add_theme_stylebox_override("panel", box)
	add_child(_panel)
	title = _label("Title", "Sliders", Style.title_font())
	reset = _button("Reset", "Reset")
	reset.pressed.connect(reset_pressed.emit)
	back = _button("Back", "Back")
	back.pressed.connect(back_pressed.emit)
	for i in _rows.size():
		names.append(_label("Name_" + _rows[i].key, _rows[i].words, Style.number_font()))
		minus.append(_stepper("Minus_" + _rows[i].key, "-", i, -1))
		shown.append(_label("Value_" + _rows[i].key, "", Style.number_font()))
		shown[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.append(_stepper("Plus_" + _rows[i].key, "+", i, 1))
	_link_focus()


func show_values(options: Options) -> void:
	for i in _rows.size():
		shown[i].text = _rows[i].text_of(options)


## Shows the panel with the first row chosen, for a remote or pad.
func open() -> void:
	show()
	minus[0].grab_focus()


func lay_out(safe: Rect2) -> void:
	var high := safe.size.y
	var gap := high * GAP
	var tall := high * ROW_TALL
	var step := Vector2(tall * STEP_WIDE, tall)
	var name_wide := 0.0
	var value_wide := 0.0
	for i in _rows.size():
		name_wide = maxf(name_wide, _size_text(names[i], high * TEXT_HIGH, names[i].text))
		for text in _rows[i].texts:
			value_wide = maxf(value_wide, _size_text(shown[i], high * TEXT_HIGH, text))
	title.add_theme_font_size_override("font_size", roundi(high * TITLE_HIGH))
	Style.fit(title)
	var wide := gap * 5.0 + name_wide + step.x * 2.0 + value_wide
	_panel.size = Vector2(wide, (tall + gap) * (_rows.size() + 1) + gap)
	_panel.position = safe.get_center() - _panel.size / 2.0
	_place_header(high, step)
	for i in _rows.size():
		var y := gap + (tall + gap) * (i + 1)
		var x := wide - gap - step.x
		plus[i].position = Vector2(x, y)
		x -= gap + value_wide
		shown[i].size = Vector2(value_wide, shown[i].size.y)
		shown[i].position = Vector2(x, y + (tall - shown[i].size.y) / 2.0)
		minus[i].position = Vector2(x - gap - step.x, y)
		names[i].position = Vector2(gap, y + (tall - names[i].size.y) / 2.0)
		for b: Button in [minus[i], plus[i]]:
			b.add_theme_font_size_override("font_size", roundi(high * TITLE_HIGH))
			b.size = step


# Reset at the left, the title in the middle, Back at the right.
func _place_header(high: float, step: Vector2) -> void:
	var gap := high * GAP
	for b: Button in [reset, back]:
		b.add_theme_font_size_override("font_size", roundi(high * TEXT_HIGH))
		b.size = Vector2(maxf(step.x * 1.5, b.get_minimum_size().x), step.y)
	reset.position = Vector2(gap, gap)
	back.position = Vector2(_panel.size.x - gap - back.size.x, gap)
	title.position = Vector2((_panel.size.x - title.size.x) / 2.0, gap + (step.y - title.size.y) / 2.0)


# Sizes the label for that text and returns its width.
func _size_text(l: Label, px: float, text: String) -> float:
	var now := l.text
	l.add_theme_font_size_override("font_size", roundi(px))
	l.text = text
	Style.fit(l)
	var wide := l.size.x
	l.text = now
	return wide


func _label(node_name: String, text: String, font: Font) -> Label:
	var l := Style.label(text, font, 16)
	l.name = node_name
	_panel.add_child(l)
	return l


func _button(node_name: String, text: String) -> Button:
	var b := Style.button(text)
	b.name = node_name
	_panel.add_child(b)
	return b


func _stepper(node_name: String, text: String, row: int, by: int) -> Button:
	var b := _button(node_name, text)
	b.pressed.connect(func() -> void: stepped.emit(row, by))
	return b


## Up and down walk the rows and keep the column; left and right cross a row. The top line is Reset and Back.
func _link_focus() -> void:
	var lines: Array[Array] = [[reset, back]]
	for i in _rows.size():
		lines.append([minus[i], plus[i]])
	var all: Array[Button] = []
	for line: Array in lines:
		all.append_array(line)
	for r in lines.size():
		for c in 2:
			var b: Button = lines[r][c]
			b.focus_neighbor_left = b.get_path_to(lines[r][0])
			b.focus_neighbor_right = b.get_path_to(lines[r][1])
			b.focus_neighbor_top = b.get_path_to(lines[maxi(r - 1, 0)][c])
			b.focus_neighbor_bottom = b.get_path_to(lines[mini(r + 1, lines.size() - 1)][c])
			var at := all.find(b)
			b.focus_next = b.get_path_to(all[(at + 1) % all.size()])
			b.focus_previous = b.get_path_to(all[at - 1])
