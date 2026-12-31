## The phone's page after a game: one of the results (this player's head, place, gain and points), the points between two
## games, or the end of the party, both of which stand over the lot with one card for the name and points. It shows the
## party's last message and asks through the client; it holds no rules. The leader has the buttons. A hidden page is
## not refreshed, and only what changed is written.
## A finger still down when the page appears presses nothing on it: a button takes only a press that began on it.
extends Control

enum Kind { RESULTS, BOARD, END }

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const Names := preload("res://scripts/party/party_names.gd")
const TextCard := preload("res://scripts/party/screens/text_card.gd")
const NameCard := preload("res://scripts/party/screens/phone_name_card.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const StarNumber := preload("res://scripts/party/screens/star_number.gd")
const Words := preload("res://scripts/race/race_words.gd")
const Told := preload("res://scripts/party/party_told.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")

## The line of a game between sides or of one team, over the head and the numbers, as shares of the safe height.
const OUTCOME_TOP := 0.02
const OUTCOME_TEXT := 0.11
## Shares of the safe height: the top and text of the words before the last game, the same as the goal page's.
const LAST_TOP := 0.04
const LAST_TEXT := 0.1
const LOOK_WORDS := "Look at the big screen"
const AGAIN_WORDS := "Play again"
const FRESH_WORDS := "New party"
## Shares of the safe area, on the results: the head's top and side, then the numbers' column: its gap to the middle and
## its width.
const HEAD_TOP := 0.17
const HEAD_SIDE := 0.4
const GAP := 0.02
const NUMBERS_WIDE := 0.3
## Each number's top and text on the results.
const PLACE_TOP := 0.13
const PLACE_TEXT := 0.12
## The points just won are the largest thing beside the head.
const GAIN_TOP := 0.31
const GAIN_TEXT := 0.2
const POINTS_TOP := 0.6
const POINTS_TEXT := 0.1
## The widest numbers the column has room for.
const WIDEST_GAIN := "+99"
const WIDEST_POINTS := "999"
## "Look at the big screen" stands where the leader's button would.
const LOOK_TOP := 0.81
const LOOK_TEXT := 0.07

## Set before adding to the tree; the page asks through it.
var client: JoinClient
var writes := 0
var refreshes := 0

var _kind: Kind
var _turn := 0
## On the results only; the other two pages stand over the lot, where this player's toy already is.
var _head := TextureRect.new()
## The name and points over the lot; null on the results.
var _card: NameCard
var _place := Parts.line("Place", "")
## In the place's stead where the game had sides or one team; on the results only.
var _outcome := Parts.line("Outcome", "")
## Made for the results only, which alone adds them to the tree.
var _gain: StarNumber
var _points: StarNumber
var _look := Parts.line("LookUp", LOOK_WORDS)
## "Next game" ("Continue" after the last one), or "Play again" at the end.
var _main: Button
var _fresh := Parts.button("Fresh", FRESH_WORDS)
## On the board only, before the last game.
var _last := Parts.line("LastGame", CardPage.LAST_GAME)
## The cards under the words that stand over the lot; the results stand on paper and have none.
var _cards: Array[TextCard] = []


func _init(kind: Kind) -> void:
	_kind = kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var end := kind == Kind.END
	_main = Parts.main_button("Again" if end else "Next", AGAIN_WORDS if end else Parts.onward_words(false))
	_add_numbers()
	for node: Control in [_look, _main, _fresh]:
		node.visible = false
	_main.pressed.connect(_ask.bind("again" if end else "next"))
	_fresh.pressed.connect(_ask.bind("fresh"))
	visibility_changed.connect(_on_shown)


func _add_numbers() -> void:
	_head.name = "Head"
	_head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place.visible = false
	_outcome.visible = false
	if _kind == Kind.RESULTS:
		_gain = StarNumber.new("Gain")
		_points = StarNumber.new("Points")
		for node: Control in [_head, _place, _outcome, _gain, _points, _look, _main, _fresh]:
			add_child(node)
		return
	_card = NameCard.new()
	_cards = [TextCard.new(_look)]
	for node: Control in [_card, _cards[0], _look, _main, _fresh]:
		add_child(node)
	if _kind == Kind.BOARD:
		_cards.append(TextCard.new(_last))
		_last.visible = false
		add_child(_cards[1])
		add_child(_last)


## Whether the next game is the party's last; only a board's message is asked.
static func is_last(told: Message) -> bool:
	return told.game == told.games - 1


## Where the words before the last game end, for what stands under them; 0 before the page is laid out.
func words_bottom() -> float:
	return _last.position.y + _last.size.y


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	var high := area.size.y
	for card in _cards:
		card.high = high
	if _kind == Kind.RESULTS:
		_lay_out_results(area)
	else:
		_card.lay_out(area)
	Parts.place_line(_last, area, LAST_TOP, int(high * LAST_TEXT))
	# Only as wide as the button it stands in for, so that it lies over nothing of the house beside it.
	Parts.place_line(_look, area, LOOK_TOP, int(high * LOOK_TEXT), Parts.MAIN_WIDE)
	Parts.place(_main, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	# Top left, over the name card: at the right it would take the height the house needs.
	Parts.place(_fresh, Parts.left_corner_rect(area), RaceHud.TEXT_HIGH, area)


func _lay_out_results(area: Rect2) -> void:
	var high := area.size.y
	var side := high * HEAD_SIDE
	var middle := area.get_center().x
	var gap := area.size.x * GAP
	_head.position = Vector2(middle - gap - side, area.position.y + high * HEAD_TOP)
	_head.size = Vector2(side, side)
	var column := Rect2(middle + gap, area.position.y, area.size.x * NUMBERS_WIDE, high)
	Parts.place_line(_outcome, area, OUTCOME_TOP, int(high * OUTCOME_TEXT))
	Parts.place_line(_place, column, PLACE_TOP, int(high * PLACE_TEXT))
	_place_number(_gain, column, GAIN_TOP, mini(int(high * GAIN_TEXT), StarNumber.px_within(column.size.x, WIDEST_GAIN)))
	_place_number(_points, column, POINTS_TOP,
		mini(int(high * POINTS_TEXT), StarNumber.px_within(column.size.x, WIDEST_POINTS)))


static func _place_number(number: StarNumber, column: Rect2, top: float, px: int) -> void:
	number.set_text_size(px)
	number.place_at(Vector2(column.get_center().x, column.position.y + column.size.y * top), Vector2(0.5, 0.0))


func refresh() -> void:
	if client == null or not is_visible_in_tree():
		return
	var told := client.party()
	var seat := client.seat()
	if told == null or seat < 1:
		return
	refreshes += 1
	_turn = told.turn
	var look := Heads.own(client.looks(), seat)
	if _kind == Kind.RESULTS:
		_show_head(Heads.for_look(look))
		_show_numbers(told)
	elif _card.show_player(Names.from_wire(client.wire_name()), look.color, told.points):
		writes += 1
	if _kind == Kind.BOARD:
		_show(_last, is_last(told))
	_show(_main, told.lead)
	_show(_fresh, told.lead and _kind == Kind.END)
	_show(_look, not told.lead)


## A player who was away has no place and may have gained nothing: neither is said then.
func _show_numbers(told: Message) -> void:
	# The words start with the empty one, and then follow Result.Game. Only a game with sides tells an outcome.
	var row := Kinds.row(Message.KINDS.find(told.kind) - 1)
	var said: String = Told.OUTCOME_WORDS.get(told.place, "") if row != null and row.teams else ""
	_write(_outcome, said)
	_write(_place, Words.ordinal(told.place) if told.place > 0 and said == "" else "")
	if _gain.say("+%d" % told.gain if told.gain > 0 else ""):
		writes += 1
	if _points.say(str(told.points)):
		writes += 1
	var onward := Parts.onward_words(told.game >= told.games)
	if _main.text != onward:
		_main.text = onward
		writes += 1


func _on_shown() -> void:
	if is_visible_in_tree():
		refresh()
		# The same gain as last game's writes nothing, and still pops in as the page comes.
		if _kind == Kind.RESULTS:
			_gain.pop()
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
