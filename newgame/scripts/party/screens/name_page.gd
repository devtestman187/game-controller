## "Your name": the field to type it in, and "Done". No name is ready-made: an empty field means none, and shows pale
## what the player is called without one. It keeps nothing itself: who opened it hears `done` with a name the rules
## allow or "" for none, or `back_chosen`. A refused name leaves the field open.
extends Control

signal done(name: String)
signal back_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Names := preload("res://scripts/party/party_names.gd")
const JoinForm := preload("res://scripts/join/join_form.gd")

## Share of the safe height: the title's text.
const TITLE_TEXT := 0.075
## The field stands in the upper half, clear of a phone's keyboard.
const FIELD_TOP := 0.22
const FIELD_HIGH := 0.18
const FIELD_WIDE := 0.66
const FIELD_TEXT := 0.1
## The widest name there can be, which the field's text must still fit.
const WIDEST_LETTER := "W"

## The field was opened for typing: Done stands above the keyboard from then on. It stays up when the keyboard closes,
## so that it never moves under a finger on its way to it.
var _keys := false
var _area := Rect2()
var _title := Style.label("Your name", Style.title_font(), 16)
var _done := Parts.main_button("Done", "Done")
var _back := Parts.button("Back", "Back")
## Behind the rest: a tap there closes the keyboard.
var _beside := Control.new()
var _field := JoinForm.new_field("NameField", LineEdit.KEYBOARD_TYPE_DEFAULT)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beside.name = "Beside"
	_beside.gui_input.connect(_on_beside)
	add_child(_beside)
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_back.pressed.connect(go_back)
	add_child(_back)
	_set_up_field()
	_done.pressed.connect(_finish)
	add_child(_done)


## Once, in the tree, with the name kept now ("" for none) and the player's number in the party (0 while none is
## known). The field has no keyboard until it is picked.
func open(current: String, number := 0) -> void:
	_field.text = Names.clean(current)
	_field.placeholder_text = Names.nameless(number)
	_field.caret_column = _field.text.length()
	_keys = false
	_place_done()
	_link_focus()
	_done.grab_focus()


## What stands in the field, without the spaces around it.
func typed() -> String:
	return _field.text.lstrip(" ").rstrip(" ")


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	Parts.place(_back, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)
	_place_done()
	_beside.position = area.position
	_beside.size = area.size
	_lay_out_title()
	_lay_out_field()


## The Back button, and what the system's Back should do.
func go_back() -> void:
	back_chosen.emit()


func _set_up_field() -> void:
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.add_theme_font_override("font", Style.title_font())
	_field.add_theme_color_override("font_placeholder_color", Style.DISABLED_INK)
	_field.max_length = Names.MAX_CHARS
	# A refused name must leave the keyboard up.
	_field.keep_editing_on_text_submit = true
	# Whoever picks the field types over the old name; a second tap places the cursor.
	_field.select_all_on_focus = true
	_field.text_submitted.connect(func(_text: String) -> void: _finish())
	_field.editing_toggled.connect(func(on: bool) -> void:
		if on:
			_raise_done())
	_field.gui_input.connect(JoinForm.leave_on_up_or_down.bind(_field))
	add_child(_field)


func _raise_done() -> void:
	_keys = true
	_place_done()


## Bottom center as on every page; with a keyboard up, which covers that, in the top right corner.
func _place_done() -> void:
	if not _area.has_area():
		return
	var rect := Parts.corner_rect(_area) if _keys else Parts.main_rect(_area)
	Parts.place(_done, rect, Parts.CORNER_TEXT if _keys else Parts.MAIN_TEXT, _area)


func _finish() -> void:
	var name := Names.clean(_field.text)
	if name != "" or typed() == "":
		done.emit(name)


func _on_beside(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap != null and tap.pressed:
		_done.grab_focus()


func _lay_out_title() -> void:
	_title.add_theme_font_size_override("font_size", int(_area.size.y * TITLE_TEXT))
	Style.fit(_title)
	var corner := Parts.corner_rect(_area)
	_title.position = Vector2(_area.get_center().x - _title.size.x / 2.0, corner.get_center().y - _title.size.y / 2.0)


func _lay_out_field() -> void:
	var high := _area.size.y
	var size := Vector2(_area.size.x * FIELD_WIDE, maxf(high * FIELD_HIGH, JoinForm.MIN_TOUCH_PX))
	var widest := Parts.name_px(WIDEST_LETTER.repeat(Names.MAX_CHARS), size.x)
	_field.add_theme_font_size_override("font_size", mini(int(high * FIELD_TEXT), widest))
	_field.add_theme_stylebox_override("normal", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	var focus := Parts.box(Style.CARD, Style.ACCENT, roundi(high * Parts.FOCUS_SHARE), high)
	focus.draw_center = false
	_field.add_theme_stylebox_override("focus", focus)
	_field.position = Vector2(_area.get_center().x - size.x / 2.0, _area.position.y + high * FIELD_TOP)
	_field.size = size


## Back, the field and Done stand in one column, and its ends stop.
func _link_focus() -> void:
	var all: Array[Control] = [_back, _field, _done]
	for i in all.size():
		var c := all[i]
		c.focus_neighbor_left = c.get_path_to(c)
		c.focus_neighbor_right = c.get_path_to(c)
		c.focus_neighbor_top = c.get_path_to(all[maxi(i - 1, 0)])
		c.focus_neighbor_bottom = c.get_path_to(all[mini(i + 1, all.size() - 1)])
		c.focus_next = c.get_path_to(all[(i + 1) % all.size()])
		c.focus_previous = c.get_path_to(all[i - 1])
