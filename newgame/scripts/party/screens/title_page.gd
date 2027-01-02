## The title: the game's name at the top, every way in in one row at the bottom, and Settings and the trial pages in the
## top corners; between them the street shows (title_gate.gd). Which way in is the main button is the shell's choice.
## It is laid out only when its area changed. name_rect and buttons_top say where the street has room.
extends Control

signal chosen(choice: StringName)
## Asked for here, or in the Settings over this page.
signal test_pages

const Device := preload("res://scripts/device.gd")
const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Focus := preload("res://scripts/party/screens/party_focus.gd")
const StickLatch := preload("res://scripts/stick_latch.gd")
const TitleName := preload("res://scripts/title/title_name.gd")
const TitleSeen := preload("res://scripts/stats/title_seen.gd")

## The approved words and node names of the ways in.
const WORDS: Dictionary[StringName, String] = {&"join": "Join a party", &"play": "Play here", &"host": "Host a party"}
const NAMES: Dictionary[StringName, String] = {&"join": "Join", &"play": "Play", &"host": "Host"}
## The name's room, as shares of the safe height, and its gap to the corner buttons as a share of the safe width: it
## takes all the width the two corners leave.
const NAME_TOP := 0.02
const NAME_HIGH := 0.2
const NAME_GAP := 0.01
## The crown hangs right after the name (title_world.gd), so the name leaves it this share of the safe height.
const CROWN_ROOM := 0.22
## A way in beside the main one: shares of the safe width and height, the gap to the next, and its text. It is at
## least as large to touch as the small button of the old title (0.3 by 0.14).
const SIDE_WIDE := 0.26
const SIDE_HIGH := 0.17
const SIDE_GAP := 0.015
const SIDE_TEXT := 0.065
## The most of a side button's width its words take, so that they stand clear of its frame on an iPad's tall shape.
const SIDE_WORDS := 0.9
## The soft shadow that lifts a button off the street, as a share of the safe height; a button that is down has none.
const SHADOW_SHARE := 0.012
const SHADOW_ALPHA := 0.35
## The words on the filled part: nearly black, 5:1 on the bar's orange, where white and the ink stay under 4.5.
const FILL_INK := Color("0f0a1c")

var refreshes := 0
## The game's name; the street moves it while its show plays.
var name_sign := TitleName.new()
var main: Button
## Null until the shell asks for it: a device with nothing to set has none.
var settings: Button

var _others: Array[Button] = []
## "Test pages"; null on an iPhone, which has it in Settings.
var _corner: Button
var _area := Rect2()
var _shown := true
## The button that is held down and filling; null for none. The three below are made once, at the first filling.
var _filled: Button
var _share := 0.0
var _fill: Control
var _fill_back: Panel
var _fill_words: Label
var _latch := StickLatch.new()


func _init() -> void:
	_latch.follow(self)


## Whether this is more of a push of the stick that already moved the focus. The shell asks, and keeps it from the GUI,
## after the battery's watch has heard it; the other menus have a page_stick.gd for it.
func holds_back(event: InputEvent) -> bool:
	return _latch.holds_back(event, self)


## main_choice gets the big button, in the middle of the row; other_choices stand beside it, the first at its left.
func build(main_choice: StringName, other_choices: Array[StringName]) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_sign.name = "Name"
	name_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(name_sign)
	# Whole from the first picture on; only a street with a show moves it.
	name_sign.pose(INF)
	if not Device.test_pages_in_settings.call():
		_corner = Parts.test_pages_button()
		_corner.pressed.connect(test_pages.emit)
		add_child(_corner)
	for choice in other_choices:
		_others.append(_way_in(choice, Parts.button(NAMES[choice], WORDS[choice])))
	main = _way_in(main_choice, Parts.main_button(NAMES[main_choice], WORDS[main_choice]))
	_link_focus()
	TitleSeen.page = self


## The top left button, after build().
func add_settings() -> Button:
	settings = Parts.button("Settings", "Settings")
	settings.visible = _shown
	add_child(settings)
	_link_focus()
	return settings


