## The big screen's page after a game: the houses play the moment after it (house_moment_show.gd) from the party's reward
## time, so that Pause holds it, with who won at the top left and "Continue" under them. While the houses are not built,
## plain lawn lies over them under the same words. It asks for nothing itself: the shell hears go_chosen and pause.
extends Control

## With the turn that was on screen.
signal go_chosen(turn: int)
## The corner button, or Back.
signal pause
## The town came onto the screen or left it, so the shell's paper has to make way or come back.
signal town_changed

const RewardHeadline := preload("res://scripts/party/screens/reward_headline.gd")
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

## The reward time is a sum of picture times: this much early is in time.
const SAME_S := 0.001

## A winner's new floor, with its prize, was seen coming and has landed on the house, for its sound. Never for a town
## that stands only after that.
var prize_landed := false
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
var go_on := Parts.main_button("GoOn", Parts.GO_ON)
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
var _card := RewardHeadline.new()
## The RewardAhead.asks the town was last asked for here, and the card written for.
var _asked := 0
## Null until the town first stands here, and where there is nothing to play.
var _moment: HouseMomentShow
## Whether a winner's floor has been posed on its way down.
var _prize_coming := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lawn.crowned = true
	_lawn.changed.connect(town_changed.emit)
	add_child(_lawn)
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


## Once, in the tree and laid out. "Continue" has the focus.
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
	Parts.place(go_on, Parts.flat_rect(area), Parts.FLAT_TEXT, area)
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
		_lawn.crown_under = _ahead.crown_under
		_lawn.ask(_ahead.lots, _ahead.above_px, _ahead.below_px, _ahead.sides)
		# Where the moment starts in this very picture it writes the card itself: once is enough.
		if not _moment_can_start():
			_write_card([], [])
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
	if _moment == null and _moment_can_start():
		_moment = HouseMomentShow.new(_town.view, _ahead.lots, _ahead.below_px)
		# Now that the houses can be seen, the card makes way for them; its size is looked for in the pictures after.
		var arms: Array[Rect2] = []
		_write_card(_moment.covered_px(arms), arms, true)
	if _moment != null and time_s >= HouseMoment.TOTAL_S:
		_moment.finish()
	elif _moment != null:
		_moment.pose(time_s)
	if _moment != null:
		_watch_prize(time_s)
	_card.visible = not _card.searching and not _card.lines.is_empty() \
		and (_moment == null or _moment.is_over() or _moment.times.cheer(time_s) > 0.0)


# The first winner's floor to land.
func _watch_prize(time_s: float) -> void:
	var lands := INF
	for i in _ahead.lots.size():
		if _ahead.lots[i].cheers and not _ahead.lots[i].rewards.is_empty():
			lands = minf(lands, _moment.times.lands_s(i))
	if time_s < lands - SAME_S:
		_prize_coming = true
	elif _prize_coming:
		prize_landed = true


# Without a result the houses' newest floors are not from a game just played.
func _moment_can_start() -> bool:
	if _town == null or not _town.is_standing():
		return false
	var party: Party = _host.party_host.party
	return party.last_result != null and party.reward_ms / 1000.0 < HouseMoment.TOTAL_S


# The newest reward says which prize the headline names.
static func _words_of(lot: ViewLot) -> String:
	if lot.rewards[lot.rewards.size() - 1].kind == Message.REWARD_STATUE:
		return "%s won a statue!" % lot.name
	return "%s won a trophy!" % lot.name


## Who won, a sentence each, on the card that stays clear of `taken` and the buttons, and of `arms` while it can; at
## once, or over the coming pictures.
func _write_card(taken: Array[Rect2], arms: Array[Rect2], over_pictures := false) -> void:
	taken.append(go_on.get_global_rect())
	if corner.visible:
		taken.append(corner.get_global_rect())
	var said: PackedStringArray = []
	var names: PackedStringArray = []
	for lot in _ahead.lots:
		if lot.cheers and not lot.rewards.is_empty():
			said.append(_words_of(lot))
			names.append(lot.name)
	if over_pictures:
		_card.begin(said, names, _area, taken, arms)
	else:
		_card.write(said, names, _area, taken, arms)
