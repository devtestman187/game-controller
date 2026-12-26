## The phone's reward page, over this player's own lot: who won a trophy or a statue, with the winner's toy when that
## is someone else, and "Go on" for the leader. It shows the party's message and asks through the client.
extends Control

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const Names := preload("res://scripts/party/party_names.gd")
const TextCard := preload("res://scripts/party/screens/text_card.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")

const YOU_TROPHY_WORDS := "You won a trophy!"
const YOU_STATUE_WORDS := "You won a statue!"
const TROPHY_WORDS := "%s won a trophy!"
const STATUE_WORDS := "%s won a statue!"
const GO_ON_WORDS := "Go on"
## Shares of the safe area: the words at the top, and the winner's head under them at the left, clear of the lot.
const WORDS_TOP := 0.04
const WORDS_TEXT := 0.08
const HEAD_TOP := 0.22
const HEAD_SIDE := 0.3
const GAP := 0.02

## Set before adding to the tree; the page asks through it.
var client: JoinClient
var words := Parts.line("RewardWords", "")
var head := TextureRect.new()
## While the winner's new floor is still in the air their words wait.
var waiting := false

var _turn := 0
var _go_on := Parts.main_button("GoOn", GO_ON_WORDS)
var _card := TextCard.new(words)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.name = "WinnerHead"
	head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node: Control in [_card, words, head, _go_on]:
		add_child(node)
	for node: Control in [words, head, _go_on]:
		node.visible = false
	_go_on.pressed.connect(func() -> void: client.ask("next", _turn))
	visibility_changed.connect(_on_shown)


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	var high := area.size.y
	Parts.place_line(words, area, WORDS_TOP, int(high * WORDS_TEXT))
	_card.high = high
	var side := high * HEAD_SIDE
	head.position = Vector2(area.position.x + area.size.x * GAP, area.position.y + high * HEAD_TOP)
	head.size = Vector2(side, side)
	Parts.place(_go_on, Parts.main_rect(area), Parts.MAIN_TEXT, area)


func refresh() -> void:
	if client == null or not is_visible_in_tree() or client.party() == null:
		return
	show_told(client.party(), client.looks())


## Place 1 says the reward is this phone's. With two winners and neither of them this one, nobody is named.
func show_told(message: Message, looks: Message) -> void:
	_turn = message.turn
	_go_on.visible = message.lead
	# The words start with the empty one, and then follow Result.Game. A game without places gives statues.
	var row := Kinds.row(Message.KINDS.find(message.kind) - 1)
	var statue := row != null and not row.places
	var said := ""
	var toy: Texture2D = null
	if message.place == 1:
		said = YOU_STATUE_WORDS if statue else YOU_TROPHY_WORDS
	elif message.who != "" and message.who_color != Message.NO_COLOR:
		said = (STATUE_WORDS if statue else TROPHY_WORDS) % Names.from_wire(message.who)
		toy = Heads.for_look(Heads.held(looks, message.who_color))
	words.text = said
	words.visible = said != "" and not (waiting and message.place == 1)
	head.texture = toy
	head.visible = toy != null


func _on_shown() -> void:
	if is_visible_in_tree():
		refresh()
		if _go_on.visible:
			_go_on.grab_focus()
