## The track and knob drawn on a button, which make it a switch: the knob stands left when off and right, on a dark
## track, when on. An on switch is also marked as a chosen choice is. It holds no setting; the page says which way it is.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

## The track's height as a share of the button's, its width in track heights, its room to the button's right edge as a
## share of the button's height, and the knob's radius as a share of the track's height.
const TRACK_HIGH := 0.5
const TRACK_WIDE := 1.8
const TRACK_EDGE := 0.25
const KNOB := 0.3

var on := false
## The safe height it was laid out for; 0 before that.
var _high := 0.0


## A button with these words on its left and the switch on its right, off.
static func button(node_name: String, words: String) -> Button:
	var b := Parts.button(node_name, words)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var track: Control = (load("res://scripts/party/screens/more_switch.gd") as GDScript).new()
	track.name = "Track"
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(track)
	return b


## Turns it on or off. True when something on screen changed.
func put(value: bool) -> bool:
	if value == on:
		return false
	on = value
	_show()
	return true


func lay_out(rect: Rect2, area: Rect2) -> void:
	Parts.place(get_parent() as Button, rect, Parts.CORNER_TEXT, area)
	_high = area.size.y
	_show()


func track_rect() -> Rect2:
	var high := size.y * TRACK_HIGH
	var wide := high * TRACK_WIDE
	return Rect2(size.x - size.y * TRACK_EDGE - wide, (size.y - high) / 2.0, wide, high)


func knob_center() -> Vector2:
	var track := track_rect()
	var from_end := track.size.y / 2.0
	return Vector2(track.end.x - from_end if on else track.position.x + from_end, track.get_center().y)


func _draw() -> void:
	var track := track_rect()
	var shape := StyleBoxFlat.new()
	shape.bg_color = Style.INK if on else Style.CARD
	shape.border_color = Style.INK
	shape.set_border_width_all(Parts.edge_px(_high))
	shape.set_corner_radius_all(ceili(track.size.y / 2.0))
	draw_style_box(shape, track)
	draw_circle(knob_center(), track.size.y * KNOB, Style.CARD if on else Style.INK)


func _show() -> void:
	queue_redraw()
	if _high <= 0.0:
		return
	var b := get_parent() as Button
	Parts.mark(b, on, _high)
	# The words stay clear of the round corner.
	for state: String in ["normal", "hover", "pressed"]:
		(b.get_theme_stylebox(state) as StyleBoxFlat).content_margin_left = Parts.radius_px(_high)