func refresh(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	refreshes += 1
	name_sign.lay_out(name_rect(area))
	_place_row(area)
	if _corner != null:
		_place(_corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	if settings != null:
		_place(settings, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)
	_place_fill()


## Where the name stands and where the buttons begin, in this safe area: the same for every title page.
static func name_rect(area: Rect2) -> Rect2:
	var side := area.size.x * (Parts.CORNER_SIDE + Parts.CORNER_WIDE + NAME_GAP)
	return Rect2(area.position.x + side, area.position.y + area.size.y * NAME_TOP,
		area.size.x - 2.0 * side - area.size.y * CROWN_ROOM, area.size.y * NAME_HIGH)


static func buttons_top(area: Rect2) -> float:
	return Parts.main_rect(area).position.y


## Off while a TV's show plays: it goes on by itself.
func show_buttons(on: bool) -> void:
	_shown = on
	for b: Button in [main, _corner, settings] + _others:
		if b != null:
			b.visible = on
	if on and main.is_visible_in_tree():
		main.grab_focus()


## The button that was pressed before the game was in stays down and fills up to `share`; &"" for none.
func fill(choice: StringName, share: float) -> void:
	var b := _button_of(choice)
	var goes_on := b != null and b == _filled and _fill != null and _fill.visible
	if _filled != null and _filled != b:
		_filled.button_pressed = false
		_filled.toggle_mode = false
		_fill.visible = false
	_filled = b
	_share = clampf(share, 0.0, 1.0)
	if b == null:
		return
	# Held down; set again at each call, as another press on it would let it up.
	b.toggle_mode = true
	b.set_pressed_no_signal(true)
	if goes_on:
		_widen_fill()
	else:
		_place_fill()


## As a press on that button; nothing for a choice this device's title has not.
func press(choice: StringName) -> void:
	var b := _button_of(choice)
	if b == null:
		return
	if b == _corner:
		# The trial pages close this page, which cannot be while it is still being added.
		b.pressed.emit.call_deferred()
	else:
		b.pressed.emit()


func _button_of(choice: StringName) -> Button:
	if choice == &"settings":
		return settings
	if choice == &"test_pages":
		return _corner
	if not NAMES.has(choice):
		return null
	return get_node_or_null(NodePath(NAMES[choice])) as Button


func _way_in(choice: StringName, b: Button) -> Button:
	b.pressed.connect(chosen.emit.bind(choice))
	add_child(b)
	return b


## The ways in from left to right: the main one second where there are others.
func _row() -> Array[Button]:
	var row: Array[Button] = _others.duplicate()
	row.insert(mini(1, row.size()), main)
	return row


## The main button has the pages' shared place and the others stand beside it. With one other the two are centered.
func _place_row(area: Rect2) -> void:
	var main_box := Parts.main_rect(area)
	var side := Vector2(area.size.x * SIDE_WIDE, maxf(area.size.y * SIDE_HIGH, Parts.Limits.MIN_TOUCH_PX))
	var gap := area.size.x * SIDE_GAP
	if _others.size() == 1:
		main_box.position.x += (side.x + gap) / 2.0
	_place(main, main_box, Parts.MAIN_TEXT, area)
	var top := main_box.get_center().y - side.y / 2.0
	for i in _others.size():
		var left := main_box.position.x - gap - side.x if i == 0 else main_box.end.x + gap
		_place(_others[i], Rect2(Vector2(left, top), side), SIDE_TEXT, area)
		_fit_words(_others[i])


func _fit_words(b: Button) -> void:
	var px := b.get_theme_font_size("font_size")
	var wide := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > b.size.x * SIDE_WORDS:
		b.add_theme_font_size_override("font_size", floori(px * b.size.x * SIDE_WORDS / wide))


## On its rectangle with the page's frames, and a shadow under it while it is up.
func _place(b: Button, rect: Rect2, text_share: float, area: Rect2) -> void:
	Parts.place(b, rect, text_share, area)
	var up := b.get_theme_stylebox("normal") as StyleBoxFlat
	var down := up.duplicate() as StyleBoxFlat
	var depth := maxf(area.size.y * SHADOW_SHARE, 1.0)
	up.shadow_color = Color(Style.INK, SHADOW_ALPHA)
	up.shadow_size = roundi(depth)
	up.shadow_offset = Vector2(0.0, depth)
	b.add_theme_stylebox_override("pressed", down)


## The orange grows from the left inside the frame, and the words on it turn dark as it passes them.
func _place_fill() -> void:
	if _filled == null or _area.size.y == 0.0:
		return
	if _fill == null:
		_make_fill()
	if _fill.get_parent() != _filled:
		if _fill.get_parent() != null:
			_fill.get_parent().remove_child(_fill)
		_filled.add_child(_fill)
	var inset := Vector2.ONE * roundf(_area.size.y * Parts.FOCUS_SHARE)
	var inner := _filled.size - inset * 2.0
	_fill.visible = true
	_fill.position = inset
	var box := Parts.box(Style.ACCENT, Style.INK, Parts.edge_px(_area.size.y), _area.size.y)
	_fill_back.add_theme_stylebox_override("panel", box)
	_fill_back.size = inner
	_fill_words.text = _filled.text
	_fill_words.add_theme_font_size_override("font_size", _filled.get_theme_font_size("font_size"))
	_fill_words.position = -inset
	_fill_words.size = _filled.size
	_widen_fill()


## The one thing that changes while a press waits.
func _widen_fill() -> void:
	_fill.size = Vector2(_fill_back.size.x * _share, _fill_back.size.y)


func _make_fill() -> void:
	_fill = Control.new()
	_fill.name = "Fill"
	_fill.clip_contents = true
	_fill_back = Panel.new()
	_fill_words = Style.label("", Style.title_font(), 16)
	_fill_words.add_theme_color_override("font_color", FILL_INK)
	_fill_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fill_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for part: Control in [_fill, _fill_back, _fill_words]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.add_child(_fill_back)
	_fill.add_child(_fill_words)


## Arrows walk the row; up goes to the corners and down back; every edge stops.
func _link_focus() -> void:
	var row := _row()
	var corners: Array[Button] = []
	for b: Button in [settings, _corner]:
		if b != null:
			corners.append(b)
	for i in row.size():
		var above := row[i]
		if not corners.is_empty():
			above = corners[0] if i == 0 and row.size() > 1 else corners[-1]
		Focus.neighbors(row[i], row[maxi(i - 1, 0)], above, row[mini(i + 1, row.size() - 1)], row[i])
	for b in corners:
		Focus.neighbors(b, corners[0], b, corners[-1], row[0] if b == settings else row[-1])
	var order: Array[Control] = []
	order.append_array(corners)
	order.append_array(row)
	Focus.ring(order)
