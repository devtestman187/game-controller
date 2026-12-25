## "Your name": the names to pick from with one already chosen, "Type it" for another, and "Done". It keeps nothing
## itself: who opened it hears `done` with a name the rules allow, or `back_chosen`. A refused name leaves the field open.
extends Control

signal done(name: String)
signal back_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Names := preload("res://scripts/party/party_names.gd")
const JoinForm := preload("res://scripts/join/join_form.gd")

const COLUMNS := 4
## Shares of the safe area: the title's text, the grid's margins and gaps, and a name's text.
const TITLE_TEXT := 0.075
const GRID_SIDE := 0.02
const GRID_UNDER_CORNER := 0.025
const GRID_ABOVE_MAIN := 0.025
const CELL_GAP := 0.015
const CELL_TEXT := 0.065
## The field stands in the upper half, clear of a phone's keyboard.
const FIELD_TOP := 0.22
const FIELD_HIGH := 0.18
const FIELD_WIDE := 0.66
const FIELD_TEXT := 0.1
## The widest name there can be, which the field's text must still fit.
const WIDEST_LETTER := "W"

var _chosen := ""
var _typing := false
## The field was opened for typing: Done stands above the keyboard until the field is left for the names. It stays up
## when the keyboard closes, so that it never moves under a finger on its way to it.
var _keys := false
var _area := Rect2()
var _title := Style.label("Your name", Style.title_font(), 16)
var _cells: Array[Button] = []
var _type := Parts.button("TypeIt", "Type it")
var _done := Parts.main_button("Done", "Done")
var _back := Parts.button("Back", "Back")
## Behind the rest while typing: a tap there closes the keyboard.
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
	_type.pressed.connect(_type_it)
	add_child(_type)
	for word in Names.PICKS:
		var cell := Parts.button(word, word)
		cell.pressed.connect(_choose.bind(word))
		add_child(cell)
		_cells.append(cell)
	_set_up_field()
	_done.pressed.connect(_finish)
	add_child(_done)


