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
const Pages := preload("res://scripts/party/screens/shell_pages.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const FunAsk := preload("res://scripts/stats/fun_ask.gd")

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
## "Was that fun?" of a party alone, there with its end page; a hosted party's big screen has none.
var _fun: FunAsk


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
		if town != null:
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
		Pages.close(reward)
		reward = null
	if town == null or in_reward:
		return
	var coming := party.phase == Party.Phase.RESULTS and party.has_reward()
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
	reward.go_chosen.connect(_ask.bind(Asks.What.NEXT))
	reward.pause.connect(pause.emit)
	reward.town_changed.connect(town_changed.emit)
	Pages.open(_shell, reward)
	added.emit()
	reward.show_host(host, town, _ahead)


func _follow_goal(host: HostPage, town: TownGate) -> void:
	var shown := host.party_host.party.phase == Party.Phase.GOAL
	if goal != null and not shown:
		Pages.close(goal)
		goal = null
	elif goal == null and shown:
		goal = GoalPage.new()
		goal.finger = finger
		goal.go_chosen.connect(_ask.bind(Asks.What.NEXT))
		goal.pause.connect(pause.emit)
		goal.town_changed.connect(town_changed.emit)
		Pages.open(_shell, goal)
		added.emit()
		goal.show_host(host, town)


func _follow_board(host: HostPage, town: TownGate) -> void:
	var shown := host.party_host.party.phase == Party.Phase.BOARD
	if board != null and not shown:
		Pages.close(board)
		board = null
	elif board == null and shown:
		board = BoardPage.new()
		board.finger = finger
		board.next_chosen.connect(_ask.bind(Asks.What.NEXT))
		board.pause.connect(pause.emit)
		board.town_changed.connect(town_changed.emit)
		Pages.open(_shell, board)
		added.emit()
		board.show_host(host, town)


func _follow_end(host: HostPage, town: TownGate) -> void:
	var shown := host.party_host.party.phase == Party.Phase.END
	if ending != null and not shown:
		close_end()
	elif ending == null and shown:
		ending = EndPage.new()
		ending.again_chosen.connect(_ask.bind(Asks.What.AGAIN))
		ending.fresh_chosen.connect(_ask.bind(Asks.What.FRESH))
		ending.town_changed.connect(town_changed.emit)
		Pages.open(_shell, ending)
		if host.party_host is PartyAlone:
			_ask_fun(host as AloneHost)
		added.emit()
		ending.show_host(host, town)


# After the end page, so that the question stands over it.
func _ask_fun(host: AloneHost) -> void:
	var page := ending
	_fun = FunAsk.new(_shell, func() -> bool: return page.is_visible_in_tree() and page.sat)
	_fun.answered.connect(host.say_fun)
	_fun.left.connect(page.again.grab_focus)
	_shell.add_child(_fun)


## Nothing to do where no end page is up.
func close_end() -> void:
	if _fun != null:
		_fun.new_party()
		Pages.close(_fun)
		_fun = null
	if ending != null:
		Pages.close(ending)
		ending = null


## The page a press would land on; null where none of these is seen.
func front_page() -> Control:
	return Pages.in_front([_fun.page if _fun != null else null, ending, reward, goal, board])


## Whether one of these pages is open, so that the lobby is covered.
func up() -> bool:
	return goal != null or reward != null or board != null or ending != null


## Whether one of these pages shows the town, which takes the paper away.
func shows_town() -> bool:
	return (board != null and board.shows_town) or (goal != null and goal.shows_town) \
		or (reward != null and reward.shows_town) or (ending != null and ending.shows_town)


## The button Pause stands before: that of the goal, the moment or the board, else `other`.
func behind(other: Control) -> Control:
	if goal != null:
		return goal.go_on
	if reward != null:
		return reward.go_on
	if board != null:
		return board.next
	return other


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
	if _fun != null:
		_fun.lay_out(area)


func _ask(turn: int, what: Asks.What) -> void:
	asked.emit(turn, what)
