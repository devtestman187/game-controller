## The big screen's end of a party: the whole town with the champions large on the street; over it who won, under it
## "Play again" and, in the corner, "New party". Who is a champion is the party's rule, as the phones are told. It asks
## for nothing itself: the shell hears again_chosen and fresh_chosen. A hidden page is not refreshed, and only what
## changed is written. The town is the one it is shown with; while it builds, plain lawn color lies over it
## (town_backdrop.gd).
extends "res://scripts/party/screens/hosted_page.gd"

## With the turn that was on screen.
signal again_chosen(turn: int)
signal fresh_chosen(turn: int)
## The town came onto the screen or left it, so the shell's paper has to make way or come back.
signal town_changed

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const TownBackdrop := preload("res://scripts/party/screens/town_backdrop.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const HouseEnd := preload("res://scripts/house/house_end.gd")
const HouseEndShow := preload("res://scripts/house/house_end_show.gd")
const HouseSizes := preload("res://scripts/house/house_sizes.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")

const WINS := "%s wins the party!"
const TIE := "It's a tie!"
const GREAT := "Great tower!"
## Over the one tower, or the height its crown hangs at, the camera holds this much for the crown itself (town units).
const CROWN_ROOM := 5.0
## The title stands on a card at the top, centered clear of the corner button, and ends above the champions' crowns.
## Shares of the safe height: the card's top, the room above and under the words and at their sides, and the text.
## The card's width is at most a share of the safe width.
const CARD_TOP := 0.01
const CARD_PAD_HIGH := 0.004
const CARD_PAD_WIDE := 0.04
const TITLE_TEXT := 0.07
const TITLE_WIDE := 0.54

var refreshes := 0
## Times the page was worked out: only when what it shows changed.
var builds := 0
## Changes made to what is on screen.
var writes := 0
## Whether the town is on the screen behind this page.
var shows_town: bool:
	get:
		return _lawn.shows
## Whether the crown's way is over, winner or not.
var sat: bool:
	get:
		return _sat
## Whether a crown sits on a winner's toy, and whether the fireworks are up behind the houses.
var crown_seen: bool:
	get:
		return _show != null and _show.crown_seen
var fireworks_seen: bool:
	get:
		return _show != null and _show.fireworks_seen
var fireworks_s: float:
	get:
		return 0.0 if _show == null else _show.fireworks_s
var again := Parts.main_button("Again", "Play again")
var new_party := Parts.button("NewParty", "New party")

var _turn := 0
var _shown := ShownParty.new()
var _area := Rect2()
var _lawn := TownBackdrop.new()
var _card := Panel.new()
var _title := Parts.line("Title", "")
var _town: TownGate
## The crown's way and what follows it, a child of the town's view while this page shows it.
var _show: HouseEndShow
var _time_s := 0.0
## Whether the crown sits, which is when the title says who won.
var _sat := false


## What this page keeps free of the town above (x) and below (y) on a screen this high: its title and the corner button,
## and "Play again". The moment before this page keeps the same.
static func room_of(area: Rect2, screen_high: float) -> Vector2:
	var high := area.size.y
	var card_foot := area.position.y + high * (CARD_TOP + CARD_PAD_HIGH * 2.0)
	card_foot += ceilf(Style.title_font().get_height(int(high * TITLE_TEXT)))
	return Vector2(maxf(card_foot, Parts.corner_rect(area).end.y), screen_high - Parts.flat_rect(area).position.y)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lawn.changed.connect(town_changed.emit)
	add_child(_lawn)
	_card.name = "TitleCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	add_child(_card)
	_card.add_child(_title)
	again.pressed.connect(func() -> void: again_chosen.emit(_turn))
	add_child(again)
	new_party.pressed.connect(func() -> void: fresh_chosen.emit(_turn))
	add_child(new_party)
	visibility_changed.connect(_on_visibility)


## Once, in the tree and laid out. "Play again" has the focus, greyed or not; only an arrow reaches "New party".
func show_host(host: HostPage, town: TownGate) -> void:
	_listen_to(host)
	_town = town
	_lawn.attach(town)
	_link_focus()
	_on_visibility()
	again.grab_focus()


## Who won is always seen.
func fresh_s() -> float:
	return Fresh.END_FRESH_S


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_lawn.size = get_viewport_rect().size
	Parts.place(again, Parts.flat_rect(area), Parts.FLAT_TEXT, area)
	Parts.place(new_party, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	_lay_out_card(_title.text)
	# The town is asked again, for the new room.
	_shown = ShownParty.new()
	refresh()


## The end's own clock, from when the town is seen.
func advance(delta: float) -> void:
	if _host == null or _host.party_host.party.phase != Party.Phase.END:
		return
	_time_s += delta
	if _show != null:
		_show.play(_time_s)
	if HouseEnd.sits(_time_s) != _sat:
		_sat = not _sat
		_show_title(_host.party_host.party)


func _process(delta: float) -> void:
	if is_visible_in_tree() and (_lawn.revealed or not shows_town):
		advance(delta)


func refresh() -> void:
	if _host == null or not is_visible_in_tree():
		return
	var party: Party = _host.party_host.party
	# Once the end is over, what the page shows stays until it goes.
	if party.phase != Party.Phase.END:
		return
	refreshes += 1
	_turn = party.turn
	if not _shown.changed(party):
		return
	builds += 1
	_show_title(party)
	var off := not Asks.allowed(party, Party.SCREEN, Asks.What.AGAIN)
	if again.disabled != off:
		Parts.set_off(again, off)
		writes += 1
	_build_town(party)


func _on_visibility() -> void:
	_lawn.show_over(_host != null and is_visible_in_tree())
	refresh()


func _exit_tree() -> void:
	if _show != null:
		_show.leave()
		_show.queue_free()
		_show = null
	super()


## No title before the crown sits, and none for a party that everybody has left.
func _show_title(party: Party) -> void:
	var champions := party.champions() if _sat else ([] as Array[int])
	var words := TIE if champions.size() > 1 else ""
	if champions.size() == 1:
		words = WINS % party.player(champions[0]).name
	if _sat and party.players.size() == 1:
		words = GREAT if party.crowned().is_empty() else WINS % party.players[0].name
		# Ended before the first floor there is no tower to praise, as with several players and no stars.
		if party.players[0].entries.is_empty():
			words = ""
	if _title.text == words:
		return
	_lay_out_card(words)
	writes += 1


static func _tower(party: Party) -> float:
	return HouseSizes.height(Entry.floors(party.players[0].entries))


## The champions, their name cards and the newest rewards are kept under the card and the corner button and over
## "Play again".
func _build_town(party: Party) -> void:
	var room := room_of(_area, get_viewport_rect().size.y)
	var lots := TownGate.lots_of(party)
	var winners: Array[int] = []
	var alone := party.players.size() == 1
	var hangs_at := HouseEnd.crown_high(party.length) if alone else -1.0
	for i in lots.size():
		if alone and not lots[i].free:
			lots[i].champion = not party.crowned().is_empty()
		if lots[i].champion:
			winners.append(i)
	# Alone, the one tower is under the crown's way, so the camera holds room for the crown over it too.
	_lawn.height_held = maxf(hangs_at, _tower(party)) + CROWN_ROOM if alone else 0.0
	_lawn.ask(lots, room.x, room.y, TownGate.sides_of(_area, get_viewport_rect().size.x))
	if _town == null:
		return
	if _show == null:
		_show = HouseEndShow.new()
		_town.view.add_child(_show)
	_show.setup(_town.view, lots, winners, hangs_at, _kept(room.x))
	# A town that stands takes the crown's place at once.
	_show.play(_time_s)


## What this page has on the screen: the widest the title card can be, down to `foot`, and the two buttons.
func _kept(foot: float) -> Array[Rect2]:
	var wide := _area.size.x * TITLE_WIDE
	var card := Rect2(_area.get_center().x - wide / 2.0, _area.position.y, wide, foot - _area.position.y)
	return [card, Parts.corner_rect(_area), Parts.flat_rect(_area)]


## The card holds the title and no more, centered. The words are as large as they fit on one line between the corner
## button and its mirror place; the card stays as high for a long name as for a short one, so the town does not move.
func _lay_out_card(words: String) -> void:
	_card.visible = words != ""
	# The words can be known before the page has its size.
	if not _area.has_area():
		_title.text = words
		return
	var high := _area.size.y
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	var most := int(high * TITLE_TEXT)
	var wide := _area.size.x * TITLE_WIDE - high * CARD_PAD_WIDE * 2.0
	# The size first, so that longer words never widen the label.
	_title.add_theme_font_size_override("font_size", mini(most, Parts.name_px(words, wide)))
	_title.text = words
	Style.fit(_title)
	var line := ceilf(_title.get_theme_font("font").get_height(most))
	_title.size.y = line
	_title.position = Vector2(high * CARD_PAD_WIDE, high * CARD_PAD_HIGH)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.size = _title.size + _title.position * 2.0
	_card.position = Vector2(_area.get_center().x - _card.size.x / 2.0, _area.position.y + high * CARD_TOP)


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
