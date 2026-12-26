## The big screen's lobby: the town with everyone who joined on their lot, the card that says how to join over it and
## Start under it; or, when this device cannot host, why. Settings and Back are in the top corners. It shows what the
## host's party says and asks for nothing itself: the shell hears start_chosen, back_chosen and settings_chosen. A
## hidden lobby is not refreshed, and only what changed is written. The town is the one it is shown with; while it
## builds, plain lawn color lies over it (town_backdrop.gd).
extends Control

## With the turn that was on screen.
signal start_chosen(turn: int)
signal back_chosen
signal settings_chosen
## The town came onto the screen or left it, so the shell's paper has to make way or come back.
signal town_changed

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Ink := preload("res://scripts/ink.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const TownBackdrop := preload("res://scripts/party/screens/town_backdrop.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const LotsSeen := preload("res://scripts/party/screens/lots_seen.gd")

## The join card stands above the town. Shares of the safe height: its top and height, the room at its sides, the gap
## between the words and the digits, and the text sizes. The digits are read from a sofa.
const CARD_TOP := 0.015
const CARD_HIGH := 0.23
const CARD_PAD := 0.03
const CARD_GAP := 0.05
const WORDS_TEXT := 0.055
const CODE_TEXT := 0.18
## The join number under the digits, in small print. With it the card starts higher, and the code's line ends at the
## digits' baseline (no digit hangs below it), so that the card stays low enough to leave the town its room. Under the
## digits' baseline the card is this share higher than the number's own line reaches, and the number's ink stands in the
## middle of the room between the digits' ink and the card's frame.
const NUMBER_TEXT := 0.04
const NUMBERED_CARD_TOP := 0.008
const NUMBER_ROOM := 0.045
## Both corner buttons' width, as a share of the safe width: narrower than a page's one corner button, so that the
## card stands between them on a 16:10 screen, and still wide enough for "Settings" at the corner text's size.
const CORNERS_WIDE := 0.15
## What a remote's or a keyboard's arrows do.
const ARROWS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]
## The card is sized for four of a wide digit, so it does not move with the code.
const WIDE_CODE := "8888"
## Why there is no hosting: its top and text size, as shares of the safe height.
const PROBLEM_TOP := 0.4
const PROBLEM_TEXT := 0.07
## The town keeps room at its top for a newest reward. A lobby has none (a party's rewards are cleared before it), so
## that much of the town may reach up behind the card, as a share of the screen's height; the toys are larger for it.
const EMPTY_SKY := 0.1

## Set before show_host on a TV, where Start is hidden until a phone is in.
var tv := false
var refreshes := 0
## Changes made to what is on screen.
var writes := 0
## Lists of lots made for the town, so a test can tell that a still lobby makes none.
var lot_lists := 0
## Whether the town is on the screen behind this page.
var shows_town: bool:
	get:
		return _lawn.shows

var _host: HostPage
var _town: TownGate
var _turn := 0
var _area := Rect2()
var _lawn := TownBackdrop.new()
## What the last list of lots was made of.
var _seen := LotsSeen.new()
var _card := Panel.new()
var _join: Label
var _type: Label
var _code: Label
## The title font, the code's own copy, as the card changes how high its line is.
var _code_font: FontVariation = Style.title_font()
var _number: Label
var _problem: Label
var _start := Parts.main_button("Start", "Start")
var _back := Parts.button("Back", "Back")
var _settings := Parts.button("Settings", "Settings")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lawn.changed.connect(town_changed.emit)
	# The start of a party: the crown to play for hangs beside the join card.
	_lawn.crowned = true
	add_child(_lawn)
	_build_card()
	_problem = _line(self, "Problem", "", Style.number_font())
	_problem.visible = false
	Parts.set_off(_start, true)
	_start.pressed.connect(func() -> void: start_chosen.emit(_turn))
	add_child(_start)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	_settings.pressed.connect(settings_chosen.emit)
	add_child(_settings)
	visibility_changed.connect(_on_visibility)


## Out of the tree the page stops listening to the host, as the host's pictures would still call it.
func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


## With nothing focused (a TV with no player) OK does nothing, and a first arrow goes to Settings.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_viewport().gui_get_focus_owner() != null:
		return
	for arrow: StringName in ARROWS:
		if event.is_action_pressed(arrow):
			_settings.grab_focus()
			get_viewport().set_input_as_handled()
			return


