## The big screen's page after a game: the houses play the moment after it (house_moment_show.gd) from the party's reward
## time, so that Pause holds it, with who won at the top left and "Go on" under them. While the houses are not built,
## plain lawn lies over them under the same words. It asks for nothing itself: the shell hears go_chosen and pause.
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
const Message := preload("res://scripts/join/message.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const HouseMoment := preload("res://scripts/house/house_moment.gd")
const HouseMomentShow := preload("res://scripts/house/house_moment_show.gd")

## Shares of the safe area: the words' size, the room around them on their card, and the card's most width, which keeps
## it beside the winner of a close view. It hangs at the top left, as far in as Pause at the top right.
const WORDS_TEXT := 0.06
const CARD_PAD := 0.012
const CARD_WIDE := 0.45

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
## Set while Pause is over the page: the page asks for nothing new.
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
## Null until the town first stands here, and where there is nothing to play.
var _moment: HouseMomentShow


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
	if town != null:
		town.stood.connect(_play)
	refresh()
	go_on.grab_focus()


## Leaves the town as after the game. For whoever takes the picture over, before it asks for its own.
func end_moment() -> void:
	if _moment != null:
		_moment.finish()
		_moment = null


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
	if _asked != _ahead.asks:
		_asked = _ahead.asks
		# The town is about to be built anew: the moment starts again from what stands then.
		end_moment()
		_write_card()
		_lawn.ask(_ahead.lots, _ahead.above_px, _ahead.below_px, _ahead.sides)
	_play()


func _exit_tree() -> void:
	end_moment()
	if _host != null:
		_host.stepped.disconnect(refresh)
		if _town != null:
			_town.stood.disconnect(_play)
		_host = null


# The moment at the reward time reached, once the town stands: a town that stands late joins there, and one that never
# stands shows its floors in place. The headline waits for the camera to arrive, or for the cheer where it stays.
func _play() -> void:
	if _host == null or _town == null or _host.party_host.party.phase != Party.Phase.REWARD:
		return
	var party: Party = _host.party_host.party
	var time_s := party.reward_ms / 1000.0
	# Without a result the houses' newest floors are not from a game just played.
	if _moment == null and party.last_result != null and _town.is_standing() and time_s < HouseMoment.TOTAL_S:
		_moment = HouseMomentShow.new(_town.view, _ahead.lots)
	if _moment != null and time_s >= HouseMoment.TOTAL_S:
		_moment.finish()
	elif _moment != null:
		_moment.pose(time_s)
	_card.visible = not _lines.is_empty() \
		and (_moment == null or _moment.is_over() or _moment.times.cheer(time_s) > 0.0)


# The newest reward says which prize the headline names.
static func _words_of(lot: ViewLot) -> String:
	if lot.rewards[lot.rewards.size() - 1].kind == Message.REWARD_STATUE:
		return "%s won a statue!" % lot.name
	return "%s won a trophy!" % lot.name


## Who won, at the top left of the screen: one winner's name over what was won, several a line each.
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
	var winners := _ahead.lots.filter(
		func(lot: ViewLot) -> bool: return lot.cheers and not lot.rewards.is_empty())
	for lot: ViewLot in winners:
		var words := _words_of(lot)
		if winners.size() == 1:
			words = lot.name + "\n" + words.trim_prefix(lot.name + " ")
		var line := Parts.line("Words%d" % _lines.size(), words)
		line.add_theme_font_size_override("font_size", mini(int(high * WORDS_TEXT), Parts.name_px(words, wide)))
		_card.add_child(line)
		line.size = line.get_minimum_size()
		line.position = Vector2(pad, down)
		down += line.size.y
		widest = maxf(widest, line.size.x)
		_lines.append(line)
	for line in _lines:
		line.size.x = widest
	_card.visible = not _lines.is_empty()
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	_card.size = Vector2(widest + pad * 2.0, down + pad)
	_card.position = _area.position + Vector2(_area.size.x * Parts.CORNER_SIDE, high * Parts.CORNER_TOP)
