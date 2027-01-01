## The big screen's page before the first game: what the party is played for, on a plate over the town with the crown
## in its sky, "Continue" in the corner and "Pause". The party counts its time. It asks for nothing itself: the shell
## hears go_chosen and pause.
## The town plays the page's picture by the party's time (house_goal.gd) and is left as it was found.
extends Control

## With the turn that was on screen.
signal go_chosen(turn: int)
## The corner button, or Back.
signal pause
## The town came onto the screen or left it, so the shell's paper has to make way or come back.
signal town_changed

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const TownBackdrop := preload("res://scripts/party/screens/town_backdrop.gd")
const Party := preload("res://scripts/party/party.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const HouseGoal := preload("res://scripts/house/house_goal.gd")
const PageAhead := preload("res://scripts/party/screens/page_ahead.gd")
const TeamsPage := preload("res://scripts/party/screens/teams_page.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")

const WORDS := "Build the tallest trophy tower!"
## Alone there is no other tower to beat: the crown's height is the goal.
const WORDS_ALONE := "Build up to the crown!"
## Shares of the safe area: the words' size, the room around them, how far under the top the plate hangs, and its
## most width, which leaves the corner button free on both sides.
const WORDS_TEXT := 0.075
const PLATE_PAD := 0.014
const PLATE_TOP := 0.02
const PLATE_WIDE := 0.58

## Set before show_host: whether a finger can press this screen.
var finger := false
## Times the town was asked for: only when what it shows changed.
var builds := 0
## Whether the town is on the screen behind this page.
var shows_town: bool:
	get:
		return _lawn.shows
var go_on := Parts.main_button("GoOn", Parts.GO_ON)
var corner := Parts.button("PauseGoal", "Pause")
## What the pages after this one are made of, made while it stands.
var pages := PageAhead.new()
## Set while Pause is over the page: the page asks for nothing new.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			refresh()

var _host: HostPage
var _town: TownGate
var _turn := 0
var _area := Rect2()
var _lawn := TownBackdrop.new()
var _plate := Panel.new()
var _title := Parts.line("Title", WORDS)
## Whether the party has one player, on this device or on a phone.
var _alone := false
var _shown := ShownParty.new()
## The first player's lot, which the crown sinks onto.
var _first := 0


func _init() -> void:
	name = "GoalPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lawn.crowned = true
	_lawn.changed.connect(town_changed.emit)
	add_child(_lawn)
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_plate.add_child(_title)
	go_on.pressed.connect(func() -> void: go_chosen.emit(_turn))
	add_child(go_on)
	for side: String in ["left", "right", "top", "bottom"]:
		go_on.set("focus_neighbor_" + side, NodePath("."))
	go_on.focus_next = NodePath(".")
	go_on.focus_previous = NodePath(".")
	# A finger's button only, so that a key's OK never pauses by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(pause.emit)
	add_child(corner)


## Once, in the tree and laid out. "Continue" has the focus.
func show_host(host: HostPage, town: TownGate) -> void:
	_host = host
	_town = town
	_alone = host.party_host.party.players.size() == 1
	_title.text = WORDS_ALONE if _alone else WORDS
	# The page is laid out before it has its host: the plate is written again for these words.
	_write_plate()
	_lawn.attach(town)
	_lawn.show_over(true)
	corner.visible = finger
	# The sides' page or the card comes next: its heads and words are made while this page stands.
	TeamsPage.ahead(pages, host.party_host.party, _area)
	pages.add_later(CardPage.ahead_texts.bind(host.party_host.party, _area))
	host.stepped.connect(refresh)
	host.stepped.connect(_make_ahead)
	refresh()
	go_on.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_lawn.size = get_viewport_rect().size
	Parts.place(go_on, Parts.flat_rect(area), Parts.FLAT_TEXT, area)
	Parts.place(corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	_write_plate()
	# The town is asked again, for the new room.
	_shown = ShownParty.new()
	refresh()


func refresh() -> void:
	if _host == null or covered:
		return
	var party: Party = _host.party_host.party
	# The step that leaves the goal still reaches the page before the shell closes it.
	if party.phase != Party.Phase.GOAL:
		return
	_turn = party.turn
	if _shown.changed(party):
		_build_town(party)
	# After the asking, which takes the crown out of the lobby's free sky.
	_play(party.goal_ms / 1000.0)


func _build_town(party: Party) -> void:
	builds += 1
	var view := get_viewport_rect().size
	var lots := _lots(party)
	_first = _first_taken(lots)
	_lawn.ask(lots, _plate.position.y + _plate.size.y, view.y - go_on.position.y, TownGate.sides_of(_area, view.x))


func _make_ahead() -> void:
	# The step that closes the page still reaches it.
	if _host != null and not covered:
		pages.step()


func _exit_tree() -> void:
	if _host != null:
		# The sides' page shows the same heads and paints only the rest of one that is half done. Before any other page,
		# and as the party ends, nobody would.
		if _host.party_host.party.phase != Party.Phase.TEAMS:
			pages.drop()
		_host.stepped.disconnect(refresh)
		_host.stepped.disconnect(_make_ahead)
		_host = null
	# The town is every page's: the next one finds nothing of this picture.
	if _town != null:
		_town.view.show_pale(0.0, 1.0)
		_town.view.lift_toys(0.0)
		_town.view.lower_crown(0.0, 0)
		_town = null


# Every tower has room for its pale floors from the start, so that the camera holds them and does not move; nothing has
# been played, so nothing is counted. A free place takes no room here: only the players stand in the row. Alone, the
# crown hangs at the height to build up to.
static func _lots(party: Party) -> Array[ViewLot]:
	var out := TownGate.lots_of(party)
	for lot in out:
		lot.unplayed = not lot.free
		if not lot.free:
			lot.pale = HouseGoal.FLOORS
	TownGate.ask_crown(out, party)
	return out


# The first player's lot: seat one may be empty.
static func _first_taken(lots: Array[ViewLot]) -> int:
	for i in lots.size():
		if not lots[i].free:
			return i
	return 0


# The picture `t` seconds after the page came. A tower built only later takes what was told last.
func _play(t: float) -> void:
	if _town == null:
		return
	var grown := 0.0
	for each in HouseGoal.grown(t):
		grown += each
	_town.view.show_pale(grown, HouseGoal.seen(t))
	_town.view.lift_toys(HouseGoal.lift(t))
	# Alone the crown is the height to reach: it stays up there.
	_town.view.lower_crown(0.0 if _alone else HouseGoal.crown_down(t), _first)


func _write_plate() -> void:
	var high := _area.size.y
	var wide := _area.size.x * PLATE_WIDE
	var pad := high * PLATE_PAD
	_title.add_theme_font_size_override("font_size", mini(int(high * WORDS_TEXT), Parts.name_px(_title.text, wide)))
	Style.fit(_title)
	_title.position = Vector2(pad, pad)
	_plate.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	_plate.size = _title.size + Vector2(pad, pad) * 2.0
	_plate.position = Vector2(_area.get_center().x - _plate.size.x / 2.0, _area.position.y + high * PLATE_TOP)
