## The phone's party pages, one for each phase of the party's last message: the lobby, the small get-ready card and the
## game's "Pause" over today's race controls. Only the page that shows is refreshed. Leaving the game lets every held
## finger go.
extends Control

const Message := preload("res://scripts/join/message.gd")
const PlayerPage := preload("res://scripts/join/player_page.gd")
const PhoneLobby := preload("res://scripts/party/screens/phone_lobby.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const PhoneGame := preload("res://scripts/party/screens/phone_game.gd")

var lobby := PhoneLobby.new()
var card := CardPage.new()
var game := PhoneGame.new()

var _player: PlayerPage
## What the race page left unsteered before the game, today's Back.
var _below: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for page: Control in [lobby, card, game]:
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


func show_told(message: Message) -> void:
	var phase := message.phase
	lobby.visible = phase == "lobby"
	card.visible = phase == "card"
	game.visible = phase == "game"
	if card.visible:
		card.show_game(message.game, message.games)
	lobby.refresh()
	game.refresh()


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	for page: Control in [lobby, card, game]:
		page.size = area.size
	lobby.lay_out(area)
	card.lay_out(area)
	game.lay_out(area)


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
