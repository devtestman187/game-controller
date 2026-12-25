## "How many games?": three lengths, each with as many dots, the party's one marked; Start, Back at the top left and
## More at the top right. It shows what the host's party says and changes nothing itself: the shell hears what was
## pressed. A hidden page is not refreshed, and only what changed is written.
extends Control

## With the turn that was on screen.
signal start_chosen(turn: int)
signal length_chosen(games: int)
signal back_chosen
signal more_chosen
## The player's own toy, shown where one plays alone, was pressed.
signal toy_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

## The own toy's share of its frame left free on each side, and how many times a head's size it is painted.
const TOY_INSET := 0.08
const TOY_PAINT_TIMES := 2
## The cards' names and words, in the order of Party.LENGTHS.
const CARD_NAMES: Array[String] = ["Short", "Medium", "Long"]
## Shares of the safe area: the title's text, the cards' top, the gap above Start, a card's width and the gap between.
const TITLE_TEXT := 0.075
const CARDS_TOP := 0.2
const CARDS_ABOVE_MAIN := 0.05
const CARD_WIDE := 0.27
const CARD_GAP := 0.04
const CARD_TEXT := 0.075
## A card's dots: the gap under the words as a share of a dot (over one dot, so that they read apart from the words),
## the largest size as a share of the card's height, the room of the longest row as a share of the card's width, and
## the gap between dots as a share of a dot.
const DOTS_UNDER := 1.2
const DOT_HIGH := 0.1
const DOTS_WIDE := 0.8
const DOT_GAP := 0.6

var refreshes := 0
## Changes made to what is on screen.
var writes := 0

var _host: HostPage
var _turn := 0
var _length := 0
var _area := Rect2()
var _title := Style.label("How many games?", Style.title_font(), 16)
var _cards: Array[Button] = []
var _start := Parts.main_button("Start", "Start")
var _back := Parts.button("Back", "Back")
var _more := Parts.button("More", "More")
## Null until show_toy; a party with phones shows none here.
var _toy: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	_more.pressed.connect(more_chosen.emit)
	add_child(_more)
	for i in CARD_NAMES.size():
		_add_card(CARD_NAMES[i], Party.LENGTHS[i])
	_start.pressed.connect(func() -> void: start_chosen.emit(_turn))
	add_child(_start)
	visibility_changed.connect(refresh)


## Out of the tree the page stops listening to the host, as the host's pictures would still call it.
func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


