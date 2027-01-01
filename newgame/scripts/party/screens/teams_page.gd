## The big screen's page where the sides are picked: "Pick a side!" over the two boards of a Shape Race, each
## player's head on the board of their side, and Start under them. It reads the party and never changes it: the shell
## hears start_chosen and pause. A hidden or covered page is not refreshed, and only what changed is written.
extends Control

## With the turn that was on screen.
signal start_chosen(turn: int)
## The corner button, or Back.
signal pause

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")
const Board := preload("res://scripts/party/screens/team_board.gd")
const Head := preload("res://scripts/party/screens/team_head.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Limits := preload("res://scripts/limits.gd")
const PageAhead := preload("res://scripts/party/screens/page_ahead.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")
const Teams := preload("res://scripts/party/party_teams.gd")
const Sides := preload("res://scripts/party/screens/team_sides.gd")

const WORDS := "Pick a side!"
## Around the boards is the sky blue of the Shape Race's picture.
const BACKGROUND := Color("#cfe8f7")
## Shares of the safe area: the title's top and text, the boards' top, the room over Start, at the sides and between
## the boards.
const TITLE_TOP := 0.02
const TITLE_TEXT := 0.09
## The title's width, which leaves the corner button free.
const TITLE_WIDE := 0.5
const BOARDS_TOP := 0.155
const BOARDS_OVER_START := 0.02
const SIDE_MARGIN := 0.025
const BETWEEN := 0.03
## The names' one size, a share of the safe height; smaller where the widest name would not fit.
const NAME_TEXT := 0.048
## Heads that stand beside each other on a board.
const BESIDE := 2
## A head's room is this share of the safe height with one row of heads on a board; with two, half the surface.
const ONE_ROW_HIGH := 0.3

## Set before show_host: whether a finger can press this screen. A TV has no finger.
var finger := false
## Changes made to what is on screen.
var writes := 0
var start := Parts.main_button("Start", "Start")
var corner := Parts.button("PauseTeams", "Pause")
## Set while Pause is over the page: nothing is refreshed until it closes, and then at once.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			refresh()

var _host: HostPage
var _turn := 0
var _area := Rect2()
var _background := ColorRect.new()
var _title := Parts.line("Title", WORDS)
var _boards: Array[Board] = [Board.new("Left", Sides.WORDS[0]), Board.new("Right", Sides.WORDS[1])]
## One head for each seat, made once.
var _heads: Array[Head] = []
## The side of each seat's head; NO_SIDE for a seat nobody has.
var _sides := PackedInt32Array()
var _fresh := Fresh.new()
## What the card after this page is made of, made while it stands.
var _pages := PageAhead.new()


## Whether one of this party's games has two sides to pick from: then this page may come.
static func may_come(party: Party) -> bool:
	return party.players.size() > 1 and party.kinds.any(func(id: int) -> bool: return Kinds.row(id).teams)


## The words this page will show for this party, in their sizes on this safe area.
static func ahead_texts(party: Party, safe: Rect2) -> Array[PageAhead.Text]:
	var high := safe.size.y
	var font := Style.title_font()
	var out: Array[PageAhead.Text] = [
		PageAhead.Text.new(font, int(high * TITLE_TEXT), WORDS),
		PageAhead.Text.new(font, int(high * Board.WORD_TEXT), " ".join(Sides.WORDS)),
		PageAhead.Text.new(font, int(high * Parts.MAIN_TEXT), "Start"),
		PageAhead.Text.new(font, int(high * Parts.CORNER_TEXT), "Pause")]
	var wide := safe.size.x * (1.0 - 2.0 * SIDE_MARGIN - BETWEEN) / 2.0
	var slot := (wide - high * Board.FRAME * 2.0) / BESIDE
	var px := mini(int(high * NAME_TEXT), Parts.name_px(Parts.widest_name(), slot))
	for player in party.players:
		out.append(PageAhead.Text.new(font, px, player.name))
	return out


## Queues what this page's first picture would otherwise make: every player's large head, then its words.
static func ahead(into: PageAhead, party: Party, safe: Rect2) -> void:
	if not may_come(party):
		return
	for player in party.players:
		into.add_head(player.look, not player.here, Head.TIMES)
	into.add_later(ahead_texts.bind(party, safe))


func _init() -> void:
	name = "TeamsPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.color = BACKGROUND
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)
	add_child(_title)
	for board in _boards:
		add_child(board)
	for i in Limits.SEATS:
		_heads.append(Head.new(i + 1))
		add_child(_heads[i])
	_sides.resize(Limits.SEATS)
	_sides.fill(Teams.NO_SIDE)
	start.pressed.connect(_on_start)
	add_child(start)
	for side: String in ["left", "right", "top", "bottom"]:
		start.set("focus_neighbor_" + side, NodePath("."))
	start.focus_next = NodePath(".")
	start.focus_previous = NodePath(".")
	# A finger's button only, so that a key's OK never pauses by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(pause.emit)
	add_child(corner)
	visibility_changed.connect(_on_visibility)


