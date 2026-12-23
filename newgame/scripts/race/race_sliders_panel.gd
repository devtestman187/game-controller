## The sliders panel, in the middle of the safe area: Reset, the title and Back, then two columns of four rows, each
## with its label, minus, the value and plus (big_slider.gd). Where a column is too narrow for one line, the label
## stands over its buttons, so that the text never gets smaller. Touch, mouse, keys, remote and pad all press the same
## buttons.
extends Control

const Style := preload("res://scripts/style.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const SliderRow := preload("res://scripts/race/race_slider.gd")
const BigSlider := preload("res://scripts/big_slider.gd")
const Options := preload("res://scripts/race/race_options.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")

## The player moved a row to that step.
signal picked(row: int, index: int)
signal reset_pressed
signal back_pressed

## Sizes as shares of the safe height. A header and ROWS lines of ROW_TALL with their gaps fit in it; on a 369 px high
## safe area a button is 48 px, what a finger can hit.
const ROW_TALL := 0.132
const GAP := 0.02
const TEXT_HIGH := 0.055
const TITLE_HIGH := 0.08
## Minus and plus at their widest, as a share of a row's height: wider than high, so that a small finger does not miss.
const STEP_WIDE := 1.5
## The least width of minus and plus on one line; narrower than this, the labels go over the buttons.
const STEP_LEAST_PX := 48.0
## Rows in each column, and the space between the columns in gaps, so that a row is not read across into the next.
const ROWS := 4
const BETWEEN_GAPS := 3.0

var title: Label
var reset: Button
var back: Button
## The parts of the rows: the left column top to bottom, then the right.
var names: Array[Label] = []
var shown: Array[Label] = []
var minus: Array[Button] = []
var plus: Array[Button] = []

var _panel := Panel.new()
var _rows: Array[SliderRow] = Sliders.every()
var _sliders: Array[BigSlider] = []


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
	title = Style.label("Sliders", Style.title_font(), 16)
	title.name = "Title"
	_panel.add_child(title)
	reset = _button("Reset", "Reset")
	reset.pressed.connect(reset_pressed.emit)
	back = _button("Back", "Back")
	back.pressed.connect(back_pressed.emit)
	for i in _rows.size():
		_add_row(i)
	_link_focus()


## The tilt does nothing in Behind, so its row is greyed out there.
func show_values(options: Options) -> void:
	for i in _rows.size():
		_sliders[i].put(_rows[i].index_in(options))
		if _rows[i].key == "camera_tilt_deg":
			_sliders[i].set_off(options.camera_view == CameraAbove.View.BEHIND)
	_link_focus()


## Shows the panel with the first row chosen, for a remote or pad.
func open() -> void:
	show()
	minus[0].grab_focus()


func lay_out(safe: Rect2) -> void:
	var high := safe.size.y
	var gap := high * GAP
	var tall := high * ROW_TALL
	title.add_theme_font_size_override("font_size", roundi(high * TITLE_HIGH))
	Style.fit(title)
	for b: Button in minus + plus:
		b.add_theme_font_size_override("font_size", roundi(high * TITLE_HIGH))
	var words := _column_words(high * TEXT_HIGH)
	# Three gaps inside each column, the card's edges, the space between the columns, and paper left at each side.
	var step_room := (safe.size.x - words[0].x - words[0].y - words[1].x - words[1].y
		- gap * (10.0 + BETWEEN_GAPS)) / 4.0
	var stacked := step_room < STEP_LEAST_PX
	var step := _stacked_step(safe, words) if stacked else Vector2(minf(step_room, tall * STEP_WIDE), tall)
	var line := names[0].size.y + step.y if stacked else tall
	var wide := PackedFloat64Array()
	for column in words:
		var buttons := step.x * 2.0 + column.y
		wide.append(maxf(column.x, buttons + gap * 2.0) if stacked else column.x + buttons + gap * 3.0)
	_panel.size = Vector2(gap * (2.0 + BETWEEN_GAPS) + wide[0] + wide[1], gap * 2.0 + tall + (line + gap) * ROWS)
	_panel.position = safe.get_center() - _panel.size / 2.0
	_place_header(gap, high * TEXT_HIGH, Vector2(step.x, tall))
	for i in _rows.size():
		var column := floori(i / float(ROWS))
		var left := gap if column == 0 else gap * (1.0 + BETWEEN_GAPS) + wide[0]
		_sliders[i].position = Vector2(left, gap * 2.0 + tall + (line + gap) * (i % ROWS))
		_sliders[i].size = Vector2(wide[column], line)
		if stacked:
			_sliders[i].lay_stacked(words[column].y, step, gap)
		else:
			_sliders[i].lay_line(words[column].y, step, gap)


# Sizes the labels and returns, for each column, the widest label (x) and value (y).
func _column_words(px: float) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	for i in _rows.size():
		var column := floori(i / float(ROWS))
		out[column].x = maxf(out[column].x, _size_text(names[i], px, names[i].text))
		for text in _rows[i].texts:
			out[column].y = maxf(out[column].y, _size_text(shown[i], px, text))
	return out


# Minus and plus with the label over them: as high as four rows leave room for under the header, with the card's edges
# and a gap of paper above and below it, and as wide as half the safe width allows beside the value.
func _stacked_step(safe: Rect2, words: Array[Vector2]) -> Vector2:
	var high := safe.size.y
	var gap := high * GAP
	var tall := high * ROW_TALL
	var column_room := (safe.size.x - gap * (4.0 + BETWEEN_GAPS)) / 2.0
	var wide := (column_room - maxf(words[0].y, words[1].y) - gap * 2.0) / 2.0
	return Vector2(minf(wide, tall * STEP_WIDE), minf(tall, (high - tall - gap * 4.0) / ROWS - names[0].size.y - gap))


# Reset at the left, the title in the middle, Back at the right.
func _place_header(gap: float, px: float, step: Vector2) -> void:
	for b: Button in [reset, back]:
		b.add_theme_font_size_override("font_size", roundi(px))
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


func _button(node_name: String, text: String) -> Button:
	var b := Style.button(text)
	b.name = node_name
	_panel.add_child(b)
	return b


func _add_row(index: int) -> void:
	var row := _rows[index]
	var slider := BigSlider.new(true)
	slider.name = "Row_" + row.key
	slider.setup_choices(row.words, row.texts)
	slider.word_label.name = "Name_" + row.key
	slider.number_label.name = "Value_" + row.key
	slider.minus.name = "Minus_" + row.key
	slider.plus.name = "Plus_" + row.key
	slider.value_changed.connect(func(number: float) -> void: picked.emit(index, roundi(number)))
	_panel.add_child(slider)
	_sliders.append(slider)
	names.append(slider.word_label)
	shown.append(slider.number_label)
	minus.append(slider.minus)
	plus.append(slider.plus)


## Up and down walk a column of buttons; left and right cross the line, from column to column. The top line is Reset,
## over the left column, and Back, over the right. A greyed button is passed by.
func _link_focus() -> void:
	var lines: Array[Array] = []
	for r in ROWS:
		var line: Array[Button] = []
		for b: Button in [minus[r], plus[r], minus[r + ROWS], plus[r + ROWS]]:
			line.append(null if b.disabled else b)
		lines.append(line)
	for r in ROWS:
		for c in lines[r].size():
			var b: Button = lines[r][c]
			if b == null:
				continue
			var up: Button = lines[r - 1][c] if r > 0 else (reset if c < 2 else back)
			var down: Button = lines[r + 1][c] if r < ROWS - 1 else null
			_link(b, _beside(lines[r], c, -1), up, _beside(lines[r], c, 1), down if down != null else b)
	_link(reset, reset, reset, back, minus[0])
	_link(back, reset, back, back, plus[ROWS])
	_link_tabs()


# The next button of the line that way, or the one at `from` when there is none.
func _beside(line: Array, from: int, way: int) -> Button:
	var at := from + way
	while at >= 0 and at < line.size():
		if line[at] != null:
			return line[at]
		at += way
	return line[from]


func _link(b: Button, left: Button, up: Button, right: Button, down: Button) -> void:
	b.focus_neighbor_left = b.get_path_to(left)
	b.focus_neighbor_top = b.get_path_to(up)
	b.focus_neighbor_right = b.get_path_to(right)
	b.focus_neighbor_bottom = b.get_path_to(down)


# Tab goes through the header, the left column and then the right.
func _link_tabs() -> void:
	var all: Array[Button] = [reset, back]
	for i in _rows.size():
		for b: Button in [minus[i], plus[i]]:
			if not b.disabled:
				all.append(b)
	for i in all.size():
		all[i].focus_next = all[i].get_path_to(all[(i + 1) % all.size()])
		all[i].focus_previous = all[i].get_path_to(all[i - 1])
