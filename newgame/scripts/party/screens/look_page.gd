## Picking a toy, on one page for a child of six: the big toy, 8 colors, 6 hats, "Done" and "Change name". It is told
## the host's looks as often as they come and follows them; a pick shows at once and is said by a signal. It holds no
## network code. It keeps its own quick-tap guard: who holds the page calls pass_time, and asks swallows_back before the
## system's Back.
extends Control

signal picked(color: int, hat: String, animal: String, face: String)
signal done
signal change_name

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Cell := preload("res://scripts/party/screens/look_cell.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Limits := preload("res://scripts/limits.gd")

## Shares of the safe width: the toy's card at the left, the choices at the right and the gap between two choices.
const TOY_LEFT := 0.01
const TOY_WIDE := 0.33
const CHOICES_LEFT := 0.35
const CHOICES_WIDE := 0.64
const CHOICE_GAP := 0.008
## The toy's card, without the name's strip, is at most this much higher than wide.
const CARD_TALL := 1.2
## Shares of the safe height: the card's room, which ends above "Done" since the card reaches over its left end.
const CARD_TOP := 0.04
const CARD_BOTTOM := 0.73
## Share of the safe height: the strip at the card's foot for the player's name, which the toy keeps above.
const NAME_HIGH := 0.13
## The toy's share of the room over the name, so that a tall hat keeps clear of the frame.
const TOY_SHARE := 0.95
## The largest the toy is painted, in heads' own sizes; it never shows larger.
const TOY_MOST_TIMES := 5
## Shares of the safe height: each word's top, the two rows' tops and height.
const COLOR_WORD_TOP := 0.11
const COLORS_TOP := 0.205
const HAT_WORD_TOP := 0.43
const HATS_TOP := 0.525
const ROW_HIGH := 0.205
const WORD_TEXT := 0.07
## "Change name" in the top right corner: higher than other pages' corner buttons, for a small finger.
const RENAME_WIDE := 0.24
const RENAME_HIGH := 0.16
const RENAME_TEXT := 0.055
## How far the toy card's fill goes from the toy's color to white.
const CARD_PALE := 0.75

var _color := 0
var _hat := CarParts.NO_HAT
var _animal := PlayerLook.ANIMALS[0]
var _face := PlayerLook.FACES[0]
## The color the host last said is this player's: its mark in the heads is our own, also after another was picked.
var _told_color := -1
## Message's "heads", or "" before the first looks.
var _heads := ""
## The host.s last looks, or null before the first.
var _said: Message
var _area := Rect2()
var _card := Panel.new()
var _toy := TextureRect.new()
var _name := Parts.line("ToyName", "")
var _color_word := Parts.line("ColorWord", "Color")
var _hat_word := Parts.line("HatWord", "Hat")
var _colors: Array[Cell] = []
var _hats: Array[Cell] = []
var _rename := Parts.button("ChangeName", "Change name")
var _done := Parts.main_button("Done", "Done")
var _fresh := Fresh.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.name = "ToyCard"
	_toy.name = "Toy"
	_toy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toy.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for node: Control in [_card, _toy, _name]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(node)
	add_child(_rename)
	add_child(_color_word)
	for i in Limits.PLAYER_COLORS:
		_colors.append(_new_cell("Color%d" % i, _pick_color.bind(i)))
	add_child(_hat_word)
	for i in CarParts.PICKABLE_HATS.size():
		_hats.append(_new_cell("Hat%d" % i, _pick_hat.bind(CarParts.PICKABLE_HATS[i])))
	_done.pressed.connect(done.emit)
	_rename.pressed.connect(change_name.emit)
	add_child(_done)
	visibility_changed.connect(_watch)


# Ahead of the GUI, as on the phone's other pages.
func _input(event: InputEvent) -> void:
	_watch()
	if _fresh.swallows(event):
		get_viewport().set_input_as_handled()


## Lets the guard's time pass.
func pass_time(delta_s: float) -> void:
	_fresh.step(delta_s)
	_watch()


## Asked before the system's Back, which is no input event.
func swallows_back() -> bool:
	_watch()
	return _fresh.press()


## The host's looks: this player's color and hat, and who has which color.
func tell(looks: Message) -> void:
	_color = looks.color
	_hat = looks.hat
	_said = looks
	_told_color = looks.color
	_heads = looks.heads
	_show()


## The look to show until the first looks come; after that the host's holds.
func show_look(look: PlayerLook) -> void:
	if _heads != "":
		return
	_color = look.color
	_hat = look.hat
	_animal = look.animal
	_face = look.face
	_show()


## The player's name, under the toy.
func show_name(text: String) -> void:
	_name.text = text
	_place_name()


## For a remote or a pad: the focus starts on the own color.
func open() -> void:
	_colors[_color].grab_focus()


func lay_out(area: Rect2) -> void:
	_area = area
	var high := area.size.y
	_lay_out_toy()
	var rename := Vector2(area.size.x * RENAME_WIDE, high * RENAME_HIGH)
	var right := area.end.x - area.size.x * Parts.CORNER_SIDE
	var corner := Rect2(Vector2(right - rename.x, area.position.y + high * Parts.CORNER_TOP), rename)
	Parts.place(_rename, corner, RENAME_TEXT, area)
	_place_word(_color_word, COLOR_WORD_TOP)
	_place_word(_hat_word, HAT_WORD_TOP)
	_place_row(_colors, COLORS_TOP)
	_place_row(_hats, HATS_TOP)
	Parts.place(_done, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	_show()


func _new_cell(node_name: String, on_press: Callable) -> Cell:
	var cell := Cell.new()
	cell.name = node_name
	cell.pressed.connect(on_press)
	add_child(cell)
	return cell


func _pick_color(color: int) -> void:
	if color != _color:
		_pick(color, _hat)


func _pick_hat(hat: String) -> void:
	if _cell_hat(hat) == _own().drawn_hat():
		return
	# The first cell is the bear with no hat, which shows the ears.
	if hat == CarParts.NO_HAT:
		_animal = PlayerLook.ANIMALS[0]
	_pick(_color, hat)


func _pick(color: int, hat: String) -> void:
	_color = color
	_hat = hat
	_show()
	picked.emit(color, hat, _animal, _face)


func _own() -> PlayerLook:
	return PlayerLook.new(_color, _hat, _animal, _face)


## The hat a hat cell shows. Until the animals are drawn the first one, no hat, shows the bear's ears.
static func _cell_hat(hat: String) -> String:
	return PlayerLook.OLD_EARS if hat == CarParts.NO_HAT else hat


## Null and nothing seen while hidden, so that a page shown again waits again.
func _watch() -> void:
	_fresh.see(self if is_visible_in_tree() else null)


func _lay_out_toy() -> void:
	var wide := _area.size.x * TOY_WIDE
	var room := _area.size.y * (CARD_BOTTOM - CARD_TOP)
	var card := Vector2(wide, minf(wide * CARD_TALL + _area.size.y * NAME_HIGH, room))
	var top := _area.size.y * CARD_TOP + (room - card.y) / 2.0
	_card.position = _area.position + Vector2(_area.size.x * TOY_LEFT, top)
	_card.size = card
	var over := Vector2(card.x, card.y - _area.size.y * NAME_HIGH)
	var side := minf(minf(over.x, over.y) * TOY_SHARE, float(Face.SIDE * TOY_MOST_TIMES))
	_toy.size = Vector2(side, side)
	_toy.position = _card.position + (over - _toy.size) / 2.0
	_place_name()


## As large as the strip is high, or smaller where the name is too wide for the card.
func _place_name() -> void:
	if not _area.has_area():
		return
	# Two frame widths stay free at the card's foot, so that no letter's tail touches the frame.
	var foot := 2.0 * Parts.edge_px(_area.size.y)
	# Whole, so that the label's height, rounded up, is no higher.
	var strip := floorf(_area.size.y * NAME_HIGH - foot)
	var font := _name.get_theme_font("font")
	var high_px := int(strip * Parts.MEASURE_PX / font.get_height(Parts.MEASURE_PX))
	var px := mini(high_px, Parts.name_px(_name.text, _card.size.x))
	_name.add_theme_font_size_override("font_size", px)
	_name.size = Vector2(_card.size.x, ceilf(font.get_height(px)))
	_name.position = Vector2(_card.position.x, _card.get_rect().end.y - foot - _name.size.y - maxf(strip - _name.size.y, 0.0) / 2.0)


func _place_word(word: Label, top: float) -> void:
	word.add_theme_font_size_override("font_size", int(_area.size.y * WORD_TEXT))
	Style.fit(word)
	word.position = _area.position + Vector2(_area.size.x * CHOICES_LEFT, _area.size.y * top)


func _place_row(cells: Array[Cell], top: float) -> void:
	var gap := _area.size.x * CHOICE_GAP
	var wide := floorf((_area.size.x * CHOICES_WIDE - gap * (cells.size() - 1)) / cells.size())
	var size := Vector2(wide, floorf(_area.size.y * ROW_HIGH))
	var left := _area.position.x + _area.size.x * CHOICES_LEFT
	for i in cells.size():
		var at := Vector2(left + (wide + gap) * i, _area.position.y + _area.size.y * top)
		cells[i].place(Rect2(at, size), _area)


## Draws everything from what is known: nothing is shown that was not picked or told.
func _show() -> void:
	if not _area.has_area():
		return
	var high := _area.size.y
	var look := _own()
	var fill := look.ink().lerp(Style.CARD, CARD_PALE)
	_card.add_theme_stylebox_override("panel", Parts.box(fill, Style.INK, Parts.edge_px(high), high))
	_toy.texture = Face.paint(look.ink(), CarParts.worn(look.drawn_hat()), false, _times(_toy.size.x))
	for i in _colors.size():
		_show_color(i, high)
	for i in _hats.size():
		var hat := CarParts.PICKABLE_HATS[i]
		_hats[i].show_head(Face.paint(look.ink(), CarParts.worn(_cell_hat(hat)), false, _times(_hats[i].head_side())))
		_hats[i].mark_state(_cell_hat(hat) == look.drawn_hat(), false, high)
	_link_focus()


func _show_color(color: int, high: float) -> void:
	var cell := _colors[color]
	var holder := _holder_hat(color)
	cell.show_swatch(PlayerColors.of(color), high)
	var head: Texture2D = null
	if holder != "":
		head = Face.paint(PlayerColors.of(color), CarParts.worn(holder), false, _times(cell.head_side()))
	cell.show_head(head)
	var focused := is_inside_tree() and cell.has_focus()
	cell.mark_state(color == _color, holder != "", high)
	if focused and holder != "":
		_colors[_color].grab_focus()


## The hat that is drawn on the other player who has this color, or "" when it is free or this player's own.
func _holder_hat(color: int) -> String:
	if color == _color or color == _told_color or color >= _heads.length() or _heads[color] == Message.HEAD_FREE:
		return ""
	return Heads.held(_said, color).drawn_hat()


## How many times a head's own size it has to be painted to be sharp at this width.
func _times(side: float) -> int:
	return clampi(ceili(side / Face.SIDE), 1, TOY_MOST_TIMES)


## For a remote: rows are walked left and right over taken colors, and up and down go to the own choice of a row.
func _link_focus() -> void:
	var free: Array[Control] = []
	for cell in _colors:
		if not cell.disabled:
			free.append(cell)
	var own_color: Control = _colors[_color]
	var own_hat: Control = _hats[0]
	for i in _hats.size():
		if _cell_hat(CarParts.PICKABLE_HATS[i]) == _own().drawn_hat():
			own_hat = _hats[i]
	_link_row(free, _rename, own_hat)
	var hats: Array[Control] = []
	hats.assign(_hats)
	_link_row(hats, own_color, _done)
	_link_alone(_rename, _rename, own_color)
	_link_alone(_done, own_hat, _done)
	var order: Array[Control] = [_rename]
	order.append_array(free)
	order.append_array(hats)
	order.append(_done)
	for i in order.size():
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[i - 1])


## A row's ends stop.
func _link_row(row: Array[Control], above: Control, below: Control) -> void:
	for i in row.size():
		var c := row[i]
		c.focus_neighbor_left = c.get_path_to(row[maxi(i - 1, 0)])
		c.focus_neighbor_right = c.get_path_to(row[mini(i + 1, row.size() - 1)])
		c.focus_neighbor_top = c.get_path_to(above)
		c.focus_neighbor_bottom = c.get_path_to(below)


func _link_alone(c: Control, above: Control, below: Control) -> void:
	c.focus_neighbor_left = c.get_path_to(c)
	c.focus_neighbor_right = c.get_path_to(c)
	c.focus_neighbor_top = c.get_path_to(above)
	c.focus_neighbor_bottom = c.get_path_to(below)
