## The phone's page during a party race: two halves to steer, place, lap and bolts along the top, the seat's color all
## over, so a child knows which car is theirs. It shows what the host says and tells which way the fingers hold; it
## decides nothing.
extends Control

const Message := preload("res://scripts/join/message.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Chip := preload("res://scripts/race/race_chip.gd")
const Words := preload("res://scripts/race/race_words.gd")
const Half := preload("res://scripts/join/phone_race_half.gd")

## The chips' text and places, as shares of the area's height. A child must read them: at least 5%.
const CHIP_FONT_SHARE := 0.07
const CHIP_TOP_SHARE := 0.03
const CHIP_GAP_SHARE := 0.03

## The page's own Back, which stays pressable: a finger on it does not steer.
var below: Control
## What this page covers, hidden while it shows so that nothing is read through or twice.
var covers: Control

var _paper := ColorRect.new()
var _left := Half.new(-1)
var _right := Half.new(1)
var _place := Chip.new()
var _lap := Chip.new()
var _bolts := Chip.new()
var _row: Array[Chip] = [_place, _lap, _bolts]
var _area := Rect2()
## Which half each finger came down on, by the finger's number.
var _fingers: Dictionary[int, int] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for part: Control in [_paper, _left, _right, _place, _lap, _bolts]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)


## A race message from the host: the page shows during the count and the race, and leaves for any other phase.
func take(message: Message) -> void:
	if message.phase != Message.PHASE_COUNT and message.phase != Message.PHASE_RACE:
		forget()
		return
	_paper.color = Kit.COLORS[message.color]
	_place.show_text("%s of %d" % [Words.ordinal(message.place), message.of])
	_lap.show_text("Lap %d of %d" % [message.lap, message.laps])
	_bolts.show_text("Bolts: %d" % message.bolts)
	_place_chips()
	if not visible:
		visible = true
		covers.visible = false


## The page leaves, and no finger stays held.
func forget() -> void:
	if not visible:
		return
	visible = false
	covers.visible = true
	_fingers.clear()
	_show_held()


## -1 left, 1 right, 0 for neither or both.
func x() -> float:
	var sides := _fingers.values()
	return float(int(sides.has(1)) - int(sides.has(-1)))


func lay_out(area: Rect2) -> void:
	_area = area
	var screen := get_viewport_rect().size
	_paper.size = screen
	var half := Vector2(screen.x / 2.0, screen.y)
	_left.lay_out(Rect2(Vector2.ZERO, half), area)
	_right.lay_out(Rect2(Vector2(half.x, 0), half), area)
	for chip in _row:
		chip.set_font_px(int(area.size.y * CHIP_FONT_SHARE))
	_place_chips()


func color_shown() -> Color:
	return _paper.color


func chip_texts() -> Array[String]:
	var out: Array[String] = []
	for chip in _row:
		out.append(chip.label.text)
	return out


func chip_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for chip in _row:
		out.append(chip.get_global_rect())
	return out


func arrow_rects() -> Array[Rect2]:
	return [_left.arrow_rect(), _right.arrow_rect()]


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null or not visible:
		return
	if not touch.pressed:
		_fingers.erase(touch.index)
	elif below == null or not below.get_global_rect().has_point(touch.position):
		_fingers[touch.index] = -1 if touch.position.x < get_viewport_rect().size.x / 2.0 else 1
	_show_held()


func _show_held() -> void:
	_left.show_held(_fingers.values().has(-1))
	_right.show_held(_fingers.values().has(1))


# In one row, in the middle of the area's top.
func _place_chips() -> void:
	var gap := _area.size.y * CHIP_GAP_SHARE
	var wide := gap * (_row.size() - 1)
	for chip in _row:
		wide += chip.size.x
	var left := _area.position.x + (_area.size.x - wide) / 2.0
	for chip in _row:
		chip.position = Vector2(left, _area.position.y + _area.size.y * CHIP_TOP_SHARE)
		left += chip.size.x + gap
