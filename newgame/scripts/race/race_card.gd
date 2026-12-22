## A card in the middle of the safe area: a title, some lines, and a row of buttons for touch, mouse, keys, remote
## and pad. A card that extends it names its title and buttons and says what lines it has.
extends Control

const Style := preload("res://scripts/style.gd")

## Sizes as shares of the safe height.
const TITLE_HIGH := 0.1
const TEXT_HIGH := 0.06
const PAD := 0.04
const BUTTON_TALL := 0.14
## Also the gap between buttons, so that a small finger does not hit two.
const BUTTON_WIDE := 0.28

var buttons: Array[Button] = []
var title: Label

var _panel: Panel
var _safe := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = Panel.new()
	_panel.name = "Card"
	var box := StyleBoxFlat.new()
	box.bg_color = Style.CARD
	box.border_color = Style.INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(20)
	_panel.add_theme_stylebox_override("panel", box)
	add_child(_panel)
	title = Style.label("", Style.title_font(), 16)
	title.name = "Title"
	_panel.add_child(title)


func lay_out(safe: Rect2) -> void:
	_safe = safe
	var high := safe.size.y
	var pad := high * PAD
	title.add_theme_font_size_override("font_size", roundi(high * TITLE_HIGH))
	Style.fit(title)
	var lines: Array[Control] = [title]
	lines.append_array(_fit_lines(roundi(high * TEXT_HIGH)))
	var row := _fit_buttons(high)
	var wide := row.x
	var tall := row.y + pad * 2.0
	for line in lines:
		wide = maxf(wide, line.size.x)
		tall += line.size.y + pad * 0.5
	_panel.size = Vector2(wide + pad * 2.0, tall)
	_panel.position = safe.get_center() - _panel.size / 2.0
	var y := pad
	for line in lines:
		line.position = Vector2((_panel.size.x - line.size.x) / 2.0, y)
		y += line.size.y + pad * 0.5
	var x := (_panel.size.x - row.x) / 2.0
	for b in _offered():
		b.position = Vector2(x, y)
		x += b.size.x + pad


## Shows the card with the first button chosen, for a remote or pad.
func open() -> void:
	show()
	buttons[0].grab_focus()


## The lines under the title, each sized for this text size.
func _fit_lines(_text_px: int) -> Array[Control]:
	return []


func _add_button(text: String, sends: Signal) -> void:
	var b := Style.button(text)
	b.name = text
	b.pressed.connect(sends.emit)
	_panel.add_child(b)
	buttons.append(b)
	_link_focus()


## Sizes the buttons and returns the room their row takes.
func _fit_buttons(high: float) -> Vector2:
	var room := Vector2.ZERO
	var offered := _offered()
	for b in offered:
		b.add_theme_font_size_override("font_size", roundi(high * TEXT_HIGH))
		b.size = Vector2(maxf(high * BUTTON_WIDE, b.get_minimum_size().x), high * BUTTON_TALL)
		room = Vector2(room.x + b.size.x, b.size.y)
	room.x += high * PAD * (offered.size() - 1)
	return room


## Hides or brings back a button; the row closes up round a hidden one.
func _offer(button: Button, on: bool) -> void:
	button.visible = on
	_link_focus()
	if _safe.has_area():
		lay_out(_safe)


func _offered() -> Array[Button]:
	return buttons.filter(func(b: Button) -> bool: return b.visible)


## Left and right walk the row and stop at its ends; up and down stay.
func _link_focus() -> void:
	var offered := _offered()
	for i in offered.size():
		var b := offered[i]
		b.focus_neighbor_left = b.get_path_to(offered[maxi(i - 1, 0)])
		b.focus_neighbor_right = b.get_path_to(offered[mini(i + 1, offered.size() - 1)])
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)
		b.focus_next = b.get_path_to(offered[(i + 1) % offered.size()])
		b.focus_previous = b.get_path_to(offered[i - 1])
