## The phone's page in a game, over today's race controls: a small "Pause" in the top right corner, where no thumb rests
## and where today's race has its Back. It asks through the client with the turn it was last told, and remembers that it
## asked; it holds no rules.
extends Control

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const Names := preload("res://scripts/party/party_names.gd")

## Set before adding to the tree.
var client: JoinClient
## Times a party message was taken while this page showed.
var refreshes := 0
var pause := Parts.button("PausePhone", "Pause")

## The turn this phone last asked for pause in; -1 before it has.
var _asked_in := -1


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
	if client.party() != null:
		refreshes += 1


## The one place this phone asks for pause, from its button and from Back on any page. Once a turn: a finger can reach
## the button as a touch and as the phone's mouse.
func ask_pause() -> void:
	var told := client.party()
	if told != null and told.turn != _asked_in and client.ask("pause", told.turn):
		_asked_in = told.turn


## Whether this phone paused the party: the pause came right after its own ask, under its own name. The message names no
## player number, and the host may have numbered a double ("Mia 2").
func is_pauser(told: Message) -> bool:
	var mine := Names.from_wire(client.wire_name())
	var who := Names.from_wire(told.who)
	var numbered := mine.left(Names.CUT_CHARS).rstrip(" ") + " "
	return told.turn == _asked_in + 1 and mine != "" and (who == mine or who.begins_with(numbered))