## Once, in the tree, with the name this player has now. A name from the list opens the grid with it chosen and
## focused; a typed one opens in the field, where it can be read, with no keyboard until the field is picked.
func open(current: String) -> void:
	var name := Names.clean(current)
	_chosen = name if name != "" else Names.PICKS[0]
	_show_state(not Names.PICKS.has(_chosen))
	if _typing:
		_done.grab_focus()
	else:
		_cells[Names.PICKS.find(_chosen)].grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	Parts.place(_back, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)
	Parts.place(_type, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	_place_done()
	_beside.position = area.position
	_beside.size = area.size
	_lay_out_title()
	_lay_out_cells()
	_lay_out_field()
	_mark()


## The Back button, and what the system's Back should do: from the field to the grid, from the grid away.
func go_back() -> void:
	if _typing:
		_show_state(false)
	else:
		back_chosen.emit()


func _set_up_field() -> void:
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.add_theme_font_override("font", Style.title_font())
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


func _choose(word: String) -> void:
	_chosen = word
	_mark()


func _type_it() -> void:
	_show_state(true)
	_field.grab_focus()
	_field.edit()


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
	var name := Names.clean(_field.text) if _typing else _chosen
	if name != "":
		done.emit(name)


func _on_beside(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap != null and tap.pressed:
		_done.grab_focus()


func _show_state(typing: bool) -> void:
	_typing = typing
	_keys = false
	_place_done()
	# A typed name is shown again; a name from the list leaves the field empty, with nothing to delete first.
	if typing:
		_field.text = "" if Names.PICKS.has(_chosen) else _chosen
		_field.caret_column = _field.text.length()
	for cell in _cells:
		cell.visible = not typing
	_type.visible = not typing
	_field.visible = typing
	_beside.visible = typing
	_mark()
	_link_focus()


## The chosen name has the thick frame; a typed one is marked on "Type it".
func _mark() -> void:
	var high := _area.size.y
	if high <= 0.0:
		return
	for cell in _cells:
		Parts.mark(cell, cell.text == _chosen, high)
	Parts.mark(_type, not Names.PICKS.has(_chosen), high)
	_link_done()


func _lay_out_title() -> void:
	_title.add_theme_font_size_override("font_size", int(_area.size.y * TITLE_TEXT))
	Style.fit(_title)
	var corner := Parts.corner_rect(_area)
	_title.position = Vector2(_area.get_center().x - _title.size.x / 2.0, corner.get_center().y - _title.size.y / 2.0)


func _lay_out_cells() -> void:
	var rows := ceili(float(_cells.size()) / COLUMNS)
	var gap := _area.size.y * CELL_GAP
	var side := _area.size.x * GRID_SIDE
	var top := Parts.corner_rect(_area).end.y + _area.size.y * GRID_UNDER_CORNER
	var bottom := Parts.main_rect(_area).position.y - _area.size.y * GRID_ABOVE_MAIN
	var size := Vector2((_area.size.x - side * 2.0 - gap * (COLUMNS - 1)) / COLUMNS,
		(bottom - top - gap * (rows - 1)) / rows).floor()
	var left := _area.position.x + side
	for i in _cells.size():
		var at := Vector2(left + (size.x + gap) * (i % COLUMNS), top + (size.y + gap) * floorf(float(i) / COLUMNS))
		Parts.place(_cells[i], Rect2(at, size), CELL_TEXT, _area)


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


## The grid's ends stop; above it are the two corner buttons and under it Done. In the field's state the three stand
## in one column.
func _link_focus() -> void:
	var all := _column_order() if _typing else _grid_order()
	for c in all:
		var own := c.get_path_to(c)
		c.focus_neighbor_left = own
		c.focus_neighbor_right = own
		c.focus_neighbor_top = own
		c.focus_neighbor_bottom = own
	for i in all.size():
		all[i].focus_next = all[i].get_path_to(all[(i + 1) % all.size()])
		all[i].focus_previous = all[i].get_path_to(all[i - 1])
	if _typing:
		_link_column()
	else:
		_link_grid()
	_link_done()


func _column_order() -> Array[Control]:
	return [_back, _field, _done]


func _grid_order() -> Array[Control]:
	var out: Array[Control] = [_back, _type]
	out.append_array(_cells)
	out.append(_done)
	return out


func _link_column() -> void:
	_back.focus_neighbor_bottom = _back.get_path_to(_field)
	_field.focus_neighbor_top = _field.get_path_to(_back)
	_field.focus_neighbor_bottom = _field.get_path_to(_done)
	_done.focus_neighbor_top = _done.get_path_to(_field)


func _link_grid() -> void:
	_back.focus_neighbor_right = _back.get_path_to(_type)
	_back.focus_neighbor_bottom = _back.get_path_to(_cells[0])
	_type.focus_neighbor_left = _type.get_path_to(_back)
	_type.focus_neighbor_bottom = _type.get_path_to(_cells[COLUMNS - 1])
	var count := _cells.size()
	for i in count:
		var cell := _cells[i]
		var column := i % COLUMNS
		cell.focus_neighbor_left = cell.get_path_to(_cells[i - 1] if column > 0 else cell)
		cell.focus_neighbor_right = cell.get_path_to(_cells[i + 1] if column < COLUMNS - 1 else cell)
		var above: Control = _back if column < floori(COLUMNS / 2.0) else _type
		cell.focus_neighbor_top = cell.get_path_to(_cells[i - COLUMNS] if i >= COLUMNS else above)
		cell.focus_neighbor_bottom = cell.get_path_to(_cells[i + COLUMNS] if i + COLUMNS < count else _done)


## Up from Done goes to the chosen name, or to a name of the last row when the chosen one is typed.
func _link_done() -> void:
	if _typing or not _done.is_inside_tree():
		return
	var at := Names.PICKS.find(_chosen)
	var up := _cells[at] if at >= 0 else _cells[_cells.size() - COLUMNS]
	_done.focus_neighbor_top = _done.get_path_to(up)
