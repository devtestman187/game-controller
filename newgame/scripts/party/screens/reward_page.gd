## The big screen's moment after a game: the town's reward moment, played from the party's own clock, with "Go on"
## under it. While the town or the moment is not ready, plain lawn lies over the town with who won on a card. It asks
## for nothing itself: the shell hears go_chosen and pause.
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
const RewardAhead := preload("res://scripts/party/screens/reward_ahead.gd")
const Party := preload("res://scripts/party/party.gd")
const Headline := preload("res://scripts/town/town_moment_headline.gd")

## Shares of the safe area: the words' size as the moment's own words have it, the room around them on their card, and
## the card's most width.
const WORDS_TEXT := Headline.TEXT_SHARE
const CARD_PAD := 0.02
const CARD_WIDE := 0.9

## Set before show_host: whether a finger can press this screen.
var finger := false
## Whether the town is on the screen behind this page.
var shows_town: bool:
	get:
		return _lawn.shows
## Whether the town has been seen here, so that the next page need not come up from plain lawn.
## Read by the shell's gate as this page leaves.
var town_seen: bool:
	get:
		return _lawn.revealed
var go_on := Parts.main_button("GoOn", "Go on")
var corner := Parts.button("PauseReward", "Pause")
## Set while Pause is over the page: the moment holds still.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			refresh()

var _host: HostPage
var _town: TownGate
var _ahead: RewardAhead
var _turn := 0
var _area := Rect2()
var _lawn := TownBackdrop.new()
var _card := Panel.new()
var _lines: Array[Label] = []
## The RewardAhead.asks the town was last asked for here, and the card written for.
var _asked := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lawn.changed.connect(town_changed.emit)
	add_child(_lawn)
	_card.name = "WonCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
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


## Once, in the tree and laid out. "Go on" has the focus.
func show_host(host: HostPage, town: TownGate, ahead: RewardAhead) -> void:
	_host = host
	_town = town
	_ahead = ahead
	_lawn.attach(town)
	_lawn.show_over(true)
	corner.visible = finger
	host.stepped.connect(refresh)
	refresh()
	go_on.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_lawn.size = get_viewport_rect().size
	Parts.place(go_on, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	_asked = 0
	refresh()


func refresh() -> void:
	if _host == null or covered:
		return
	var party: Party = _host.party_host.party
	# The step that leaves the reward still reaches the page before the shell closes it.
	if party.phase != Party.Phase.REWARD:
		return
	_turn = party.turn
	_ahead.follow(_town, party, _area)
	var ready := _ahead.is_ready()
	_lawn.held = not ready
	if _asked != _ahead.asks:
		_asked = _ahead.asks
		_write_card()
		_lawn.ask(_ahead.lots, _ahead.above_px, _ahead.below_px, _ahead.sides)
	if ready:
		_lawn.reveal()
		_ahead.pose(party.reward_ms / 1000.0)
	_card.visible = not ready


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


## Who won, a line each, in the middle of the town's room.
func _write_card() -> void:
	for line in _lines:
		_card.remove_child(line)
		line.free()
	_lines.clear()
	var high := _area.size.y
	var wide := _area.size.x * CARD_WIDE
	var pad := high * CARD_PAD
	var down := pad
	var widest := 0.0
	for lot in _ahead.lots:
		if not lot.cheers or lot.rewards.is_empty():
			continue
		var words := Headline.words_of(lot)
		var line := Parts.line("Words%d" % _lines.size(), words)
		line.add_theme_font_size_override("font_size", mini(int(high * WORDS_TEXT), Parts.name_px(words, wide)))
		Style.fit(line)
		_card.add_child(line)
		line.position = Vector2(pad, down)
		down += line.size.y
		widest = maxf(widest, line.size.x)
		_lines.append(line)
	for line in _lines:
		line.size.x = widest
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	_card.size = Vector2(widest + pad * 2.0, down + pad)
	var room := get_viewport_rect().size.y - _ahead.above_px - _ahead.below_px
	_card.position = Vector2(_area.get_center().x - _card.size.x / 2.0, _ahead.above_px + (room - _card.size.y) / 2.0)