## Once, in the tree. The card of the party's length has the focus.
func show_host(host: HostPage) -> void:
	_host = host
	host.stepped.connect(refresh)
	refresh()
	_link_focus()
	_chosen().grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	Parts.place(_back, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)
	Parts.place(_more, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	Parts.place(_start, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	_lay_out_title()
	_lay_out_cards()
	_lay_out_toy()
	_mark_cards()


func refresh() -> void:
	if _host == null or not is_visible_in_tree():
		return
	refreshes += 1
	var party: Party = _host.party_host.party
	_turn = party.turn
	if _length != party.length:
		_length = party.length
		_mark_cards()
		_link_start()
		writes += 1
	var off := not Asks.allowed(party, Party.SCREEN, Asks.What.START)
	if _start.disabled != off:
		Parts.set_off(_start, off)
		writes += 1


## Back from More: the focus is where it was.
func focus_more() -> void:
	_more.grab_focus()


## Back from the picking page.
func focus_toy() -> void:
	_toy.grab_focus()


## The player's own toy as a button left of Start. After show_host; again when the look changed.
func show_toy(look: PlayerLook) -> void:
	if _toy == null:
		_add_toy()
	var head: TextureRect = _toy.get_node("Head")
	head.texture = Face.paint(look.ink(), CarParts.worn(look.hat), false, TOY_PAINT_TIMES)


func _add_toy() -> void:
	_toy = Parts.button("MyHead", "")
	_toy.pressed.connect(toy_chosen.emit)
	var head := TextureRect.new()
	head.name = "Head"
	head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toy.add_child(head)
	add_child(_toy)
	_lay_out_toy()
	_link_focus()


## A square as high as Start, in the bottom left corner.
func _lay_out_toy() -> void:
	if _toy == null or not _area.has_area():
		return
	var start := Parts.main_rect(_area)
	var side := start.size.y
	var at := Vector2(_area.position.x + _area.size.x * Parts.CORNER_SIDE, start.position.y)
	Parts.place(_toy, Rect2(at, Vector2(side, side)), CARD_TEXT, _area)
	var head: TextureRect = _toy.get_node("Head")
	head.position = Vector2.ONE * side * TOY_INSET
	head.size = Vector2.ONE * side * (1.0 - TOY_INSET * 2.0)


func _chosen() -> Button:
	return _cards[Party.LENGTHS.find(_length)]


func _add_card(word: String, games: int) -> void:
	var card := Parts.button(word, "%s %d" % [word, games])
	card.pressed.connect(func() -> void: length_chosen.emit(games))
	for i in games:
		var dot := Panel.new()
		dot.name = "Dot%d" % i
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(dot)
	add_child(card)
	_cards.append(card)


## Marks the card of the party's length, once the page knows its size and the party.
func _mark_cards() -> void:
	var high := _area.size.y
	if high <= 0.0 or _length == 0:
		return
	for i in _cards.size():
		Parts.mark(_cards[i], Party.LENGTHS[i] == _length, high)
		_make_dot_room(_cards[i])


## A Button writes its words in the middle of what its frame's margins leave: the foot's margin keeps the dots' room,
## so that words and dots stand in the middle as one group.
func _make_dot_room(card: Button) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var box := card.get_theme_stylebox(state)
		box.content_margin_top = 0.0
		box.content_margin_bottom = _dot_px(card) * (DOTS_UNDER + 1.0)


func _dot_px(card: Button) -> float:
	var longest: int = Party.LENGTHS.max()
	var fits := card.size.x * DOTS_WIDE / (longest + (longest - 1) * DOT_GAP)
	return floorf(minf(fits, card.size.y * DOT_HIGH))


func _lay_out_title() -> void:
	_title.add_theme_font_size_override("font_size", int(_area.size.y * TITLE_TEXT))
	Style.fit(_title)
	var corner := Parts.corner_rect(_area)
	_title.position = Vector2(_area.get_center().x - _title.size.x / 2.0, corner.get_center().y - _title.size.y / 2.0)


func _lay_out_cards() -> void:
	var top := _area.position.y + _area.size.y * CARDS_TOP
	var bottom := Parts.main_rect(_area).position.y - _area.size.y * CARDS_ABOVE_MAIN
	var size := Vector2(_area.size.x * CARD_WIDE, bottom - top)
	var step := size.x + _area.size.x * CARD_GAP
	var left := _area.get_center().x - step - size.x / 2.0
	for i in _cards.size():
		Parts.place(_cards[i], Rect2(Vector2(left + step * i, top), size), CARD_TEXT, _area)
		_lay_out_dots(_cards[i], Party.LENGTHS[i])


## One row under the words; every card's dots have the size that fits the longest row.
func _lay_out_dots(card: Button, games: int) -> void:
	var dot := _dot_px(card)
	var font := card.get_theme_font("font")
	var words_high := font.get_height(card.get_theme_font_size("font_size"))
	var under := dot * DOTS_UNDER
	var top := (card.size.y - words_high - under - dot) / 2.0 + words_high + under
	var step := dot * (1.0 + DOT_GAP)
	var left := (card.size.x - (step * games - dot * DOT_GAP)) / 2.0
	var box := StyleBoxFlat.new()
	box.bg_color = Style.INK
	box.set_corner_radius_all(int(dot / 2.0))
	for i in games:
		var panel: Panel = card.get_node("Dot%d" % i)
		panel.add_theme_stylebox_override("panel", box)
		panel.position = Vector2(left + step * i, top)
		panel.size = Vector2(dot, dot)


## A row of cards between the two corner buttons above and Start below; the ends stop.
func _link_focus() -> void:
	for b: Button in _buttons():
		var own := b.get_path_to(b)
		b.focus_neighbor_left = own
		b.focus_neighbor_right = own
		b.focus_neighbor_top = own
		b.focus_neighbor_bottom = own
	_back.focus_neighbor_right = _back.get_path_to(_more)
	_back.focus_neighbor_bottom = _back.get_path_to(_cards[0])
	_more.focus_neighbor_left = _more.get_path_to(_back)
	_more.focus_neighbor_bottom = _more.get_path_to(_cards[-1])
	for i in _cards.size():
		var card := _cards[i]
		card.focus_neighbor_left = card.get_path_to(_cards[maxi(i - 1, 0)])
		card.focus_neighbor_right = card.get_path_to(_cards[mini(i + 1, _cards.size() - 1)])
		card.focus_neighbor_top = card.get_path_to(_more if i == _cards.size() - 1 else _back)
		card.focus_neighbor_bottom = card.get_path_to(_start)
	if _toy != null:
		_start.focus_neighbor_left = _start.get_path_to(_toy)
		_toy.focus_neighbor_right = _toy.get_path_to(_start)
		_toy.focus_neighbor_top = _toy.get_path_to(_cards[0])
	var all := _buttons()
	for i in all.size():
		all[i].focus_next = all[i].get_path_to(all[(i + 1) % all.size()])
		all[i].focus_previous = all[i].get_path_to(all[i - 1])
	_link_start()


## Up from Start goes to the marked card.
func _link_start() -> void:
	if _start.is_inside_tree() and _length != 0:
		_start.focus_neighbor_top = _start.get_path_to(_chosen())


func _buttons() -> Array[Button]:
	var out: Array[Button] = [_back, _more]
	out.append_array(_cards)
	out.append(_start)
	if _toy != null:
		out.append(_toy)
	return out
