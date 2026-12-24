## The phone's party pages, one for each phase of the party's last message: the lobby, the small get-ready card, the
## game's "Pause" over today's race controls, the results, the points between games and the end. Only the page that
## shows is refreshed. Leaving the game lets every held finger go.
extends Control

const Message := preload("res://scripts/join/message.gd")
const PlayerPage := preload("res://scripts/join/player_page.gd")
const PhoneLobby := preload("res://scripts/party/screens/phone_lobby.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const PhoneGame := preload("res://scripts/party/screens/phone_game.gd")
const PhoneScore := preload("res://scripts/party/screens/phone_score.gd")

var lobby := PhoneLobby.new()
var card := CardPage.new()
var game := PhoneGame.new()
var results := PhoneScore.new(PhoneScore.Kind.RESULTS)
var board := PhoneScore.new(PhoneScore.Kind.BOARD)
var ended := PhoneScore.new(PhoneScore.Kind.END)

var _player: PlayerPage
## What the race page left unsteered before the game, today's Back.
var _below: Control
## The last party message's phase and turn: what the page that shows is about.
var _phase := ""
var _turn := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for page: Control in [lobby, card, game, results, board, ended]:
		page.visible = false
		add_child(page)
	# The big screen's card has a finger's Pause; the phone's card has no button.
	card.corner.visible = false
	game.visibility_changed.connect(_on_game_shown)


## Once, before adding to the tree: the player page whose client the pages ask and whose race controls the game uses.
func setup(player: PlayerPage) -> void:
	_player = player
	lobby.client = player.client
	game.client = player.client
	for page: PhoneScore in [results, board, ended]:
		page.client = player.client


func show_told(message: Message) -> void:
	_phase = message.phase
	_turn = message.turn
	lobby.visible = _phase == "lobby"
	card.visible = _phase == "card"
	game.visible = _phase == "game"
	results.visible = _phase == "results"
	board.visible = _phase == "board"
	ended.visible = _phase == "end"
	if card.visible:
		card.show_game(message.game, message.games)
	refresh()


## The page that shows takes the last party message; the others do nothing.
func refresh() -> void:
	lobby.refresh()
	game.refresh()
	results.refresh()
	board.refresh()
	ended.refresh()


## A system Back after Start: asks for pause, except at the end, where there is nothing to pause.
func ask_pause() -> void:
	if _phase != "end":
		_player.client.ask("pause", _turn)


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	for page: Control in [lobby, card, game, results, board, ended]:
		page.size = area.size
	lobby.lay_out(area)
	card.lay_out(area)
	game.lay_out(area)
	results.lay_out(area)
	board.lay_out(area)
	ended.lay_out(area)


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
