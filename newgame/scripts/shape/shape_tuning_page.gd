## The sliders page of Shape Race: Back and the title on top, then the sliders, the Floating stick switch and Reset in
## two columns. It writes into the values it is shown and says so; the scene saves them.
extends Control

signal changed
signal back_pressed

const Style := preload("res://scripts/style.gd")
const BigSlider := preload("res://scripts/big_slider.gd")
const Knob := preload("res://scripts/shape/shape_knob.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const End := preload("res://scripts/shape/shape_end.gd")

## Player words; placeholders. The title is the choice's button that leads here.
const TITLE_WORD := "Settings"
const RESET_WORD := "Reset"
const FLOATING_WORD := "Floating stick: "
const ON_WORD := "On"
const OFF_WORD := "Off"
## Shares of the safe area's height.
const MARGIN := 0.025
const HEADER := 0.17
const TITLE_FONT := 0.09
const BUTTON_FONT := 0.07
## Shares of the safe area's width: Back, and Reset.
const BACK_WIDTH := 0.17
const RESET_WIDTH := 0.25
## A finger's height.
const MIN_PX := 64.0
const COLUMNS := 2
## The most a slider's row is high, so that a tablet's sliders do not grow huge.
const ROW_MOST := 0.22

var sliders: Array[BigSlider] = []
var floating := Style.button("")
var reset := Style.button(RESET_WORD)
var back := Style.button(End.BACK_WORD)

var _paper := ColorRect.new()
var _title := Style.label(TITLE_WORD, Style.title_font(), 16)
var _knobs: Array[Knob] = Tuning.knobs()
var _values: Tuning


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.color = Style.PAPER
	add_child(_paper)
	_title.name = "TuningTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)
	back.name = "BackFromTuning"
	back.pressed.connect(back_pressed.emit)
	add_child(back)
	for i in _knobs.size():
		_add_slider(i)
	floating.name = "FloatingStick"
	floating.pressed.connect(_switch_floating)
	add_child(floating)
	reset.name = "ResetTuning"
	reset.pressed.connect(_reset)
	add_child(reset)
	_chain_focus()


## Left and right move a slider, so up and down walk through everything, in the page's reading order.
func _chain_focus() -> void:
	var order: Array[Control] = [back]
	order.append_array(sliders)
	order.append(floating)
	order.append(reset)
	for i in range(1, order.size()):
		order[i - 1].focus_neighbor_bottom = order[i - 1].get_path_to(order[i])
		order[i].focus_neighbor_top = order[i].get_path_to(order[i - 1])


## Shows these values, with the focus on the first slider.
func open(values: Tuning) -> void:
	_values = values
	_show_values()
	sliders[0].grab_focus()


func place(view: Vector2, safe: Rect2) -> void:
	_paper.size = view
	var edge := safe.size.y * MARGIN
	var header := maxf(MIN_PX, safe.size.y * HEADER)
	back.position = safe.position + Vector2.ONE * edge
	back.size = Vector2(maxf(MIN_PX, safe.size.x * BACK_WIDTH), header)
	back.add_theme_font_size_override("font_size", roundi(safe.size.y * BUTTON_FONT))
	_title.add_theme_font_size_override("font_size", roundi(safe.size.y * TITLE_FONT))
	_title.position = safe.position + Vector2(0, edge)
	_title.size = Vector2(safe.size.x, header)
	# The sliders, then the switch and Reset.
	var cells := _knobs.size() + 2
	var rows := ceili(cells / float(COLUMNS))
	var top := safe.position.y + header + 2.0 * edge
	var cell := Vector2((safe.size.x - (COLUMNS + 1) * 2.0 * edge) / COLUMNS, (safe.end.y - top) / rows)
	var high := clampf(cell.y - edge, MIN_PX, maxf(MIN_PX, safe.size.y * ROW_MOST))
	for i in cells:
		var column := i % COLUMNS
		var at := Vector2(safe.position.x + 2.0 * edge + column * (cell.x + 2.0 * edge),
			top + floori(i / float(COLUMNS)) * cell.y)
		if i < _knobs.size():
			sliders[i].position = at
			sliders[i].size = Vector2(cell.x, high)
		elif i == _knobs.size():
			floating.position = at
			floating.size = Vector2(cell.x, high)
		else:
			var width := maxf(MIN_PX, safe.size.x * RESET_WIDTH)
			reset.position = at + Vector2((cell.x - width) / 2.0, 0)
			reset.size = Vector2(width, high)
	for button: Button in [floating, reset]:
		button.add_theme_font_size_override("font_size", roundi(safe.size.y * BUTTON_FONT))


func _add_slider(index: int) -> void:
	var knob := _knobs[index]
	var slider := BigSlider.new()
	slider.name = "Slider_" + knob.key
	slider.min_value = knob.low
	slider.max_value = knob.high
	slider.step = knob.step
	slider.setup(knob.word, knob.suffix)
	slider.value_changed.connect(func(number: float) -> void: _took(knob, number))
	add_child(slider)
	sliders.append(slider)


func _took(knob: Knob, number: float) -> void:
	_values.put_shown(knob, number)
	changed.emit()


func _show_values() -> void:
	for i in _knobs.size():
		sliders[i].put(_values.shown(_knobs[i]))
	floating.text = FLOATING_WORD + (ON_WORD if _values.floating_stick else OFF_WORD)


func _switch_floating() -> void:
	_values.floating_stick = not _values.floating_stick
	_show_values()
	changed.emit()


func _reset() -> void:
	var fresh := Tuning.new()
	for knob in _knobs:
		_values.put_shown(knob, fresh.shown(knob))
	_values.floating_stick = fresh.floating_stick
	_show_values()
	changed.emit()