## Once, in the tree, after the host was told to start. Start has the focus, greyed or not, so that it never moves;
## where there is no Start nothing has it, as no corner button is to be pressed by a stray OK.
func show_host(host: HostPage, town: TownGate) -> void:
	_host = host
	_town = town
	host.stepped.connect(refresh)
	_lawn.attach(town)
	var hosting := host.problem() == ""
	_problem.text = host.problem()
	_problem.visible = not hosting
	_card.visible = hosting
	_start.visible = hosting and not tv
	_link_focus()
	_on_visibility()
	focus_start()


## Also for coming back to the lobby from a page over it.
func focus_start() -> void:
	if _start.visible:
		_start.grab_focus()


## For coming back from the Settings page.
func focus_settings() -> void:
	_settings.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_lawn.size = get_viewport_rect().size
	_lay_out_card()
	_problem.add_theme_font_size_override("font_size", int(area.size.y * PROBLEM_TEXT))
	_problem.position = Vector2(area.position.x, area.position.y + area.size.y * PROBLEM_TOP)
	_problem.size = Vector2(area.size.x, 0)
	Parts.place(_start, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	_place_corners()


func refresh() -> void:
	if _host == null or not is_visible_in_tree():
		return
	refreshes += 1
	if _host.problem() != "":
		return
	if _code.text != _host.code():
		_code.text = _host.code()
		writes += 1
	_show_number(_host.join_number())
	var party: Party = _host.party_host.party
	# No party yet: the page waits while a question stands before it.
	if party == null:
		return
	_turn = party.turn
	if party.phase == Party.Phase.LOBBY:
		_build_town(party)
	else:
		_seen.forget()
	if tv:
		_show_start(party.anyone_here())
	var off := not Asks.allowed(party, Party.SCREEN, Asks.What.START)
	if _start.disabled != off:
		Parts.set_off(_start, off)
		writes += 1


func _on_visibility() -> void:
	# A town put away, or used by another page, has to be asked for again.
	_seen.forget()
	_lawn.show_over(_host != null and _host.problem() == "" and is_visible_in_tree())
	refresh()


## The toys and name cards are kept clear of the card above them and of Start's place below them, also on a TV before
## Start is there.
func _build_town(party: Party) -> void:
	# The room is not known before the page has its size.
	if not _area.has_area() or not _seen.differs(party, _area, _card.get_rect(), get_viewport_rect().size):
		return
	var high := get_viewport_rect().size.y
	var above := _card.position.y + _card.size.y - high * EMPTY_SKY
	var below := high - Parts.main_rect(_area).position.y
	var lots := TownGate.lots_of(party)
	lot_lists += 1
	_town.welcome(lots, _lawn.revealed)
	_lawn.crown_sky = _free_sky()
	_lawn.ask(lots, above, below, TownGate.sides_of(_area, get_viewport_rect().size.x))


## Where the big crown may hang, best first: between the join card and the toys, else left or right of the card,
## under the corner button there. The town cuts each off above the toys.
func _free_sky() -> Array[Rect2]:
	var card := _card.get_global_rect()
	var high := get_viewport_rect().size.y
	var left := _settings.get_global_rect().end.y
	var right := _back.get_global_rect().end.y
	return [Rect2(card.position.x, card.end.y, card.size.x, high - card.end.y),
		Rect2(_area.position.x, left, card.position.x - _area.position.x, high - left),
		Rect2(card.end.x, right, _area.end.x - card.end.x, high - right)]


## Without a number there is no line, and the card is the smaller one.
func _show_number(number: String) -> void:
	var words := "Number: %s" % number if number != "" else ""
	if _number.text == words:
		return
	_number.text = words
	_number.visible = words != ""
	writes += 1
	_lay_out_card()


## A TV's Start is there only with a phone in. It takes the focus when nothing has it, else the focus stays put.
func _show_start(shown: bool) -> void:
	if _start.visible == shown:
		return
	_start.visible = shown
	writes += 1
	_link_focus()
	if shown and get_viewport().gui_get_focus_owner() == null:
		_start.grab_focus()


func _build_card() -> void:
	_card.name = "JoinCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_join = _line(_card, "Join", "Join on your phone", Style.title_font())
	_type = _line(_card, "Type", "Or type the code:", Style.number_font())
	_code = _line(_card, "Code", "", _code_font)
	_number = _line(_card, "Number", "", Style.number_font())
	_number.visible = false


func _line(on: Control, node_name: String, words: String, font: Font) -> Label:
	var line := Style.label(words, font, 16)
	line.name = node_name
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	on.add_child(line)
	return line


## A page's corner buttons at their outer edges, both narrower.
func _place_corners() -> void:
	var wide := _area.size.x * CORNERS_WIDE
	var right := Parts.corner_rect(_area)
	right = Rect2(right.end.x - wide, right.position.y, wide, right.size.y)
	var left := Parts.left_corner_rect(_area)
	left.size.x = wide
	Parts.place(_back, right, Parts.CORNER_TEXT, _area)
	Parts.place(_settings, left, Parts.CORNER_TEXT, _area)


## The two lines of words at the left, the digits at the right with the join number under them; centered between the
## corner buttons.
func _lay_out_card() -> void:
	# The number can be known before the page has its size.
	if not _area.has_area():
		return
	var high := _area.size.y
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	for words: Label in [_join, _type]:
		words.add_theme_font_size_override("font_size", int(high * WORDS_TEXT))
		Style.fit(words)
	var numbered := _number.text != ""
	var code_px := int(high * CODE_TEXT)
	_code.add_theme_font_size_override("font_size", code_px)
	_code_font.spacing_bottom = -int(_code_font.base_font.get_descent(code_px)) if numbered else 0
	_code.size = _code_font.get_string_size(WIDE_CODE, HORIZONTAL_ALIGNMENT_LEFT, -1, code_px).ceil()
	var column := maxf(_join.size.x, _type.size.x)
	var pad := high * CARD_PAD
	var gap := high * CARD_GAP
	var card_high := high * CARD_HIGH
	if numbered:
		var number_px := int(high * NUMBER_TEXT)
		_number.add_theme_font_size_override("font_size", number_px)
		Style.fit(_number)
		var baseline := _code.size.y + _number.get_theme_font("font").get_ascent(number_px)
		card_high = baseline + high * NUMBER_ROOM
	_card.size = Vector2(pad * 2.0 + column + gap + _code.size.x, card_high)
	var left := _area.get_center().x - _card.size.x / 2.0
	_card.position = Vector2(left, _area.position.y + high * (NUMBERED_CARD_TOP if numbered else CARD_TOP))
	var top := (_card.size.y - _join.size.y - _type.size.y) / 2.0
	_join.position = Vector2(pad + (column - _join.size.x) / 2.0, top)
	_type.position = Vector2(pad + (column - _type.size.x) / 2.0, top + _join.size.y)
	var code_top := 0.0 if numbered else (_card.size.y - _code.size.y) / 2.0
	_code.position = Vector2(pad + column + gap, code_top)
	_number.position.x = _code.position.x + (_code.size.x - _number.size.x) / 2.0
	if numbered:
		_number.position.y = _number_top(high, code_px)


## The top of the number's line that leaves as much clear card above its ink as under it.
func _number_top(high: float, code_px: int) -> float:
	var digits_end := _code.size.y + Ink.box(_code_font, WIDE_CODE, code_px).end.y
	var inner_end := _card.size.y - Parts.edge_px(high)
	var font := _number.get_theme_font("font")
	var px := _number.get_theme_font_size("font_size")
	var ink := Ink.box(font, _number.text, px)
	return roundf((digits_end + inner_end) / 2.0 - ink.get_center().y - font.get_ascent(px))


## Arrows go between Settings and Back, down to Start where there is one, and up from Start to Settings; every other
## edge stops.
func _link_focus() -> void:
	var down: Button = _start if _start.visible else null
	_neighbors(_settings, [_settings, _settings, _back, down if down != null else _settings])
	_neighbors(_back, [_settings, _back, _back, down if down != null else _back])
	_neighbors(_start, [_start, _settings, _start, _start])
	var order: Array[Button] = [_settings, _back]
	if down != null:
		order.append(down)
	for i in order.size():
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[i - 1])


## to: the neighbors to the left, above, to the right and below.
func _neighbors(b: Button, to: Array[Button]) -> void:
	b.focus_neighbor_left = b.get_path_to(to[0])
	b.focus_neighbor_top = b.get_path_to(to[1])
	b.focus_neighbor_right = b.get_path_to(to[2])
	b.focus_neighbor_bottom = b.get_path_to(to[3])
