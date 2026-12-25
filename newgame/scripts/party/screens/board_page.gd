## The big screen's points between two games: what comes next, the players by place with their points, "Next game" and,
## before the last game, the warning that it counts double. It asks for nothing itself: the shell hears next_chosen and
## pause. A hidden board is not refreshed, and only what changed is written.
extends Control

## With the turn that was on screen.
signal next_chosen(turn: int)
## The corner button, or Back.
signal pause

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const PlayerRow := preload("res://scripts/party/screens/player_row.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Told := preload("res://scripts/party/party_told.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")

## What the first line says before each game.
const NEXT := "Next: Rally"
const NEXT_PUZZLE := "Next: Shape Race"
## Tops and text sizes as shares of the safe height.
const NEXT_TOP := 0.02
const NEXT_TEXT := 0.1
const LAST_TOP := 0.17
const LAST_TEXT := 0.07
## The first line's share of the safe width: centered, it stays clear of the corner button.
const NEXT_WIDE := 0.52

## Set before show_host: whether a finger can press this screen. A TV has no finger.
var finger := false
var refreshes := 0
## Times the row was worked out: only when what it shows changed.
var builds := 0
## Changes made to what is on screen.
var writes: int:
	get:
		return _writes + _row.writes
var next := Parts.main_button("Next", "Next game")
var corner := Parts.button("PauseBoard", "Pause")
## Set while Pause is over the page: nothing is refreshed until it closes, and then at once.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			refresh()

var _writes := 0
var _host: HostPage
var _turn := 0
var _shown := ShownParty.new()
var _area := Rect2()
var _next_line := Parts.line("Next", NEXT)
var _last_line := Parts.line("Last", CardPage.LAST_GAME)
var _row := PlayerRow.new()


## The players, best place first and in seat order within a place; the places are those the phones are told.
static func by_place(party: Party) -> Array[Player]:
	var players: Array[Player] = party.players.duplicate()
	players.sort_custom(func(a: Player, b: Player) -> bool:
		var first: int = Told.value("place", party, a)
		var second: int = Told.value("place", party, b)
		return a.seat < b.seat if first == second else first < second)
	return players


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.name = "Row"
	for node: Control in [_next_line, _last_line, _row]:
		add_child(node)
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
	visibility_changed.connect(refresh)


## Once, in the tree and laid out. "Next game" has the focus.
func show_host(host: HostPage) -> void:
	_host = host
	corner.visible = finger
	host.stepped.connect(refresh)
	refresh()
	next.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	var high := area.size.y
	Parts.place_line(_next_line, area, NEXT_TOP, int(high * NEXT_TEXT), NEXT_WIDE)
	Parts.place_line(_last_line, area, LAST_TOP, int(high * LAST_TEXT))
	_row.lay_out(Parts.players_rect(area), area)
	Parts.place(next, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)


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
	var words := NEXT_PUZZLE if party.kind() == Result.Game.SHAPE_RACE else NEXT
	if _next_line.text != words:
		_next_line.text = words
		_writes += 1
	var last := party.games_played == party.length - 1
	if _last_line.visible != last:
		_last_line.visible = last
		_writes += 1
	var places: Array[RowPlayer] = []
	for player in by_place(party):
		var one := RowPlayer.new(player.seat, player.name, RowPlayer.Mark.POINTS)
		one.points = player.points
		one.away = not player.here
		one.look = player.look
		places.append(one)
	_row.show_players(places, false)


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null
