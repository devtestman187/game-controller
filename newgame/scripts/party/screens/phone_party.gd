## The phone's party pages, one for each phase of the party's last message: the lobby, the small get-ready card, the
## game's "Pause" over today's race controls, the results, the points between games and the end. While the party waits,
## Pause stands in place of its phase's page. Only the page that shows is refreshed. Leaving the game lets every held
## finger go.
extends Control

const Message := preload("res://scripts/join/message.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const PlayerPage := preload("res://scripts/join/player_page.gd")
const PhoneLobby := preload("res://scripts/party/screens/phone_lobby.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const PhoneGame := preload("res://scripts/party/screens/phone_game.gd")
const PhoneScore := preload("res://scripts/party/screens/phone_score.gd")
const PausePage := preload("res://scripts/party/screens/pause_page.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PhoneReward := preload("res://scripts/party/screens/phone_reward.gd")
const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")

## The phases whose page stands on this player's lot.
const LOT_PHASES: Array[String] = ["lobby", "reward", "board", "end"]
## Shares of the screen the lot's picture keeps free for the words above and the button below. The lot's front yard may
## go behind the button: the toy and the rewards stand well back, and there is no small card there to keep clear.
const LOT_ABOVE := 0.1
const LOT_BELOW := 0.16
## A champion stands out on the street, so the picture ends over the button.
const LOT_BELOW_CHAMPION := 0.27

var lobby := PhoneLobby.new()
var card := CardPage.new()
var game := PhoneGame.new()
var results := PhoneScore.new(PhoneScore.Kind.RESULTS)
var board := PhoneScore.new(PhoneScore.Kind.BOARD)
var ended := PhoneScore.new(PhoneScore.Kind.END)
var pause := PausePage.new()
var reward := PhoneReward.new()
## This player's own lot, behind the lobby, the reward, the board and the end.
var lot := PhoneLot.new()

var _player: PlayerPage
## What the race page left unsteered before the game, today's Back.
var _below: Control
## The last party message's phase: what the page that shows is about.
var _phase := ""
## The same, forgotten with the line, so that a phone that comes back is told late.
var _seen_phase := ""
## This phone saw the reward begin and its lot has not been asked for it yet.
var _drop_due := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for page: Control in [lot, lobby, card, game, results, reward, board, ended, pause]:
		page.visible = false
		add_child(page)
	# The big screen's card has a finger's Pause; the phone's card has no button.
	card.corner.visible = false
	# Away until a page over it shows, so nothing of the town is built before that.
	lot.set_shown(false)
	# The buttons at the bottom and the words at the top stay off the lot.
	lot.above_share = LOT_ABOVE
	lot.below_share = LOT_BELOW
	game.visibility_changed.connect(_on_game_shown)
	pause.go_on_chosen.connect(_ask.bind("go_on"))
	pause.skip_chosen.connect(_ask.bind("skip"))
	pause.end_chosen.connect(_ask.bind("end"))


## Once, before adding to the tree: the player page whose client the pages ask and whose race controls the game uses.
func setup(player: PlayerPage) -> void:
	_player = player
	lobby.client = player.client
	game.client = player.client
	for page: PhoneScore in [results, board, ended]:
		page.client = player.client
	reward.client = player.client
	player.client.lot_received.connect(func(_message: Message) -> void: _show_lot())
	player.client.state_changed.connect(_on_state)


func show_told(message: Message) -> void:
	_phase = message.phase
	if _phase != _seen_phase:
		_drop_due = _phase == "reward" and _seen_phase == "results"
		_seen_phase = _phase
	var open := "" if message.paused else _phase
	lobby.visible = open == "lobby"
	card.visible = open == "card"
	game.visible = open == "game"
	results.visible = open == "results"
	reward.visible = open == "reward"
	board.visible = open == "board"
	ended.visible = open == "end"
	pause.visible = message.paused
	_show_lot()
	if card.visible:
		card.show_game(message.game, message.games)
	if message.paused:
		var mine := game.is_pauser(message)
		var head := Heads.for_look(Heads.own(_player.client.looks(), _player.client.seat())) if mine else null
		pause.show_told(message, message.lead or mine, head)
	else:
		pause.close()
	refresh()


## New looks: the page that shows draws this phone's head again. Pause takes its head with the party's message.
func show_looks() -> void:
	var told := _player.client.party()
	if pause.visible and told != null:
		show_told(told)
	else:
		_show_lot()
		refresh()


## Up to date behind the pages that stand on it, else put away. It is not asked while the reward is still to come, so
## the lot never shows it early.
func _show_lot() -> void:
	var client := _player.client
	var told := client.party()
	var on := told != null and not told.paused and LOT_PHASES.has(told.phase) and client.seat() >= 1
	lot.set_shown(on)
	if not on:
		return
	var mine := PhoneLot.lot_of(client.looks(), client.seat(), client.wire_name(), told.points, client.lot())
	# At the end place 1 is the champion's; on the reward it only says whose the reward is.
	mine.champion = told.phase == "end" and told.place == 1
	mine.leads = mine.champion
	mine.cheers = told.phase == "reward" and told.place == 1
	lot.below_share = LOT_BELOW_CHAMPION if mine.champion else LOT_BELOW
	lot.show_lot(mine, _drop_due and mine.cheers and not mine.rewards.is_empty())
	_drop_due = false


# A lost line: what comes after it is told late, and nothing drops.
func _on_state(state: JoinClient.State) -> void:
	if state == JoinClient.State.PLAYING:
		return
	_seen_phase = ""
	_drop_due = false
	lot.finish_drop()


## The page that shows takes the last party message; the others do nothing.
func refresh() -> void:
	lobby.refresh()
	game.refresh()
	results.refresh()
	reward.refresh()
	board.refresh()
	ended.refresh()


## The page a press would land on; null in the game, whose race controls take every press.
func front() -> Control:
	if pause.visible:
		# "End this party?" is a page of its own, told apart by its "No".
		return pause.no if pause.questioning else pause
	for page: Control in [lobby, card, results, reward, board, ended]:
		if page.visible:
			return page
	return null


## A system Back after Start: Pause's own Back while it shows, else asks for pause, except at the end, where there is
## nothing to pause.
func back() -> void:
	if pause.visible:
		pause.back()
	elif _phase != "end":
		game.ask_pause()


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	for page: Control in [lobby, card, game, results, reward, board, ended, pause]:
		page.size = area.size
	# The lot fills the whole screen, past the safe area.
	lot.position = -position
	lot.size = get_viewport_rect().size if is_inside_tree() else area.size
	reward.lay_out(area)
	lobby.lay_out(area)
	card.lay_out(area)
	game.lay_out(area)
	results.lay_out(area)
	board.lay_out(area)
	ended.lay_out(area)
	pause.lay_out(area)


## Whether the game page is up, over the race controls.
func racing() -> bool:
	return is_visible_in_tree() and game.visible


## A finger on "Pause" doesn't steer. Once the page is gone no finger stays held, and the host is told at once.
func _on_game_shown() -> void:
	if game.is_visible_in_tree():
		if _player.race.below != game.pause:
			_below = _player.race.below
			_player.race.below = game.pause
	elif _player.race.below == game.pause:
		_player.race.below = _below
		_player.let_go()


func _ask(turn: int, what: String) -> void:
	_player.client.ask(what, turn)
