## "Continue your party?" on the big screen, asked when it opens with a saved party: Continue, the main button, New
## party above it and Back in the corner. It only says what was pressed; the gate acts.
extends Control

signal go_on_chosen
signal new_chosen
signal back_chosen

const Parts := preload("res://scripts/party/screens/party_parts.gd")

## Shares of the safe area: the question's top, height and text size, and the gap between the two buttons.
const TITLE_TOP := 0.3
const TITLE_TEXT := 0.09
const TITLE_WIDE := 0.9
const GAP := 0.06

var _area := Rect2()
var _title := Parts.line("GoOnTitle", "Continue your party?")
var _go_on := Parts.main_button("GoOn", Parts.GO_ON)
var _new := Parts.button("NewParty", "New party")
var _back := Parts.button("Back", "Back")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_go_on.pressed.connect(go_on_chosen.emit)
	add_child(_go_on)
	_new.pressed.connect(new_chosen.emit)
	add_child(_new)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)


## Once, in the tree. Continue has the focus.
func focus_start() -> void:
	_link_focus()
	_go_on.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	var wide := area.size.x * TITLE_WIDE
	var px := mini(int(area.size.y * TITLE_TEXT), Parts.name_px(_title.text, wide))
	Parts.place_line(_title, area, TITLE_TOP, px, TITLE_WIDE)
	var main := Parts.main_rect(area)
	Parts.place(_go_on, main, Parts.MAIN_TEXT, area)
	var above := Rect2(main.position - Vector2(0, main.size.y + area.size.y * GAP), main.size)
	Parts.place(_new, above, Parts.MAIN_TEXT, area)
	Parts.place(_back, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)


## Up goes from Continue to New party to Back and down the same way back; every other edge stops.
func _link_focus() -> void:
	var order: Array[Button] = [_back, _new, _go_on]
	for i in order.size():
		var b := order[i]
		var own := b.get_path_to(b)
		b.focus_neighbor_left = own
		b.focus_neighbor_right = own
		b.focus_neighbor_top = b.get_path_to(order[maxi(i - 1, 0)])
		b.focus_neighbor_bottom = b.get_path_to(order[mini(i + 1, order.size() - 1)])
		b.focus_next = b.get_path_to(order[(i + 1) % order.size()])
		b.focus_previous = b.get_path_to(order[(i + order.size() - 1) % order.size()])
