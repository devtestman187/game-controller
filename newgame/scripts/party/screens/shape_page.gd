## The party's Shape Race on the big screen: the boards of the match, the 3-2-1 in the middle, the clock, a card over
## each board and a finger's "Pause". It draws the match and never steps or changes it; while the game gets ready it
## shows the empty boards and shelves. It holds no rules.
extends "res://scripts/party/screens/shape_place.gd"

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const Ahead := preload("res://scripts/party/screens/shape_page_ahead.gd")
const SideCard := preload("res://scripts/party/screens/shape_page_side.gd")
const End := preload("res://scripts/party/screens/shape_page_end.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Clock := preload("res://scripts/shape/shape_clock.gd")
const Count := preload("res://scripts/shape/shape_count.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Limits := preload("res://scripts/limits.gd")

## The corner button's room at each side of its word, in text sizes.
const PAUSE_PAD := 0.45

## What builds the picture. A shell may hand over one that built ahead, before show_host.
var ahead := Ahead.new()

## How often the words were placed, for the tests.
var places_made := 0
## How often a board's count and heads were written, for the tests.
var sides_written := 0

var _host: HostPage
var _area := Rect2()
## The layout the words were last placed by.
var _placed_by: Big
## The match on the screen; null while the game gets ready.
var _match: Match
var _sides: Array[SideCard] = []
var _clock := Clock.new()
var _count := Count.new()
## Picture time of the clock's pulse.
var _time_s := 0.0
## What the cards over the boards last showed: the players, and each board's placed pieces (-1 before the first).
var _shown := ShownParty.new()
var _placed := PackedInt32Array()
var _warming := false
var _end := End.new()


func _init() -> void:
	name = "ShapePage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner = Parts.button("PauseShape", "Pause")
	# A finger's button only, so that a key's OK never pauses by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(pause.emit)
	_clock.name = "Clock"
	_clock.label.name = "Time"
	_clock.visible = false
	_count.name = "Count"
	_count.visible = false


## Once, in the tree and laid out, while the party has a Shape Race.
func show_host(host: HostPage) -> void:
	_host = host
	if graphics != null:
		graphics.apply(get_viewport())
	add_child(_clock)
	add_child(corner)
	add_child(_count)
	corner.visible = finger
	host.stepped.connect(_draw_picture)
	_draw_picture()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	if _host != null:
		_place_words()


## Whether the current match is on the screen.
func ready_for_match() -> bool:
	return _match != null and _match == _host.party_host.shape.game_match


# Nothing moves under Pause; as it closes, the picture shows at once.
func _cover() -> void:
	corner.visible = finger and not covered
	_count.visible = not covered and _count.label.text != ""
	_draw_picture()


func _exit_tree() -> void:
	# Also a builder handed over to a page that was never shown frees what it made.
	ahead.drop()
	if _host == null:
		return
	_host.stepped.disconnect(_draw_picture)
	_host = null
	if graphics != null:
		graphics.restore()


func _draw_picture() -> void:
	# The step that closes the page still reaches it: the signal's list was taken before it left.
	if _host == null or covered:
		return
	var shape := _host.party_host.shape
	var game_match := shape.game_match
	# A stalled picture counts as one short step.
	var delta := minf(_host.passed_s, Constants.MAX_STEP_S)
	if _match != null and game_match != _match:
		_forget_match()
	ahead.follow(_host)
	# Its boards are being built anew (other colors): the match is shown again once they are there.
	if _match != null and not ahead.built():
		_forget_match()
	_adopt()
	if _match == null:
		if game_match == null or not ahead.built():
			if _layout() != _placed_by:
				_place_words()
			return
		ahead.show_pieces()
		_show_match_first(game_match)
	ahead.view.show_match(game_match, delta)
	_show_words(delta)
	_warm()
	if game_match.phase == Match.Phase.OVER:
		var winner := maxi(game_match.winner, 0)
		var ink := _host.party_host.party.players[_first_of(winner)].look.ink()
		_end.show(game_match, ahead, ink, shape.ending_left_ms)


# What was built is put under the page; its camera takes over as it enters.
func _adopt() -> void:
	if ahead.view != null and ahead.view.get_parent() == null:
		add_child(ahead.view)
	if ahead.celebration != null and ahead.celebration.get_parent() == null:
		add_child(ahead.celebration)


func _forget_match() -> void:
	_match = null
	_warming = false
	_end = End.new()
	for side in _sides:
		side.free()
	_sides.clear()
	_clock.visible = false
	_count.visible = false
	_count.label.text = ""
	ahead.drop()


func _show_match_first(game_match: Match) -> void:
	_match = game_match
	var two := game_match.boards.size() > 1
	for side in game_match.boards.size():
		var card := SideCard.new(side, two, _players_of(side).size())
		add_child(card)
		_sides.append(card)
	_placed.resize(_sides.size())
	_placed.fill(-1)
	_clock.visible = true
	_place_words()
	if _host.party_host.shape.count_left_ms > 0:
		var board := ahead.view.boards[0]
		var under := board.position + BoardNode.world_at(_host.party_host.shape.layout.frames.board_frame.get_center()) \
			if _host.party_host.shape.layout != null else board.position
		ahead.celebration.prepare(game_match.boards[0].puzzle.id, Vector2(under.x, under.z))
		ahead.celebration.show_screen(Flow.Screen.CHOOSE)
		_warming = true


# The first draws are warmed under the left board while the count runs, one a picture.
func _warm() -> void:
	if _warming and _host.party_host.shape.count_left_ms == 0:
		ahead.celebration.show_screen(Flow.Screen.PLAY)
		_warming = false


func _players_of(side: int) -> Array[int]:
	var out: Array[int] = []
	for i in _host.party_host.party.players.size():
		if _match.boards.find(_match.board_of(i)) == side:
			out.append(i)
	return out


# The side's first player; a side always has one.
func _first_of(side: int) -> int:
	for i in _host.party_host.party.players.size():
		if _match.boards.find(_match.board_of(i)) == side:
			return i
	return 0


func _show_words(delta_s: float) -> void:
	var players := _host.party_host.party.players
	var anew := _shown.changed(_host.party_host.party)
	for side in _sides.size():
		var board := _match.boards[side]
		var placed := board.placed_count()
		if not anew and placed == _placed[side]:
			continue
		_placed[side] = placed
		var heads: Array[Texture2D] = []
		for i in _players_of(side):
			heads.append(Heads.for_look(players[i].look, not players[i].here))
		_sides[side].show_side("%d/%d" % [placed, board.lies.size()], heads)
		sides_written += 1
	_time_s += delta_s
	_clock.show_time(_match.time_left_s, _match.time_left_s < Constants.WARNING_S, _time_s)
	var left := _host.party_host.shape.count_left_ms
	var counting := left > 0 and _match.phase == Match.Phase.PLAYING
	_count.visible = counting
	if counting:
		_count.show_number(ceili(left / 1000.0))
	else:
		_count.label.text = ""


func _layout() -> Big:
	var real := _host.party_host.shape.layout
	return ahead.nominal if real == null else real


func _place_words() -> void:
	if _area.size == Vector2.ZERO:
		return
	places_made += 1
	_placed_by = _layout()
	var view := get_viewport_rect().size
	var px := ceili(view.y * Style.CORNER_TEXT)
	_count.lay_out_count(view, _area)
	var big := _layout()
	if big == null:
		return
	for side in _sides.size():
		_sides[side].lay_out(big.words[side], px, _area.size.y)
	_clock.place(big.clock)
	_place_corner(big, px)


# Top right, in the row of the words; top left where the clock or a card stands there.
func _place_corner(big: Big, px: int) -> void:
	var row := big.words[0]
	var wide := Style.title_font().get_string_size(corner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var size := Vector2(ceilf(wide + px * PAUSE_PAD * 2.0), maxf(row.size.y, Limits.MIN_TOUCH_PX))
	var edge := row.position.y
	var rect := Rect2(Vector2(_area.end.x - edge - size.x, row.position.y), size)
	var taken := _sides.map(func(card: SideCard) -> Rect2: return Rect2(card.position, card.size))
	taken.append(big.clock)
	if taken.any(func(other: Rect2) -> bool: return rect.intersects(other)):
		rect.position.x = _area.position.x + edge
	Parts.place(corner, rect, float(px) / _area.size.y, _area)
	corner.add_theme_font_size_override("font_size", px)
	corner.size = rect.size
	# A button is never lower than its word and frame: it grows upward, and stays off the board under the row.
	corner.position.y = maxf(row.end.y - corner.size.y, 0.0)
