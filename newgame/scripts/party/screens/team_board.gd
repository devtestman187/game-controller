## One side of the teams page, drawn as the Shape Race shows it: its word on a card, the empty board in its wooden
## frame and the tray below with room for the pieces. The heads stand on surface().
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## Shares of the safe height: the word's card and its text, the room between it and the board, the frame's width, the
## tray's height, the corners' radius and how far the shadow falls.
const WORD_HIGH := 0.08
const WORD_TEXT := 0.055
const WORD_GAP := 0.01
const FRAME := 0.018
const TRAY_HIGH := 0.085
const RADIUS := 0.028
const SHADOW := 0.01
## The word's card, as a share of the board's width.
const WORD_WIDE := 0.36
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.18)

var _card := Panel.new()
var _word: Label
var _high := 0.0


func _init(called: String, words: String) -> void:
	name = "Board" + called
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_word = Parts.line(called + "Word", words)
	_card.add_child(_word)


## `rect` in the page, `high` the safe height.
func lay_out(rect: Rect2, high: float) -> void:
	position = rect.position
	size = rect.size
	_high = high
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	_card.size = Vector2(rect.size.x * WORD_WIDE, high * WORD_HIGH)
	_card.position = Vector2((rect.size.x - _card.size.x) / 2.0, 0.0)
	_word.add_theme_font_size_override("font_size", int(high * WORD_TEXT))
	Style.fit(_word)
	_word.position = (_card.size - _word.size) / 2.0
	queue_redraw()


## The playing surface, in this control's own coordinates.
func surface() -> Rect2:
	var wood := _wood()
	return Rect2(wood.position, Vector2(wood.size.x, wood.size.y - _high * TRAY_HIGH)).grow(-_high * FRAME)


func _wood() -> Rect2:
	var top := _high * (WORD_HIGH + WORD_GAP)
	return Rect2(0.0, top, size.x, size.y - top)


func _draw() -> void:
	if _high <= 0.0:
		return
	var wood := _wood()
	_box(Rect2(wood.position + Vector2(0.0, _high * SHADOW), wood.size), SHADOW_COLOR)
	_box(wood, Kit.WOOD)
	_box(surface(), Kit.CREAM)
	var tray := Rect2(wood.position.x, wood.end.y - _high * TRAY_HIGH, wood.size.x, _high * TRAY_HIGH)
	_box(tray.grow(-_high * FRAME), Kit.WOOD.darkened(0.3))


func _box(rect: Rect2, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(roundi(_high * RADIUS))
	draw_style_box(box, rect)
