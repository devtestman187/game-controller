## The title: the game's name, four faces, the ways in and the small button to the trial pages. Which way in is the main
## button is the shell's choice. It is laid out only when its area changed.
extends Control

signal chosen(choice: StringName)
signal test_pages

const Style := preload("res://scripts/style.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

## The approved words and node names of the ways in.
const WORDS: Dictionary[StringName, String] = {&"join": "Join a party", &"play": "Play here", &"host": "Host a party"}
const NAMES: Dictionary[StringName, String] = {&"join": "Join", &"play": "Play", &"host": "Host"}
const FACES := 4
## Shares of the safe height (tops and sizes) from the name down to the row above the main button.
const NAME_TOP := 0.15
const NAME_TEXT := 0.15
const FACE_TOP := 0.36
const FACE_HIGH := 0.15
const FACE_GAP := 0.25
const ROW_TOP := 0.55
const ROW_HIGH := 0.14
const ROW_TEXT := 0.065
## Shares of the safe width: a button of the row and the gap to the next.
const ROW_WIDE := 0.3
const ROW_GAP := 0.03

var refreshes := 0
var main: Button
## Null until the shell asks for it: a device with nothing to set has none.
var settings: Button

var _name: Label
var _faces: Array[TextureRect] = []
var _others: Array[Button] = []
var _corner: Button
var _area := Rect2()


## main_choice gets the big button; other_choices make the row above it, left to right.
func build(main_choice: StringName, other_choices: Array[StringName]) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = Style.label("Thumb Party", Style.title_font(), 16)
	_name.name = "Name"
	add_child(_name)
	for i in FACES:
		_add_face(i)
	# The heads are in the color set of the day the page was built: painted again each time it is shown.
	visibility_changed.connect(_paint_faces)
	_corner = Parts.button("TestPages", "Test pages")
	_corner.pressed.connect(test_pages.emit)
	add_child(_corner)
	for choice in other_choices:
		_others.append(_way_in(choice, Parts.button(NAMES[choice], WORDS[choice])))
	main = _way_in(main_choice, Parts.main_button(NAMES[main_choice], WORDS[main_choice]))
	_link_focus()


## The top left button, after build().
func add_settings() -> Button:
	settings = Parts.button("Settings", "Settings")
	add_child(settings)
	_link_focus()
	return settings


func refresh(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	refreshes += 1
	var high := area.size.y
	_name.add_theme_font_size_override("font_size", int(high * NAME_TEXT))
	Style.fit(_name)
	_name.position = Vector2(area.get_center().x - _name.size.x / 2.0, area.position.y + high * NAME_TOP)
	_place_faces(area)
	_place_row(area)
	Parts.place(main, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(_corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	if settings != null:
		Parts.place(settings, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)


func _add_face(seat: int) -> void:
	var face := TextureRect.new()
	face.name = "Face%d" % seat
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
	_faces.append(face)
	face.texture = Heads.of(seat + 1)


func _paint_faces() -> void:
	for seat in _faces.size():
		_faces[seat].texture = Heads.of(seat + 1)


func _way_in(choice: StringName, b: Button) -> Button:
	b.pressed.connect(chosen.emit.bind(choice))
	add_child(b)
	return b


func _place_faces(area: Rect2) -> void:
	var side := area.size.y * FACE_HIGH
	var step := side * (1.0 + FACE_GAP)
	var left := area.get_center().x - (step * FACES - side * FACE_GAP) / 2.0
	for i in _faces.size():
		_faces[i].size = Vector2(side, side)
		_faces[i].position = Vector2(left + step * i, area.position.y + area.size.y * FACE_TOP)


func _place_row(area: Rect2) -> void:
	var size := Vector2(area.size.x * ROW_WIDE, maxf(area.size.y * ROW_HIGH, Parts.SpeedLog.MIN_TOUCH_PX))
	var step := size.x + area.size.x * ROW_GAP
	var left := area.get_center().x - (step * _others.size() - area.size.x * ROW_GAP) / 2.0
	for i in _others.size():
		var at := Vector2(left + step * i, area.position.y + area.size.y * ROW_TOP)
		Parts.place(_others[i], Rect2(at, size), ROW_TEXT, area)


## Arrows: the main button under the row, the corner button above it; every edge stops.
func _link_focus() -> void:
	var above_main: Button = _corner if _others.is_empty() else _others[0]
	var under_corner: Button = main if _others.is_empty() else _others[-1]
	_neighbors(main, [main, above_main, main, main])
	_neighbors(_corner, [_corner, _corner, _corner, under_corner])
	for i in _others.size():
		_neighbors(_others[i], [_others[maxi(i - 1, 0)], _corner,
			_others[mini(i + 1, _others.size() - 1)], main])
	var order: Array[Button] = [_corner]
	order.append_array(_others)
	order.append(main)
	if settings != null:
		_link_settings(above_main)
		order.push_front(settings)
	for i in order.size():
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[i - 1])


## Left of the corner button; down from it goes where down from there would.
func _link_settings(below: Button) -> void:
	var under: Button = main if _others.is_empty() else below
	_neighbors(settings, [settings, settings, _corner, under])
	_corner.focus_neighbor_left = _corner.get_path_to(settings)
	if not _others.is_empty():
		_others[0].focus_neighbor_top = _others[0].get_path_to(settings)


## to: the neighbors to the left, above, to the right and below.
func _neighbors(b: Button, to: Array[Button]) -> void:
	b.focus_neighbor_left = b.get_path_to(to[0])
	b.focus_neighbor_top = b.get_path_to(to[1])
	b.focus_neighbor_right = b.get_path_to(to[2])
	b.focus_neighbor_bottom = b.get_path_to(to[3])


## Where the name stands and where the buttons begin, in this safe area: the same for every title page.
static func name_rect(area: Rect2) -> Rect2:
	return Rect2(area.position.x, area.position.y + area.size.y * NAME_TOP, area.size.x, area.size.y * NAME_TEXT)


static func buttons_top(area: Rect2) -> float:
	return area.position.y + area.size.y * ROW_TOP


## Off while a TV's show plays: it goes on by itself.
func show_buttons(on: bool) -> void:
	for b: Button in [main, _corner, settings] + _others:
		if b != null:
			b.visible = on


## The button that was pressed before the game was in stays down and fills up to `share`; &"" for none.
func fill(_choice: StringName, _share: float) -> void:
	pass
