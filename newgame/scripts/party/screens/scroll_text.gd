## A long text, in blocks: only the blocks in view are labels, so no picture builds much. The place is a block and how
## far into it the view starts, so blocks not built need no height. A finger drags it; the page moves it for keys.
extends Control

const Style := preload("res://scripts/style.gd")

## A wheel's notch moves this many lines.
const WHEEL_LINES := 3.0

var _blocks := PackedStringArray()
## The labels of the blocks in view, by block.
var _labels: Dictionary[int, Label] = {}
var _px := 16
var _first := 0
var _into_px := 0.0


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func put(blocks: PackedStringArray) -> void:
	_blocks = blocks


## Places the view and sets its text's size; back to the start.
func lay_out(rect: Rect2, px: int) -> void:
	position = rect.position
	size = rect.size
	_px = px
	for label: Label in _labels.values():
		remove_child(label)
		label.queue_free()
	_labels.clear()
	_first = 0
	_into_px = 0.0
	_fill()


func built() -> int:
	return _labels.size()


func line_px() -> float:
	return Style.number_font().get_height(_px)


## Down for more than 0, up for less; stops at both ends.
func scroll_by(by_px: float) -> void:
	if _blocks.is_empty() or by_px == 0.0:
		return
	_into_px += by_px
	while _into_px < 0.0 and _first > 0:
		_first -= 1
		_into_px += _label(_first).size.y
	# Still under 0 only at the first block: the start.
	_into_px = maxf(_into_px, 0.0)
	while _first < _blocks.size() - 1 and _into_px >= _label(_first).size.y:
		_into_px -= _label(_first).size.y
		_first += 1
	_fill()


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	var click := event as InputEventMouseButton
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
		scroll_by(-motion.relative.y)
	elif click != null and click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		scroll_by(line_px() * WHEEL_LINES)
	elif click != null and click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_UP:
		scroll_by(-line_px() * WHEEL_LINES)


# Shows the blocks from the first in view to the last, and lets the others go.
func _fill() -> void:
	var top := -_into_px
	var at := _first
	while at < _blocks.size() and top < size.y:
		top += _label(at).size.y
		at += 1
	# The text ends above the view's foot: back by the gap.
	var gap := size.y - top
	if gap > 0.0 and (_first > 0 or _into_px > 0.0):
		scroll_by(-gap)
		return
	var y := -_into_px
	for i in range(_first, at):
		_labels[i].position = Vector2(0.0, y)
		y += _labels[i].size.y
	for i: int in _labels.keys():
		if i < _first or i >= at:
			remove_child(_labels[i])
			_labels[i].queue_free()
			_labels.erase(i)


func _label(index: int) -> Label:
	if _labels.has(index):
		return _labels[index]
	var label := Style.label(_blocks[index], Style.number_font(), _px)
	label.name = "LicenseText%d" % index
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 0)
	label.size = Vector2(size.x, 0.0)
	add_child(label)
	label.size = Vector2(size.x, label.get_line_count() * label.get_line_height())
	_labels[index] = label
	return label
