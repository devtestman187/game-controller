## The phone's party pages, one for each phase of the party's last message: the lobby, the small get-ready card, the
## game's "Pause" over today's race controls, the goal, the results, the points between games and the end. While the party waits,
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
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PhoneGoal := preload("res://scripts/party/screens/phone_goal.gd")
const PhoneTeams := preload("res://scripts/party/screens/phone_teams.gd")
const PhoneShape := preload("res://scripts/party/screens/phone_shape.gd")
const FunAsk := preload("res://scripts/stats/fun_ask.gd")

## The phases whose page stands on this player's lot.
const LOT_PHASES: Array[String] = [Message.PARTY_LOBBY, Message.PARTY_GOAL, Message.PARTY_REWARD, Message.PARTY_BOARD,
	Message.PARTY_END]
## Those in which the camera goes once up the house when the page comes.
const GLIDE_PHASES: Array[String] = [Message.PARTY_BOARD, Message.PARTY_END]
## Where the house and its toy stand, clear of the name card at the left and of every button, as shares of the safe
## area. In the lobby the two buttons fill the bottom row, so it stands over them, right of the head and name and under
## the title; else from the main button to the screen's right edge (a phone's notch side holds only roof and flag), at
## the end too: "New party" stands at the top left. On the goal page it is centered, under the words and over the
## leader's button.
const LOBBY_LEFT := 0.4
const LOBBY_TOP := 0.15
const ROOM_TOP := 0.02
const ROOM_GAP := 0.014

var lobby := PhoneLobby.new()
var card := CardPage.new()
var game := PhoneGame.new()
var results := PhoneScore.new(PhoneScore.Kind.RESULTS)
var board := PhoneScore.new(PhoneScore.Kind.BOARD)
var ended := PhoneScore.new(PhoneScore.Kind.END)
var pause := PausePage.new()
var reward := PhoneReward.new()
var goal := PhoneGoal.new()
var teams := PhoneTeams.new()
var shape := PhoneShape.new()
## This player's own lot, behind the lobby, the reward, the board and the end.
var lot := PhoneLot.new()
## "Was that fun?", over the end page once the camera is up the house.
var fun := FunAsk.new(self, func() -> bool: return ended.is_visible_in_tree() and not lot.gliding())

## The pages with buttons of their own, asked at every picture which one shows.
var _pressed: Array[Control] = [lobby, goal, teams, card, results, reward, board, ended]
var _player: PlayerPage
## What the race page left unsteered before the game, today's Back.
var _below: Control
## The last party message's phase: what the page that shows is about.
var _phase := ""
## The same, forgotten with the line, so that a phone that comes back is told late.
var _seen_phase := ""
## This phone saw the reward begin and its lot has not been asked for it yet.
var _drop_due := false
## That reward was told under Pause, which ends the big screen's moment: its floor has come.
var _drop_missed := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for page: Control in [lot, lobby, goal, teams, card, shape, game, results, reward, board, ended, pause]:
		page.visible = false
		add_child(page)
	add_child(fun)
	fun.left.connect(ended.take_focus)
	# The big screen's card has a finger's Pause; the phone's card has no button.
	card.corner.visible = false
	# Away until a page over it shows, so nothing of the house is built before that.
	lot.set_shown(false)
	game.visibility_changed.connect(_on_game_shown)
	pause.go_on_chosen.connect(_ask.bind(Message.WHAT_GO_ON))
	pause.skip_chosen.connect(_ask.bind(Message.WHAT_SKIP))
	pause.end_chosen.connect(_ask.bind(Message.WHAT_END))


## Once, before adding to the tree: the player page whose client the pages ask and whose race controls the game uses.
func setup(player: PlayerPage) -> void:
	_player = player
	lobby.client = player.client
	game.client = player.client
	shape.setup(player)
	player.race.counts = player.client.phone_stats.counts
	for page: PhoneScore in [results, board, ended]:
		page.client = player.client
	reward.client = player.client
	goal.client = player.client
	teams.client = player.client
	player.client.lot_received.connect(_on_lot)
	lot.celebrate.connect(_on_celebrate)
	player.client.state_changed.connect(_on_state)
	fun.answered.connect(player.client.phone_stats.say_fun)


