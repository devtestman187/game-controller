## The big screen's lobby: the card that says how to join, the row of players and Start; or, when this device cannot
## host, why. Back is in the corner. It shows what the host's party says and asks for nothing itself: the shell hears
## start_chosen and back_chosen. A hidden lobby is not refreshed, and only what changed is written.
extends Control

## With the turn that was on screen.
signal start_chosen(turn: int)
signal back_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Ink := preload("res://scripts/ink.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const PlayerRow := preload("res://scripts/party/screens/player_row.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Asks := preload("res://scripts/party/party_asks.gd")

## The join card stands above the row, since four places of long names need the whole width. Shares of the safe height:
## its top and height, the room at its sides, the gap between the words and the digits, and the text sizes. The digits
## are read from a sofa.
const CARD_TOP := 0.015
const CARD_HIGH := 0.23
const CARD_PAD := 0.03
const CARD_GAP := 0.05
const WORDS_TEXT := 0.055
const CODE_TEXT := 0.18
## The join number under the digits, in small print. With it the card starts higher, and the code's line ends at the
## digits' baseline (no digit hangs below it), so that the card still ends above the row of players. Under the digits'
## baseline the card is this share higher than the number's own line reaches, and the number's ink stands in the middle
## of the room between the digits' ink and the card's frame.
const NUMBER_TEXT := 0.04
const NUMBERED_CARD_TOP := 0.008
const NUMBER_ROOM := 0.045
## The gap the card keeps to the corner button, as a share of the safe width.
const CARD_CLEAR := 0.02
## The card is sized for four of a wide digit, so it does not move with the code.
const WIDE_CODE := "8888"
## Why there is no hosting: its top and text size, as shares of the safe height.
const PROBLEM_TOP := 0.4
const PROBLEM_TEXT := 0.07

## Set before show_host on a TV, where Start is hidden until a phone is in.
var tv := false
var refreshes := 0
## Changes made to what is on screen.
var writes: int:
	get:
		return _writes + _row.writes

var _writes := 0
var _host: HostPage
var _turn := 0
var _area := Rect2()
var _card := Panel.new()
var _join: Label
var _type: Label
var _code: Label
## The title font, the code's own copy, as the card changes how high its line is.
var _code_font: FontVariation = Style.title_font()
var _number: Label
var _problem: Label
var _row := PlayerRow.new()
var _start := Parts.main_button("Start", "Start")
var _back := Parts.button("Back", "Back")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_card()
	_row.name = "Row"
	add_child(_row)
	_problem = _line(self, "Problem", "", Style.number_font())
	_problem.visible = false
	Parts.set_off(_start, true)
	_start.pressed.connect(func() -> void: start_chosen.emit(_turn))
	add_child(_start)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	visibility_changed.connect(refresh)


## Out of the tree the page stops listening to the host, as the host's pictures would still call it.
func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


## Once, in the tree, after the host was told to start. Start has the focus, greyed or not, so that it never moves;
## where there is no Start nothing has it, as Back is not to be pressed by a stray OK.
func show_host(host: HostPage) -> void:
	_host = host
	host.stepped.connect(refresh)
	var hosting := host.problem() == ""
	_problem.text = host.problem()
	_problem.visible = not hosting
	for node: Control in [_card, _row]:
		node.visible = hosting
	_start.visible = hosting and not tv
	_link_focus()
	refresh()
	focus_start()


## Also for coming back to the lobby from a page over it.
func focus_start() -> void:
	if _start.visible:
		_start.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_row.lay_out(Parts.players_rect(area), area)
	_lay_out_card()
	_problem.add_theme_font_size_override("font_size", int(area.size.y * PROBLEM_TEXT))
	_problem.position = Vector2(area.position.x, area.position.y + area.size.y * PROBLEM_TOP)
	_problem.size = Vector2(area.size.x, 0)
	Parts.place(_start, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(_back, Parts.corner_rect(area), Parts.CORNER_TEXT, area)


func refresh() -> void:
	if _host == null or not is_visible_in_tree():
		return
	refreshes += 1
	if _host.problem() != "":
		return
	if _code.text != _host.code():
		_code.text = _host.code()
		_writes += 1
	_show_number(_host.join_number())
	var party: Party = _host.party_host.party
	# No party yet: the page waits while a question stands before it.
	if party == null:
		return
	_turn = party.turn
	_row.show_players(_in_seat_order(party), true)
	if tv:
		_show_start(party.anyone_here())
	var off := not Asks.allowed(party, Party.SCREEN, Asks.What.START)
	if _start.disabled != off:
		Parts.set_off(_start, off)
		_writes += 1


## Without a number there is no line, and the card is the smaller one.
func _show_number(number: String) -> void:
	var words := "Number: %s" % number if number != "" else ""
	if _number.text == words:
		return
	_number.text = words
	_number.visible = words != ""
	_writes += 1
	_lay_out_card()


## A TV's Start is there only with a phone in. It takes the focus when nothing has it, else the focus stays put.
func _show_start(shown: bool) -> void:
	if _start.visible == shown:
		return
	_start.visible = shown
	_writes += 1
	_link_focus()
	if shown and get_viewport().gui_get_focus_owner() == null:
		_start.grab_focus()


func _in_seat_order(party: Party) -> Array[RowPlayer]:
	var players: Array[Player] = party.players.duplicate()
	players.sort_custom(func(a: Player, b: Player) -> bool: return a.seat < b.seat)
	var out: Array[RowPlayer] = []
	for p in players:
		var shown := RowPlayer.new(p.seat, p.name, RowPlayer.Mark.READY if p.ready else RowPlayer.Mark.NONE)
		shown.away = not p.here
		shown.look = p.look
		out.append(shown)
	return out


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


## The two lines of words at the left, the digits at the right with the join number under them; centered on the screen
## unless that would reach the corner button.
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
	var clear := Parts.corner_rect(_area).position.x - _area.size.x * CARD_CLEAR
	var left := minf(_area.get_center().x - _card.size.x / 2.0, clear - _card.size.x)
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


## Arrows go between Start and Back; every other edge stops. Where there is no Start, Back keeps the focus.
func _link_focus() -> void:
	var under: Button = _start if _start.visible else _back
	for b: Button in [_start, _back]:
		var own := b.get_path_to(b)
		b.focus_neighbor_left = own
		b.focus_neighbor_right = own
		b.focus_neighbor_top = b.get_path_to(_back)
		b.focus_neighbor_bottom = b.get_path_to(under)
		var other: Button = under if b == _back else _back
		b.focus_next = b.get_path_to(other)
		b.focus_previous = b.get_path_to(other)
