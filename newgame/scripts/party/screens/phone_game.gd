## The phone's page in a game, over today's race controls: a small "Pause" in the top right corner, where no thumb rests
## and where today's race has its Back. It asks through the client with the turn it was last told; it holds no rules.
extends Control

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")

## Set before adding to the tree.
var client: JoinClient
## Times a party message was taken while this page showed.
var refreshes := 0
var pause := Parts.button("PausePhone", "Pause")

var _turn := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A finger's button only, so that a key's OK never pauses by chance.
	pause.focus_mode = Control.FOCUS_NONE
	pause.pressed.connect(ask_pause)
	add_child(pause)


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	Parts.place(pause, RaceHud.corner_rect(area), RaceHud.TEXT_HIGH, area)


func refresh() -> void:
	if client == null or not is_visible_in_tree():
		return
	var told := client.party()
	if told == null:
		return
	refreshes += 1
	_turn = told.turn


func ask_pause() -> void:
	client.ask("pause", _turn)