func show_told(message: Message) -> void:
	_phase = message.phase
	if _phase != Message.PARTY_END:
		fun.new_party()
	if _phase != _seen_phase:
		_drop_due = _phase == Message.PARTY_REWARD and _seen_phase == Message.PARTY_RESULTS
		_drop_missed = _drop_due and message.paused
		_seen_phase = _phase
		if _phase != Message.PARTY_REWARD:
			lot.end_fall()
		if GLIDE_PHASES.has(_phase):
			lot.glide()
	var open := "" if message.paused else _phase
	lobby.visible = open == Message.PARTY_LOBBY
	goal.visible = open == Message.PARTY_GOAL
	teams.visible = open == Message.PARTY_TEAMS
	card.visible = open == Message.PARTY_CARD
	game.visible = open == Message.PARTY_GAME
	shape.visible = game.visible and message.kind == Message.KIND_SHAPE
	results.visible = open == Message.PARTY_RESULTS
	reward.visible = open == Message.PARTY_REWARD
	board.visible = open == Message.PARTY_BOARD
	ended.visible = open == Message.PARTY_END
	pause.visible = message.paused
	_show_lot()
	if card.visible:
		card.show_game(message.game, message.games)
		card.show_kind(Message.game_of(message.kind))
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
	# No party has floors in its lobby or on its goal page: the lot held may still be the last party's, as the news
	# of "New party" or "Play again" comes before the emptied lot.
	if told.phase == Message.PARTY_LOBBY or told.phase == Message.PARTY_GOAL:
		mine.entries.clear()
	# At the end place 1 is the champion's; on the reward it only says whose the reward is.
	mine.champion = told.phase == Message.PARTY_END and told.place == 1
	mine.leads = mine.champion
	mine.cheers = told.phase == Message.PARTY_REWARD and told.place == 1
	lot.room = _room(told.phase)
	var drop := _drop_due and not mine.entries.is_empty()
	lot.show_lot(mine, drop, client.lot().group if drop else 0, _drop_missed)
	_drop_due = false
	_drop_missed = false
	reward.waiting = lot.awaiting_landing()
	reward.refresh()


func _on_celebrate() -> void:
	reward.waiting = false
	reward.refresh()


## The lot's room in this phase, in the lot's own coordinates; nothing before the page is laid out.
func _room(phase: String) -> Rect2:
	if size.x < 1.0 or size.y < 1.0:
		return Rect2()
	var area := Rect2(Vector2.ZERO, size)
	var main := Parts.main_rect(area)
	var gap := size.x * ROOM_GAP
	var out: Rect2
	if phase == Message.PARTY_GOAL:
		var told := _player.client.party()
		var top := goal.words_bottom() + gap
		var bottom := main.position.y - gap if told != null and told.lead else area.end.y
		out = Rect2(area.position.x, top, area.size.x, bottom - top)
	elif phase == Message.PARTY_LOBBY:
		var top := size.y * LOBBY_TOP
		out = Rect2(size.x * LOBBY_LEFT, top, size.x * (1.0 - LOBBY_LEFT), main.position.y - gap - top)
	else:
		var top := size.y * ROOM_TOP
		# The house stands under the words about the last game.
		if phase == Message.PARTY_BOARD and PhoneScore.is_last(_player.client.party()):
			top = board.words_bottom() + gap
		var right := get_viewport_rect().size.x - position.x if is_inside_tree() else area.end.x
		out = Rect2(main.end.x + gap, top, right - main.end.x - gap, area.end.y - top)
	# The lot fills the whole screen, which starts this far up and left of the page.
	return Rect2(out.position + position, out.size)


func _on_lot(_message: Message) -> void:
	_show_lot()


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
	goal.refresh()
	teams.refresh()
	shape.refresh()
	game.refresh()
	results.refresh()
	reward.refresh()
	board.refresh()
	ended.refresh()


## The page a press would land on; null in the game, whose race controls take every press.
func front() -> Control:
	if fun.page != null:
		return fun.page
	if pause.visible:
		# "End this party?" is a page of its own, told apart by its "No".
		return pause.no if pause.questioning else pause
	for page in _pressed:
		if page.visible:
			return page
	return null


## A system Back after Start: Pause's own Back while it shows, else asks for pause, except at the end, where there is
## nothing to pause.
func back() -> void:
	if fun.page != null:
		fun.dismiss()
	elif pause.visible:
		pause.back()
	elif _phase != Message.PARTY_END:
		game.ask_pause()


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	for page: Control in [lobby, goal, teams, card, game, results, reward, board, ended, pause]:
		page.size = area.size
	# Before the lot's room, which on the goal page starts under its words.
	goal.lay_out(area)
	teams.lay_out(area)
	# The hand's controls fill the whole screen too, so that a touch is where they are.
	shape.position = -position
	shape.lay_out(get_viewport_rect().size if is_inside_tree() else area.size, Rect2(position + area.position, area.size))
	# The lot fills the whole screen, past the safe area.
	lot.position = -position
	lot.room = _room(_phase)
	lot.safe_area = Rect2(position + area.position, area.size)
	var main := Parts.main_rect(Rect2(Vector2.ZERO, area.size))
	lot.buttons_top = main.position.y + position.y
	lot.buttons_wide = Vector2(main.position.x, main.end.x) + Vector2(position.x, position.x)
	lot.size = get_viewport_rect().size if is_inside_tree() else area.size
	reward.lay_out(area)
	lobby.lay_out(area)
	card.lay_out(area)
	game.lay_out(area)
	results.lay_out(area)
	board.lay_out(area)
	ended.lay_out(area)
	pause.lay_out(area)
	fun.lay_out(Rect2(position + area.position, area.size))


## Whether the game page is up, over the race controls; a Shape Race has its own.
func racing() -> bool:
	return is_visible_in_tree() and game.visible and not shape.visible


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
