## A game's results over the standing race picture: who won (no line when a computer car did), the drivers in the
## order of their places with what each gained, and "Next game" ("Continue" after the last one). Teams have their halves
## (results_sides.gd) in place of the order. Who has which place is party_told's rule, so the big screen and the phones
## agree. It asks for nothing itself: the shell hears next_chosen.
extends Control

## With the turn that was on screen.
signal next_chosen(turn: int)

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Row := preload("res://scripts/party/screens/results_row.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Told := preload("res://scripts/party/party_told.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const PartyNames := preload("res://scripts/party/party_names.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Limits := preload("res://scripts/limits.gd")
const Words := preload("res://scripts/race/race_words.gd")
const Sides := preload("res://scripts/party/screens/results_sides.gd")
const PageAhead := preload("res://scripts/party/screens/page_ahead.gd")
const StarNumber := preload("res://scripts/party/screens/star_number.gd")

const WINS := "%s wins!"
## A rally has four cars at most.
const ROWS := Limits.RACE_CARS
## The card: its width as a share of the safe width, and as shares of the safe height the least room over it, its gap to
## the button, the title's height and text, and the room inside its frame.
const CARD_WIDE := 0.62
## And with two halves, which share it.
const SIDES_WIDE := 0.9
const CARD_TOP := 0.02
const CARD_ABOVE_MAIN := 0.02
const TITLE_HIGH := 0.11
const TITLE_TEXT := 0.075
const PAD := 0.015

## Changes made to what is on screen.
var writes: int:
	get:
		return _rows.reduce(func(sum: int, row: Row) -> int: return sum + row.writes, _writes + _sides.writes)
## Times the rows were worked out: only when what they show changed.
var builds := 0
var next := Parts.main_button("Next", Parts.onward_words(false))
## Set while Pause is over the page: nothing is refreshed until it closes, and then at once.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			if covered:
				for row in _rows:
					row.settle()
				_sides.settle()
			refresh()

var _writes := 0
var _host: HostPage
var _turn := 0
var _shown := ShownParty.new()
var _card := Panel.new()
var _title: Label
var _rows: Array[Row] = []
var _sides := Sides.new()
## Each car's face, by car id, painted once.
var _faces: Dictionary[String, Texture2D] = {}
var _area := Rect2()
## The least y the card may start at.
var _top := 0.0
## Rows with somebody in them; the card is as high as these.
var _filled := 0


## Queues what these results' first picture would otherwise make: the players' heads, then the words.
static func ahead(into: PageAhead, party: Party, safe: Rect2, under: float) -> void:
	for player in party.players:
		into.add_head(player.look, false, 1)
	into.add_later(ahead_texts.bind(party, safe, under))


## The words these results will show after the party's next game, in their sizes on this safe area; `under` as in
## lay_out. None before the party has its games. The names are the party's, the numbers any digits.
static func ahead_texts(party: Party, safe: Rect2, under: float) -> Array[PageAhead.Text]:
	if party.kinds.is_empty():
		return []
	var high := safe.size.y
	var title := Style.title_font()
	var number := Style.number_font()
	var halves := party.players.size() > 1 and Kinds.row(party.kind()).teams
	var row := _side_row(safe, under) if halves else _place_row(safe, under)
	var names := Row.name_px(row, high, not halves)
	# A gain of one figure, which a game gives: its column may hold it smaller than the row does.
	var gain := mini(Row.gain_px(row, high), StarNumber.px_within(Row.gain_wide(row, not halves), "+0"))
	var headline := Sides.words_of_all() if halves else WINS % ""
	var out: Array[PageAhead.Text] = [
		PageAhead.Text.new(title, _title_px(safe), headline),
		PageAhead.Text.new(number, gain, "+0123456789"),
		PageAhead.Text.new(title, int(high * Parts.MAIN_TEXT), Parts.NEXT_GAME + Parts.GO_ON)]
	if halves:
		out.append(PageAhead.Text.new(title, int(high * Sides.WORD_TEXT), "".join(Sides.SIDE_WORDS)))
		out.append(PageAhead.Text.new(title, int(high * Sides.COUNT_TEXT), "0123456789/"))
	else:
		out.append(PageAhead.Text.new(title, int(high * Row.TEXT), "1st2nd3rd4th"))
	for player in party.players:
		out.append(PageAhead.Text.new(title, names, player.name))
		if not halves:
			out.append(PageAhead.Text.new(title, _title_px(safe), player.name))
	return out


# The longest winner of wide letters has to fit inside the card.
static func _title_px(safe: Rect2) -> int:
	var high := safe.size.y
	var longest := WINS % "W".repeat(PartyNames.MAX_CHARS)
	return mini(int(high * TITLE_TEXT), Parts.name_px(longest, safe.size.x * CARD_WIDE - high * PAD * 2.0))


# The height the card has, between "Pause" or the area's top and the button.
static func _room(safe: Rect2, under: float) -> float:
	var high := safe.size.y
	var top := maxf(safe.position.y, under) + high * CARD_TOP
	return Parts.main_rect(safe).position.y - high * CARD_ABOVE_MAIN - top


static func _place_row(safe: Rect2, under: float) -> Vector2:
	var high := safe.size.y
	var pad := high * PAD
	var wide := safe.size.x * CARD_WIDE - pad * 4.0
	return Vector2(wide, (_room(safe, under) - pad * 2.0 - high * TITLE_HIGH) / ROWS)


static func _side_half(safe: Rect2) -> float:
	return (safe.size.x * SIDES_WIDE - safe.size.y * PAD * 3.0) / 2.0


static func _side_row(safe: Rect2, under: float) -> Vector2:
	var high := safe.size.y
	var room := _room(safe, under) - (high * PAD + high * TITLE_HIGH) - high * PAD
	return Sides.row_size(_side_half(safe), room, high, 0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.name = "ResultCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_title = Style.label("", Style.title_font(), 16)
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_title)
	for i in ROWS:
		_rows.append(Row.new(str(i)))
		_card.add_child(_rows[i])
	_card.add_child(_sides)
	next.pressed.connect(func() -> void: next_chosen.emit(_turn))
	add_child(next)
	for side: String in ["left", "right", "top", "bottom"]:
		next.set("focus_neighbor_" + side, NodePath("."))
	next.focus_next = NodePath(".")
	next.focus_previous = NodePath(".")


## Once, in the tree and laid out, over a game that is judged. "Next game" has the focus.
func show_host(host: HostPage) -> void:
	_host = host
	# A Shape Race has no race session, and so no cars.
	var session := host.party_host.race.session
	if session != null:
		var ids: Array[String] = []
		ids.assign(session.sim.cars.keys())
		for look in Cars.looks_for(ids, session.players):
			_faces[look.id] = Heads.for_look(look)
	host.stepped.connect(refresh)
	refresh()
	next.grab_focus()


## `under` is the foot of the finger's "Pause" over the race, which the card stays below; 0 where there is none.
func lay_out(area: Rect2, under: float) -> void:
	if area == _area:
		return
	_area = area
	var high := area.size.y
	Parts.place(next, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	_top = maxf(area.position.y, under) + high * CARD_TOP
	var wide := area.size.x * CARD_WIDE
	_card.size.x = wide
	_card.position.x = area.get_center().x - wide / 2.0
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	var pad := high * PAD
	_title.add_theme_font_size_override("font_size", _title_px(area))
	_title.position = Vector2(pad, pad)
	_title.size = Vector2(wide - pad * 2.0, high * TITLE_HIGH)
	_lay_rows()


# Two halves share a wider card; one team's half stands alone, on a card as wide as it.
func _lay_sides() -> void:
	var high := _area.size.y
	var pad := high * PAD
	var room := next.position.y - high * CARD_ABOVE_MAIN - _top
	var below := pad if _title.text == "" else pad + high * TITLE_HIGH
	var used := _sides.lay_out(_side_half(_area), room - below - pad, high)
	_card.size = Vector2(used.x + pad * 2.0, below + used.y + pad)
	_card.position = Vector2(_area.get_center().x - _card.size.x / 2.0, _top + (room - _card.size.y) / 2.0)
	_sides.position = Vector2(pad, below)
	_title.size.x = used.x


func refresh() -> void:
	if _host == null or covered or not is_visible_in_tree():
		return
	var party: Party = _host.party_host.party
	# The step that leaves the results still reaches the page before the shell closes it.
	if party.phase != Party.Phase.RESULTS:
		return
	var result := party.last_result
	if result.kind == Result.Game.RALLY and _host.party_host.race.session == null:
		return
	_turn = party.turn
	if not _shown.changed(party):
		return
	builds += 1
	_show_onward(party.games_played >= party.length)
	if result.teams != Result.Teams.NONE:
		_show_title(Sides.title_of(result))
		_sides.show_result(result, party)
		_lay_rows()
		return
	if not Kinds.has_places(result.kind):
		_show_puzzle(result, party)
		return
	var placed := Told.finisher_indexes(result)
	var winner: Player = party.player(result.places[placed[0]]) if not placed.is_empty() else null
	_show_title("" if winner == null else WINS % winner.name)
	var cars := _cars_of(result.places)
	var row := 0
	for index in placed:
		_show_row(row, Words.ordinal(row + 1), result.places[index], cars[index], party)
		row += 1
	# Who was away has no place and stands after those who have one.
	for index in result.places.size():
		if not placed.has(index):
			_show_row(row, "", result.places[index], cars[index], party)
			row += 1
	_fill(row)


## One player on a puzzle: nobody wins or has a place when it was not finished.
func _show_puzzle(result: Result, party: Party) -> void:
	var number: int = result.places[0]
	var player: Player = party.player(number)
	_show_title(WINS % player.name if result.finished else "")
	# No car: the head alone, filed under the empty car id.
	_faces[""] = Heads.for_look(player.look)
	_show_row(0, Words.ordinal(1) if result.finished else "", number, "", party)
	_fill(1)


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


## The car of each entry of the places: a player's own, and for each computer the next computer car in race order.
func _cars_of(places: Array[int]) -> Array[String]:
	var race := _host.party_host.race
	var computers: Array[String] = race.session.places()
	for number in places:
		if number != Player.COMPUTER:
			computers.erase(race.car_of(number))
	var out: Array[String] = []
	for number in places:
		out.append(computers.pop_front() if number == Player.COMPUTER else race.car_of(number))
	return out


func _show_row(at: int, place: String, number: int, car: String, party: Party) -> void:
	var player: Player = party.player(number)
	var gain := "+%d" % party.gains[number] if party.gains.has(number) else ""
	_rows[at].show_row(place, _faces.get(car), "" if player == null else player.name, gain)


func _fill(count: int) -> void:
	_filled = count
	_lay_rows()


## A row is one of four under a headline in all the room, however many there are, so that text and faces keep their
## size. The card is as high as its rows, and the headline where there is one, in the middle of that room.
func _lay_rows() -> void:
	if _sides.visible:
		_lay_sides()
		return
	var high := _area.size.y
	var pad := high * PAD
	var room := next.position.y - high * CARD_ABOVE_MAIN - _top
	var row := Vector2(_card.size.x - pad * 4.0, (room - pad * 2.0 - high * TITLE_HIGH) / ROWS)
	var below := pad if _title.text == "" else pad + high * TITLE_HIGH
	_card.size.y = below + row.y * _filled + pad
	_card.position.y = _top + (room - _card.size.y) / 2.0
	for i in ROWS:
		_rows[i].position = Vector2(pad * 2.0, below + row.y * i)
		_rows[i].lay_out(row, high)


func _show_onward(last: bool) -> void:
	var words := Parts.onward_words(last)
	if next.text != words:
		next.text = words
		_writes += 1


func _show_title(words: String) -> void:
	if _title.text == words:
		return
	_title.text = words
	_title.visible = words != ""
	_writes += 1
