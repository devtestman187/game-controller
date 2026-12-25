## The phone's page after a game: one of the results (place, gain and points), the points between two games, or the
## end of the party. It shows the party's last message beside this player's head and asks through the client; it holds
## no rules. The leader has the buttons. A hidden page is not refreshed, and only what changed is written.
## A finger still down when the page appears presses nothing on it: a button takes only a press that began on it.
extends Control

enum Kind { RESULTS, BOARD, END }

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")
const TextCard := preload("res://scripts/party/screens/text_card.gd")

const LOOK_WORDS := "Look at the big screen"
const NEXT_WORDS := "Next game"
const AGAIN_WORDS := "Play again"
const FRESH_WORDS := "New party"
## Shares of the safe area. The head's top and side, then the numbers' column: its gap to the middle and its width.
const HEAD_TOP := 0.17
const HEAD_SIDE := 0.4
const GAP := 0.02
const NUMBERS_WIDE := 0.3
## The board and the end stand over the lot: the head at the left edge and the points at the right, clear of the toy.
const EDGE_WIDE := 0.22
## Each number's top and text on the results; the pages with the points only have them larger, level with the head.
const PLACE_TOP := 0.1
const PLACE_TEXT := 0.2
const GAIN_TOP := 0.39
const POINTS_TOP := 0.54
const SMALL_TEXT := 0.11
const ALONE_TOP := 0.22
const ALONE_TEXT := 0.22
## "Look at the big screen" stands where the leader's button would.
const LOOK_TOP := 0.81
const LOOK_TEXT := 0.07

## Set before adding to the tree; the page asks through it.
var client: JoinClient
var writes := 0
var refreshes := 0

var _kind: Kind
var _turn := 0
var _head := TextureRect.new()
## On the head of a champion, at the end.
var _crown := PlayerMark.new()
var _place := Parts.line("Place", "")
var _gain := Parts.line("Gain", "")
var _points := Parts.line("Points", "")
var _look := Parts.line("LookUp", LOOK_WORDS)
## "Next game", or "Play again" at the end.
var _main: Button
var _fresh := Parts.button("Fresh", FRESH_WORDS)
## The cards under the words that stand over the lot; the results stand on paper and have none.
var _cards: Array[TextCard] = []


func _init(kind: Kind) -> void:
	_kind = kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var end := kind == Kind.END
	_main = Parts.main_button("Again" if end else "Next", AGAIN_WORDS if end else NEXT_WORDS)
	_head.name = "Head"
	_head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crown.name = "Crown"
	_crown.show_mark(PlayerMark.Mark.CROWN)
	if kind != Kind.RESULTS:
		_cards = [TextCard.new(_points), TextCard.new(_look)]
	for node: Control in _cards + [_head, _crown, _place, _gain, _points, _look, _main, _fresh]:
		add_child(node)
	for node: Control in [_crown, _place, _gain, _look, _main, _fresh]:
		node.visible = false
	_main.pressed.connect(_ask.bind("again" if end else "next"))
	_fresh.pressed.connect(_ask.bind("fresh"))
	visibility_changed.connect(_on_shown)


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	var high := area.size.y
	var side := high * HEAD_SIDE
	var middle := area.get_center().x
	var gap := area.size.x * GAP
	var results := _kind == Kind.RESULTS
	var left := middle - gap - side if results else area.position.x + gap
	_head.position = Vector2(left, area.position.y + high * HEAD_TOP)
	_head.size = Vector2(side, side)
	for card in _cards:
		card.high = high
	var crown := PlayerMark.crown_on(Rect2(_head.position, _head.size))
	_crown.position = crown.position
	_crown.size = crown.size
	var wide := area.size.x * (NUMBERS_WIDE if results else EDGE_WIDE)
	var column := Rect2(middle + gap if results else area.end.x - gap - wide, area.position.y, wide, high)
	Parts.place_line(_place, column, PLACE_TOP, int(high * PLACE_TEXT))
	Parts.place_line(_gain, column, GAIN_TOP, int(high * SMALL_TEXT))
	if _kind == Kind.RESULTS:
		Parts.place_line(_points, column, POINTS_TOP, int(high * SMALL_TEXT))
	else:
		Parts.place_line(_points, column, ALONE_TOP, int(high * ALONE_TEXT))
	Parts.place_line(_look, area, LOOK_TOP, int(high * LOOK_TEXT))
	Parts.place(_main, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(_fresh, Parts.corner_rect(area), Parts.CORNER_TEXT, area)


func refresh() -> void:
	if client == null or not is_visible_in_tree():
		return
	var told := client.party()
	var seat := client.seat()
	if told == null or seat < 1:
		return
	refreshes += 1
	_turn = told.turn
	_show_head(Heads.for_look(Heads.own(client.looks(), seat)))
	_show_numbers(told)
	_show(_main, told.lead)
	_show(_fresh, told.lead and _kind == Kind.END)
	_show(_look, not told.lead)
	# At the end the place is the one in the whole party, and equal points share it.
	_show(_crown, _kind == Kind.END and told.place == 1)


## A player who was away has no place and may have gained nothing: neither is said then.
func _show_numbers(told: Message) -> void:
	var results := _kind == Kind.RESULTS
	_write(_place, str(told.place) if results and told.place > 0 else "")
	_write(_gain, "+%d" % told.gain if results and told.gain > 0 else "")
	_write(_points, str(told.points))


func _on_shown() -> void:
	if is_visible_in_tree():
		refresh()
		if _main.visible:
			_main.grab_focus()


func _show_head(texture: Texture2D) -> void:
	if _head.texture != texture:
		_head.texture = texture
		writes += 1


func _write(line: Label, words: String) -> void:
	if line.text == words:
		return
	line.text = words
	line.visible = words != ""
	writes += 1


func _show(node: Control, shown: bool) -> void:
	if node.visible != shown:
		node.visible = shown
		writes += 1


func _ask(what: String) -> void:
	client.ask(what, _turn)
