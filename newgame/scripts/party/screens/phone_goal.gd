## The phone's goal page at the start of a party, over this player's own lot: what to play for, large at the top, and
## "Go on" for the leader. It shows the party's message and asks through the client.
extends Control

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const TextCard := preload("res://scripts/party/screens/text_card.gd")
const GoalPage := preload("res://scripts/party/screens/goal_page.gd")
const Limits := preload("res://scripts/limits.gd")

const GOAL_WORDS := "Build the tallest trophy tower!"
const GO_ON_WORDS := "Go on"
## Shares of the safe height: where the words start, and their size (the largest words of the page, one line on a phone).
const WORDS_TOP := 0.04
const WORDS_TEXT := 0.1

## Set before adding to the tree; the page asks through it.
var client: JoinClient
var words := Parts.line("GoalWords", GOAL_WORDS)

var _turn := 0
var _go_on := Parts.main_button("GoOn", GO_ON_WORDS)
var _card := TextCard.new(words)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node: Control in [_card, words, _go_on]:
		add_child(node)
	_go_on.visible = false
	_go_on.pressed.connect(func() -> void: client.ask("next", _turn))
	visibility_changed.connect(_on_shown)


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	Parts.place_line(words, area, WORDS_TOP, int(area.size.y * WORDS_TEXT))
	_card.high = area.size.y
	Parts.place(_go_on, Parts.main_rect(area), Parts.MAIN_TEXT, area)


## Where the words end, for what stands under them; 0 before the page is laid out.
func words_bottom() -> float:
	return words.position.y + words.size.y


func refresh() -> void:
	if client == null or not is_visible_in_tree() or client.party() == null:
		return
	words.text = GoalPage.WORDS_ALONE if _is_alone(client.looks()) else GOAL_WORDS
	show_told(client.party())


# Every color but one is free: one player, who has no other tower to beat, as the big screen says.
static func _is_alone(looks: Message) -> bool:
	return looks != null and looks.heads.count(Message.HEAD_FREE) == Limits.PLAYER_COLORS - 1


func show_told(message: Message) -> void:
	_turn = message.turn
	_go_on.visible = message.lead


func _on_shown() -> void:
	if is_visible_in_tree():
		refresh()
		if _go_on.visible:
			_go_on.grab_focus()
