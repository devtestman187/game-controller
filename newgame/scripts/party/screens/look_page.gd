## Picking a toy, on one page for a child of six: the big head on its card, a folder with the tabs "Color", "Animal",
## "Face" and "Hat", "Change name" and "Done". It is told the host's looks as often as they come and follows them; a
## pick shows at once and is said by a signal. It holds no network code. It keeps its own quick-tap guard: who holds
## the page calls pass_time, and asks swallows_back before the system's Back.
extends Control

signal picked(color: int, hat: String, animal: String, face: String)
signal done
signal change_name

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Card := preload("res://scripts/party/screens/look_card.gd")
const Tab := preload("res://scripts/party/screens/look_tab.gd")
const Sheet := preload("res://scripts/party/screens/look_sheet.gd")
const Focus := preload("res://scripts/party/screens/look_focus.gd")
const PageStick := preload("res://scripts/party/screens/page_stick.gd")
const Builder := preload("res://scripts/party/screens/look_builder.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Limits := preload("res://scripts/limits.gd")

## The four sheets' papers, in the tabs' order: peach, green, blue and pink.
const PAPERS: Array[Color] = [Color("ffdaab"), Color("d2eab6"), Color("c1e1f7"), Color("f6cddf")]
## The sheet a page that has just come up shows.
const FIRST_SHEET := Sheet.Kind.ANIMAL
## Shares of the safe width: the card with "Change name" under it, the folder, and "Done" at the lower right.
const CARD_LEFT := 0.01
const CARD_WIDE := 0.31
const FOLDER_LEFT := 0.335
const FOLDER_WIDE := 0.655
const DONE_LEFT := 0.63
const DONE_WIDE := 0.36
## Shares of the safe height, top to bottom: the open tab's top, a closed tab's, the sheet, and the buttons under it.
const OPEN_TOP := 0.005
const TAB_TOP := 0.03
const SHEET_TOP := 0.23
const SHEET_BOTTOM := 0.795
const CARD_TOP := 0.03
const FOOT_TOP := 0.825
const FOOT_BOTTOM := 0.975
## Between tiles and around them, as shares of the safe width (across) and height (down).
const TILE_GAP := Vector2(0.008, 0.016)
const SHEET_PAD := Vector2(0.012, 0.022)
## Between two tabs, as a share of the safe width.
const TAB_GAP := 0.004
## The most of an equal tab's width its word may take before the tabs are made wide by their words.
const WORD_MOST := 0.82
const RENAME_TEXT := 0.055

## This player's look: what was picked, or what the host said last.
var _look := PlayerLook.new()
## The color the host last said is this player's: its mark in the heads is our own, also after another was picked.
var _told_color := -1
## The host's last looks, or null before the first.
var _said: Message
var _area := Rect2()
var _open_sheet := FIRST_SHEET
var _card := Card.new()
var _paper := Panel.new()
var _sheets: Array[Sheet] = []
var _tabs: Array[Tab] = []
var _rename := Parts.button("ChangeName", "Change name")
var _done := Parts.main_button("Done", "Done")
var _fresh := Fresh.new()
var _focus := Focus.new()
var _builder := Builder.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	add_child(_rename)
	_paper.name = "Sheet"
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	for kind: Sheet.Kind in Sheet.Kind.values():
		var tab := Tab.new(Sheet.NAMES[kind], PAPERS[kind])
		tab.name = "Tab" + Sheet.NAMES[kind]
		tab.pressed.connect(_open_tab.bind(kind))
		add_child(tab)
		_tabs.append(tab)
	for kind: Sheet.Kind in Sheet.Kind.values():
		var sheet := Sheet.new(kind)
		sheet.tapped.connect(_pick.bind(kind))
		add_child(sheet)
		_sheets.append(sheet)
	_done.pressed.connect(done.emit)
	_rename.pressed.connect(change_name.emit)
	add_child(_done)
	visibility_changed.connect(_watch)
	PageStick.new(self)


# Ahead of the GUI, as on the phone's other pages.
func _input(event: InputEvent) -> void:
	_watch()
	if _fresh.swallows(event):
		get_viewport().set_input_as_handled()


# The heads are painted a little in every picture, so that the page never stops.
func _process(_delta: float) -> void:
	if is_visible_in_tree():
		build_frame()


## Whether heads are still being painted.
func building() -> bool:
	return _builder.busy()


## One picture's share of the painting.
func build_frame() -> void:
	_builder.run()


## Lets the guard's time pass.
func pass_time(delta_s: float) -> void:
	_fresh.step(delta_s)
	_watch()


## Asked before the system's Back, which is no input event.
func swallows_back() -> bool:
	_watch()
	return _fresh.press()


## The host's looks: this player's own, and who has which color.
func tell(looks: Message) -> void:
	_look = looks.own_look()
	_said = looks
	_told_color = looks.color
	_show()


## The look to show until the first looks come; after that the host's holds.
func show_look(look: PlayerLook) -> void:
	if _said != null:
		return
	_look = look.copy()
	_show()


## The player's name, under the big head.
func show_name(text: String) -> void:
	_card.show_name(text)


## For a remote or a pad: the page starts on the animals, with the focus on the player's own.
func open() -> void:
	_open_sheet = FIRST_SHEET
	_show()
	_sheets[_open_sheet].cells[Sheet.chosen_of(_open_sheet, _look)].grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_card.place(_share(Rect2(CARD_LEFT, CARD_TOP, CARD_WIDE, SHEET_BOTTOM - CARD_TOP)), area)
	Parts.place(_rename, _share(Rect2(CARD_LEFT, FOOT_TOP, CARD_WIDE, FOOT_BOTTOM - FOOT_TOP)), RENAME_TEXT, area)
	Parts.place(_done, _share(Rect2(DONE_LEFT, FOOT_TOP, DONE_WIDE, FOOT_BOTTOM - FOOT_TOP)), Parts.MAIN_TEXT, area)
	var folder := _share(Rect2(FOLDER_LEFT, SHEET_TOP, FOLDER_WIDE, SHEET_BOTTOM - SHEET_TOP))
	_paper.position = folder.position
	_paper.size = folder.size
	var pad := SHEET_PAD * area.size
	var inside := folder.grow_individual(-pad.x, -pad.y, -pad.x, -pad.y)
	for sheet in _sheets:
		sheet.place(inside, TILE_GAP * area.size, area)
	_show()


## A rectangle of shares of the safe area, in whole pixels.
func _share(share: Rect2) -> Rect2:
	var from := (_area.position + share.position * _area.size).round()
	return Rect2(from, (_area.position + share.end * _area.size).round() - from)


# The tabs stand on the sheet, the open one higher, inside the sheet's round corners.
func _place_tabs() -> void:
	var high := _area.size.y
	var left := _paper.position.x + Parts.radius_px(high) * 0.5
	var gap := roundf(_area.size.x * TAB_GAP)
	var room := _paper.size.x - Parts.radius_px(high) - gap * (_tabs.size() - 1)
	var widths := _tab_widths(room, high)
	var closed := _paper.position.y - roundf(_area.position.y + high * TAB_TOP)
	var stacked := false
	for i in _tabs.size():
		stacked = stacked or _tabs[i].wide_beside(high, closed) > widths[i]
	for i in _tabs.size():
		var top := roundf(_area.position.y + high * (OPEN_TOP if i == _open_sheet else TAB_TOP))
		var rect := Rect2(left, top, widths[i], _paper.position.y - top)
		_tabs[i].place(rect, _area, i == _open_sheet, stacked)
		left += widths[i] + gap


# Equal tabs while the longest word has its room in one; else each gets its word and an equal share of what is left.
func _tab_widths(room: float, high: float) -> Array[float]:
	var words: Array[float] = []
	var total := 0.0
	for tab in _tabs:
		words.append(tab.word_wide(high))
		total += words.back()
	var equal := floorf(room / _tabs.size())
	var out: Array[float] = []
	for word: float in words:
		out.append(equal if words.max() <= equal * WORD_MOST else floorf(word + (room - total) / _tabs.size()))
	return out


func _open_tab(kind: Sheet.Kind) -> void:
	_open_sheet = kind
	_show()


func _pick(index: int, kind: Sheet.Kind) -> void:
	if index == Sheet.chosen_of(kind, _look) or (kind == Sheet.Kind.COLOR and _holders()[index] != null):
		return
	_look = Sheet.with_choice(kind, _look, index)
	_show()
	picked.emit(_look.color, _look.hat, _look.animal, _look.face)


## Null and nothing seen while hidden, so that a page shown again waits again.
func _watch() -> void:
	_fresh.see(self if is_visible_in_tree() else null)


## For each color the look of the other player who has it, or null when it is free or this player's own.
func _holders() -> Array[PlayerLook]:
	var out: Array[PlayerLook] = []
	for color in Limits.PLAYER_COLORS:
		var taken := _said != null and color != _look.color and color != _told_color \
			and color < _said.heads.length() and _said.heads[color] != Message.HEAD_FREE
		out.append(Heads.held(_said, color) if taken else null)
	return out


## Draws everything from what is known: nothing is shown that was not picked or told.
func _show() -> void:
	if not _area.has_area():
		return
	var high := _area.size.y
	_builder.clear()
	_card.show_ground(_look)
	_builder.want_at_once(_look, _card.toy_times(), _card.show_toy)
	_paper.add_theme_stylebox_override("panel",
		Parts.box(PAPERS[_open_sheet], Style.INK, Parts.edge_px(high), high))
	_place_tabs()
	_show_icons()
	var sheet := _sheets[_open_sheet]
	var held := _held_focus(sheet)
	var holders := _holders()
	for other in _sheets:
		other.visible = other == sheet
		other.show_choices(_look, holders, high, _builder)
	# A color that was taken while it held the focus hands it to the own one.
	if held != null and held.disabled:
		sheet.cells[Sheet.chosen_of(_open_sheet, _look)].grab_focus()
	_link_focus()


## The open sheet's tile that has the focus, or null.
func _held_focus(sheet: Sheet) -> Button:
	for cell in sheet.cells:
		if is_inside_tree() and cell.has_focus():
			return cell
	return null


func _show_icons() -> void:
	_tabs[Sheet.Kind.COLOR].show_disc(PlayerColors.of(_look.color), _area.size.y)
	for kind: Sheet.Kind in [Sheet.Kind.ANIMAL, Sheet.Kind.FACE, Sheet.Kind.HAT]:
		var look := Sheet.head_of(kind, _look, Sheet.chosen_of(kind, _look))
		var times := clampi(ceili(_tabs[kind].icon_side() / Builder.HeadPicture.SIDE), 1, Sheet.MOST_TIMES)
		_builder.want(look, times, _tabs[kind].show_head)


func _link_focus() -> void:
	_focus.tabs.assign(_tabs)
	_focus.cells = _sheets[_open_sheet].cells
	_focus.chosen = Sheet.chosen_of(_open_sheet, _look)
	_focus.open_tab = _open_sheet
	_focus.rename = _rename
	_focus.done = _done
	_focus.link()