## Once, in the tree and laid out. Start has the focus.
func show_host(host: HostPage) -> void:
	_host = host
	corner.visible = finger
	_pages.add_later(CardPage.ahead_texts.bind(host.party_host.party, _area))
	host.stepped.connect(_on_stepped)
	_on_visibility()
	start.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	var high := area.size.y
	_background.size = get_viewport_rect().size
	Parts.place_line(_title, area, TITLE_TOP, int(high * TITLE_TEXT), TITLE_WIDE)
	Parts.place(start, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	var top := area.position.y + high * BOARDS_TOP
	var tall := start.position.y - high * BOARDS_OVER_START - top
	var wide := area.size.x * (1.0 - 2.0 * SIDE_MARGIN - BETWEEN) / 2.0
	for side in _boards.size():
		var left := area.position.x + area.size.x * SIDE_MARGIN + side * (wide + area.size.x * BETWEEN)
		_boards[side].lay_out(Rect2(left, top, wide, tall), high)
	_arrange(true)
	refresh()


func refresh() -> void:
	if _host == null or covered or not is_visible_in_tree():
		return
	var party: Party = _host.party_host.party
	_turn = party.turn
	if _read(party):
		writes += 1
		_arrange(false)


## Tells each head its player and side; true when anything changed.
func _read(party: Party) -> bool:
	var sides := party.sides
	var changed := false
	var taken := 0
	for i in party.players.size():
		var player: Player = party.players[i]
		var at := player.seat - 1
		var side := sides[i] if i < sides.size() else Teams.LEFT
		taken |= 1 << at
		changed = _heads[at].show_player(player) or changed
		if _sides[at] != side:
			_sides[at] = side
			changed = true
	for at in _heads.size():
		if taken & (1 << at) == 0 and _sides[at] != Teams.NO_SIDE:
			_sides[at] = Teams.NO_SIDE
			_heads[at].leave()
			changed = true
	return changed


## Each board's heads in seat order, up to two beside each other, the rows in the middle of the surface; `at_once`
## where the page itself changed and no player moved.
func _arrange(at_once: bool) -> void:
	if not _area.has_area():
		return
	var high := _area.size.y
	var most := maxi(_sides.count(Teams.LEFT), _sides.count(Teams.RIGHT))
	var surface := _boards[Teams.LEFT].surface()
	var rows := ceili(most / float(BESIDE))
	var slot := Vector2(surface.size.x / BESIDE, high * ONE_ROW_HIGH if rows < 2 else surface.size.y / rows)
	var px := mini(int(high * NAME_TEXT), Parts.name_px(Parts.widest_name(), slot.x))
	for side in _boards.size():
		var seats := _seats_of(side)
		var room := _boards[side].surface()
		room.position += _boards[side].position
		var block := ceili(seats.size() / float(BESIDE)) * slot.y
		for i in seats.size():
			var row := floori(i / float(BESIDE))
			var beside := mini(BESIDE, seats.size() - row * BESIDE)
			var x := room.get_center().x - beside * slot.x / 2.0 + (i % BESIDE) * slot.x
			var y := room.get_center().y - block / 2.0 + row * slot.y
			_heads[seats[i]].size_to(slot, px, high)
			_heads[seats[i]].stand(Vector2(x, y).round(), side, high, at_once)


func _seats_of(side: int) -> Array[int]:
	var seats: Array[int] = []
	for at in _sides.size():
		if _sides[at] == side:
			seats.append(at)
	return seats


func _on_start() -> void:
	if not _fresh.press():
		start_chosen.emit(_turn)


func _on_stepped() -> void:
	# The step that closed this page still reaches it.
	if _host == null:
		return
	_fresh.step(_host.passed_s)
	for head in _heads:
		head.advance(_host.passed_s)
	refresh()
	if not covered:
		_pages.step()


## A page that comes up, or comes back, takes no press for a moment.
func _on_visibility() -> void:
	_fresh.see(self if _host != null and is_visible_in_tree() else null)
	refresh()


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(_on_stepped)
		_host = null
