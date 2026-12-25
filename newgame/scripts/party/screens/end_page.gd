## The big screen's end of a party: who won it, the players by place with a crown on each champion, "Play again" and, in
## the corner, "New party". Who is a champion is the party's rule, as the phones are told. It asks for nothing itself:
## the shell hears again_chosen and fresh_chosen. A hidden page is not refreshed, and only what changed is written.
extends Control

## With the turn that was on screen.
signal again_chosen(turn: int)
signal fresh_chosen(turn: int)

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Board := preload("res://scripts/party/screens/board_page.gd")
const PlayerRow := preload("res://scripts/party/screens/player_row.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")

const WINS := "%s wins the party!"
const TIE := "It's a tie!"
## The title stands at the top, centered clear of the corner button, so that the row has the height for the crowns.
## Shares of the safe height, and of the safe width.
const TITLE_TOP := 0.02
const TITLE_TEXT := 0.075
const TITLE_WIDE := 0.54

var refreshes := 0
## Times the title and the row were worked out: only when what they show changed.
var builds := 0
## Changes made to what is on screen.
var writes: int:
	get:
		return _writes + _row.writes
var again := Parts.main_button("Again", "Play again")
var new_party := Parts.button("NewParty", "New party")

var _writes := 0
var _host: HostPage
var _turn := 0
var _shown := ShownParty.new()
var _area := Rect2()
var _title := Parts.line("Title", "")
var _row := PlayerRow.new(true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.name = "Row"
	add_child(_title)
	add_child(_row)
	again.pressed.connect(func() -> void: again_chosen.emit(_turn))
	add_child(again)
	new_party.pressed.connect(func() -> void: fresh_chosen.emit(_turn))
	add_child(new_party)
	visibility_changed.connect(refresh)


## Once, in the tree and laid out. "Play again" has the focus, greyed or not; only an arrow reaches "New party".
func show_host(host: HostPage) -> void:
	_host = host
	_link_focus()
	host.stepped.connect(refresh)
	refresh()
	again.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_place_title(_title.text)
	_row.lay_out(Parts.end_rect(area), area)
	Parts.place(again, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(new_party, Parts.corner_rect(area), Parts.CORNER_TEXT, area)


func refresh() -> void:
	if _host == null or not is_visible_in_tree():
		return
	var party: Party = _host.party_host.party
	# The step that leaves the end still reaches the page before the shell closes it.
	if party.phase != Party.Phase.END:
		return
	refreshes += 1
	_turn = party.turn
	if not _shown.changed(party):
		return
	builds += 1
	var champions := party.champions()
	_show_title(party, champions)
	var places: Array[RowPlayer] = []
	for player in Board.by_place(party):
		var mark := RowPlayer.Mark.CROWN if champions.has(player.number) else RowPlayer.Mark.POINTS
		var one := RowPlayer.new(player.seat, player.name, mark)
		one.points = player.points
		one.away = not player.here
		one.look = player.look
		places.append(one)
	_row.show_players(places, false)
	var off := not Asks.allowed(party, Party.SCREEN, Asks.What.AGAIN)
	if again.disabled != off:
		Parts.set_off(again, off)
		_writes += 1


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


## No title for a party that everybody has left.
func _show_title(party: Party, champions: Array[int]) -> void:
	var words := TIE if champions.size() > 1 else ""
	if champions.size() == 1:
		words = WINS % party.player(champions[0]).name
	if _title.text == words:
		return
	# The size first, so that longer words never widen the label.
	_place_title(words)
	_title.text = words
	_writes += 1


## As large as these words fit on one line between the corner button and its mirror place.
func _place_title(words: String) -> void:
	var wide := _area.size.x * TITLE_WIDE
	var px := mini(int(_area.size.y * TITLE_TEXT), Parts.name_px(words, wide))
	Parts.place_line(_title, _area, TITLE_TOP, px, TITLE_WIDE)


## Up and down go between the two buttons; every other edge stops.
func _link_focus() -> void:
	for b: Button in [again, new_party]:
		var own := b.get_path_to(b)
		b.focus_neighbor_left = own
		b.focus_neighbor_right = own
		b.focus_neighbor_top = b.get_path_to(new_party)
		b.focus_neighbor_bottom = b.get_path_to(again)
		var other: Button = again if b == new_party else new_party
		b.focus_next = b.get_path_to(other)
		b.focus_previous = b.get_path_to(other)
