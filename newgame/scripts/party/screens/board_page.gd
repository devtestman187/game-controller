## The big screen's points between two games: the whole town, standing still, with everyone on their lot and the crown on
## the leaders; over it what comes next and, before the last game, the warning that it counts double; under it "Next
## game". It asks for nothing itself: the shell hears next_chosen and pause. A hidden board is not refreshed, and only
## what changed is written. The town is the one it is shown with; while it builds, plain lawn color lies over it
## (town_backdrop.gd).
extends Control

## With the turn that was on screen.
signal next_chosen(turn: int)
## The corner button, or Back.
signal pause
## The town came onto the screen or left it, so the shell's paper has to make way or come back.
signal town_changed

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const TownBackdrop := preload("res://scripts/party/screens/town_backdrop.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Told := preload("res://scripts/party/party_told.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")

## What the first line says before each game.
const NEXT := "Next: Rally"
const NEXT_PUZZLE := "Next: Shape Race"
## The words stand on a card above the town. Shares of the safe height: its top, the room above and under its words
## and at their sides, and the text sizes.
const CARD_TOP := 0.015
const CARD_PAD_HIGH := 0.008
const CARD_PAD_WIDE := 0.04
const NEXT_TEXT := 0.09
const LAST_TEXT := 0.065

## Set before show_host: whether a finger can press this screen. A TV has no finger.
var finger := false
var refreshes := 0
## Times the page was worked out: only when what it shows changed.
var builds := 0
## Changes made to what is on screen.
var writes := 0
## Whether the town is on the screen behind this page.
var shows_town: bool:
	get:
		return _lawn.shows
var next := Parts.main_button("Next", "Next game")
var corner := Parts.button("PauseBoard", "Pause")
## Set while Pause is over the page: nothing is refreshed until it closes, and then at once.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			refresh()

var _host: HostPage
var _turn := 0
var _shown := ShownParty.new()
var _area := Rect2()
var _lawn := TownBackdrop.new()
var _card := Panel.new()
var _next_line := Parts.line("Next", NEXT)
var _last_line := Parts.line("Last", CardPage.LAST_GAME)


## The players, best place first and in seat order within a place; the places are those the phones are told.
static func by_place(party: Party) -> Array[Player]:
	var players: Array[Player] = party.players.duplicate()
	players.sort_custom(func(a: Player, b: Player) -> bool:
		var first: int = Told.value("place", party, a)
		var second: int = Told.value("place", party, b)
		return a.seat < b.seat if first == second else first < second)
	return players


## What this page keeps free of the town above (x) and below (y) on a screen this high: its card and the corner button,
## and "Next game". `last`: the card also warns of the last game. The moment before this page keeps the same.
static func room_of(area: Rect2, screen_high: float, last: bool) -> Vector2:
	var high := area.size.y
	var font := Style.title_font()
	var card_foot := area.position.y + high * (CARD_TOP + CARD_PAD_HIGH * 2.0)
	card_foot += ceilf(font.get_height(int(high * NEXT_TEXT)))
	if last:
		card_foot += ceilf(font.get_height(int(high * LAST_TEXT)))
	return Vector2(maxf(card_foot, Parts.corner_rect(area).end.y), screen_high - Parts.main_rect(area).position.y)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lawn.changed.connect(town_changed.emit)
	add_child(_lawn)
	_card.name = "NextCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_card.add_child(_next_line)
	_card.add_child(_last_line)
	_last_line.visible = false
	next.pressed.connect(func() -> void: next_chosen.emit(_turn))
	add_child(next)
	for side: String in ["left", "right", "top", "bottom"]:
		next.set("focus_neighbor_" + side, NodePath("."))
	next.focus_next = NodePath(".")
	next.focus_previous = NodePath(".")
	# A finger's button only, so that a key's OK never pauses by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(pause.emit)
	add_child(corner)
	visibility_changed.connect(_on_visibility)


## Once, in the tree and laid out. "Next game" has the focus.
func show_host(host: HostPage, town: TownGate) -> void:
	_host = host
	_lawn.attach(town)
	corner.visible = finger
	host.stepped.connect(refresh)
	_on_visibility()
	next.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_lawn.size = get_viewport_rect().size
	Parts.place(next, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	_lay_out_card()
	# The town is asked again, for the new room.
	_shown = ShownParty.new()
	refresh()


func refresh() -> void:
	if _host == null or covered or not is_visible_in_tree():
		return
	var party: Party = _host.party_host.party
	# The step that leaves the board still reaches the page before the shell closes it.
	if party.phase != Party.Phase.BOARD:
		return
	refreshes += 1
	_turn = party.turn
	if not _shown.changed(party):
		return
	builds += 1
	_show_words(party)
	_build_town(party)


func _on_visibility() -> void:
	_lawn.show_over(_host != null and is_visible_in_tree())
	refresh()


func _show_words(party: Party) -> void:
	var words := NEXT_PUZZLE if party.kind() == Result.Game.SHAPE_RACE else NEXT
	var last := party.games_played == party.length - 1
	if _next_line.text == words and _last_line.visible == last:
		return
	writes += 1
	_next_line.text = words
	_last_line.visible = last
	_lay_out_card()


## The toys, name cards and newest rewards are kept clear of the card and the corner button above them and of "Next
## game" below.
func _build_town(party: Party) -> void:
	var room := room_of(_area, get_viewport_rect().size.y, _last_line.visible)
	_lawn.ask(TownGate.lots_of(party), room.x, room.y, TownGate.sides_of(_area, get_viewport_rect().size.x))


## The card holds its lines and no more, centered on the screen.
func _lay_out_card() -> void:
	# The words can be known before the page has its size.
	if not _area.has_area():
		return
	var high := _area.size.y
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	var lines: Array[Label] = [_next_line]
	if _last_line.visible:
		lines.append(_last_line)
	_next_line.add_theme_font_size_override("font_size", int(high * NEXT_TEXT))
	_last_line.add_theme_font_size_override("font_size", int(high * LAST_TEXT))
	var wide := 0.0
	for line in lines:
		Style.fit(line)
		wide = maxf(wide, line.size.x)
	var down := high * CARD_PAD_HIGH
	for line in lines:
		line.position = Vector2(high * CARD_PAD_WIDE, down)
		line.size.x = wide
		down += line.size.y
	_card.size = Vector2(wide + high * CARD_PAD_WIDE * 2.0, down + high * CARD_PAD_HIGH)
	_card.position = Vector2(_area.get_center().x - _card.size.x / 2.0, _area.position.y + high * CARD_TOP)


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null
