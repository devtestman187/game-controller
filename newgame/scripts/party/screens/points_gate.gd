## The points pages over the shell: the goal before the first game, the moment after a game, the board between two games and the end of the party,
## opened and closed as the party's phase says. The moment is got ready already under the results.
extends RefCounted

## The "Pause" of the goal, the board or the moment.
signal pause
## A page's button, with the turn that page showed.
signal asked(turn: int, what: Asks.What)
## A page was added and needs its place.
signal added
## A page's town came onto the screen or left it.
signal town_changed

const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Party := preload("res://scripts/party/party.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const EndPage := preload("res://scripts/party/screens/end_page.gd")
const RewardPage := preload("res://scripts/party/screens/reward_page.gd")
const GoalPage := preload("res://scripts/party/screens/goal_page.gd")
const RewardAhead := preload("res://scripts/party/screens/reward_ahead.gd")

## Each null unless it is on the screen.
var board: BoardPage
var ending: EndPage
var reward: RewardPage
var goal: GoalPage
## Set before follow: whether a finger can press this screen.
var finger := false

var _shell: Control
var _town: TownGate
var _ahead := RewardAhead.new()
var _area := Rect2()


func _init(shell: Control) -> void:
	_shell = shell


## `town` is the hosting's one town, which these pages show. A page that leaves the moment takes its picture over, so
## the moment is ended before that page asks for its lots, and its page goes only after that one has come.
func follow(host: HostPage, town: TownGate) -> void:
	_town = town
	var party: Party = host.party_host.party
	var in_reward := party.phase == Party.Phase.REWARD
	if reward != null and not in_reward:
		_ahead.drop()
		town.hand_over = reward.town_seen
		reward.end_moment()
	_follow_goal(host, town)
	_follow_board(host, town)
	_follow_end(host, town)
	if town != null:
		town.hand_over = false
	if in_reward and reward == null:
		_open_reward(host, town)
		return
	if reward != null and not in_reward:
		_shell.remove_child(reward)
		reward.queue_free()
		reward = null
	if town == null or in_reward:
		return
	var coming := party.phase == Party.Phase.RESULTS and party.reward_length_ms > 0 and not party.rewarded.is_empty()
	if coming:
		town.set_backstage(true)
		_ahead.follow(town, party, _area)
	else:
		_ahead.drop()
		# In the lobby "Play here" builds its town unseen while one picks; it stays there.
		if party.phase != Party.Phase.LOBBY:
			town.set_backstage(false)


func _open_reward(host: HostPage, town: TownGate) -> void:
	reward = RewardPage.new()
	reward.finger = finger
	reward.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reward.go_chosen.connect(_ask.bind(Asks.What.NEXT))
	reward.pause.connect(pause.emit)
	reward.town_changed.connect(town_changed.emit)
	_shell.add_child(reward)
	added.emit()
	reward.show_host(host, town, _ahead)


func _follow_goal(host: HostPage, town: TownGate) -> void:
	var shown := host.party_host.party.phase == Party.Phase.GOAL
	if shown == (goal != null):
		return
	if not shown:
		_shell.remove_child(goal)
		goal.queue_free()
		goal = null
		return
	goal = GoalPage.new()
	goal.finger = finger
	goal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	goal.go_chosen.connect(_ask.bind(Asks.What.NEXT))
	goal.pause.connect(pause.emit)
	goal.town_changed.connect(town_changed.emit)
	_shell.add_child(goal)
	added.emit()
	goal.show_host(host, town)


func _follow_board(host: HostPage, town: TownGate) -> void:
	var shown := host.party_host.party.phase == Party.Phase.BOARD
	if shown == (board != null):
		return
	if not shown:
		_shell.remove_child(board)
		board.queue_free()
		board = null
		return
	board = BoardPage.new()
	board.finger = finger
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.next_chosen.connect(_ask.bind(Asks.What.NEXT))
	board.pause.connect(pause.emit)
	board.town_changed.connect(town_changed.emit)
	_shell.add_child(board)
	added.emit()
	board.show_host(host, town)


func _follow_end(host: HostPage, town: TownGate) -> void:
	var shown := host.party_host.party.phase == Party.Phase.END
	if shown == (ending != null):
		return
	if not shown:
		close_end()
		return
	ending = EndPage.new()
	ending.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending.again_chosen.connect(_ask.bind(Asks.What.AGAIN))
	ending.fresh_chosen.connect(_ask.bind(Asks.What.FRESH))
	ending.town_changed.connect(town_changed.emit)
	_shell.add_child(ending)
	added.emit()
	ending.show_host(host, town)


## Nothing to do where no end page is up.
func close_end() -> void:
	if ending == null:
		return
	_shell.remove_child(ending)
	ending.queue_free()
	ending = null


## Back on the goal, the board or the moment asks for Pause, as its button does. False where there is none of them.
func ask_pause() -> bool:
	if reward != null:
		reward.pause.emit()
	elif board != null:
		board.pause.emit()
	elif goal != null:
		goal.pause.emit()
	else:
		return false
	return true


## While Pause is over them, the goal, the board and the reward are not refreshed, and their houses' prizes rest. The end has no
## Pause.
func cover(covered: bool) -> void:
	if _town != null:
		_town.rest(covered)
	if board != null:
		board.covered = covered
	if goal != null:
		goal.covered = covered
	if reward != null:
		reward.covered = covered


func lay_out(area: Rect2) -> void:
	_area = area
	if reward != null:
		reward.lay_out(area)
	if board != null:
		board.lay_out(area)
	if goal != null:
		goal.lay_out(area)
	if ending != null:
		ending.lay_out(area)


func _ask(turn: int, what: Asks.What) -> void:
	asked.emit(turn, what)
