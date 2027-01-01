## The phone's teams page before a Shape Race: "Pick a side!", two large halves, each with a small TV whose board on
## that side is lit and the heads of who is there, this player's own head large in their half. A tap on the other half
## asks for it; the head hops over once the big screen says so. A side that cannot be joined now makes its heads nod.
## Below, "I'm ready" and, for the leader, Start. It shows what the host says; who may change is the host's to say.
extends Control

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Style := preload("res://scripts/style.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Teams := preload("res://scripts/party/party_teams.gd")
const Limits := preload("res://scripts/limits.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")

const TITLE_WORDS := "Pick a side!"
const SIDE_WORDS: Array[String] = ["Left", "Right"]
const READY_WORDS := "Ready"
const NOT_READY_WORDS := "I'm ready"
## How long a head is on its way to the other half.
const HOP_S := 0.25
## A nod: how long, and how far down as a share of the head.
const NOD_S := 0.6
const NOD_DEPTH := 0.25
## How high a hopping head goes, as a share of its own side.
const HOP_ARC := 0.5
## Shares of the safe height: the title's top and text, the halves' top and the sides' words; the least gap in px
## between two buttons, and as shares of the safe area.
const TITLE_TOP := 0.02
const TITLE_TEXT := 0.09
const HALVES_TOP := 0.17
const SIDE_TEXT := 0.06
const GAP_PX := 8.0
const GAP := 0.025
## Shares of a half: the column at its outer edge with the TV and the word, the word's height, and the air around the
## column and the heads. The TV's width per height.
const COLUMN := 0.38
const WORD_HIGH := 0.19
const AIR := 0.05
const TV_SHAPE := 1.7
## Another player's head, as a share of this player's.
const OTHER_HEAD := 0.62
## The TV picture: its frame, the foot's width and height, and the boards' gap, as shares of its height.
const TV_FRAME := 0.08
const TV_STAND := Vector2(0.5, 0.1)
const BOARD_GAP := 0.1
const BOARD_OFF := Color("#8c8c8c")
const SCREEN_BACK := Color("#3d3d46")

## Set before adding to the tree; the page asks through it.
var client: JoinClient

var _title := Parts.line("PickASide", TITLE_WORDS)
var _halves: Array[Button] = [Parts.button("HalfLeft", ""), Parts.button("HalfRight", "")]
var _words: Array[Label] = [Parts.line("SideLeft", SIDE_WORDS[0]), Parts.line("SideRight", SIDE_WORDS[1])]
var _tvs: Array[Control] = [Control.new(), Control.new()]
var _go := Parts.main_button("TeamReady", NOT_READY_WORDS)
var _start := Parts.button("TeamStart", "Start")
## One head a color, shown for those who picked a side.
var _heads: Array[TextureRect] = []
## The side shown for each color, NO_SIDE for nobody.
var _side_of: Array[int] = []
## Where each head rests, and where a hopping one started.
var _rest: Array[Rect2] = []
var _from: Array[Rect2] = []
## How far each head's hop has gone, 1 once there; what is left of its nod.
var _hop: Array[float] = []
var _nod_s: Array[float] = []
var _own := -1
var _turn := 0
var _ready_told := false
var _area := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node: Control in [_title, _halves[0], _halves[1]]:
		add_child(node)
	for side in 2:
		_tvs[side].name = "Tv" + SIDE_WORDS[side]
		_tvs[side].mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tvs[side].draw.connect(_draw_tv.bind(side))
		add_child(_tvs[side])
		add_child(_words[side])
		_halves[side].pressed.connect(_on_half.bind(side))
	for color in Limits.PLAYER_COLORS:
		_add_head(color)
	_start.visible = false
	add_child(_go)
	add_child(_start)
	_go.pressed.connect(_on_ready_pressed)
	_start.pressed.connect(_on_start_pressed)
	visibility_changed.connect(_on_shown)


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	_area = area
	var high := area.size.y
	Parts.place_line(_title, area, TITLE_TOP, int(high * TITLE_TEXT))
	var main := Parts.main_rect(area)
	var gap := maxf(GAP_PX, area.size.x * GAP)
	var wide := (area.size.x - gap * 3.0) / 2.0
	var top := area.position.y + high * HALVES_TOP
	var tall := main.position.y - maxf(GAP_PX, high * GAP) - top
	for side in 2:
		var half := Rect2(area.position.x + gap + (wide + gap) * side, top, wide, tall)
		Parts.place(_halves[side], half, SIDE_TEXT, area)
		_lay_out_half(side, half)
	Parts.place(_go, main, Parts.MAIN_TEXT, area)
	var left := main.end.x + gap
	Parts.place(_start, Rect2(left, main.position.y, area.end.x - gap - left, main.size.y), Parts.MAIN_TEXT, area)
	# What was laid out anew does not hop.
	_side_of.fill(Teams.NO_SIDE)
	_show_heads()
	_mark()


func refresh() -> void:
	if client == null or not is_visible_in_tree():
		return
	var told := client.party()
	if told == null or client.looks() == null:
		return
	_turn = told.turn
	_ready_told = told.ready
	_go.text = READY_WORDS if told.ready else NOT_READY_WORDS
	_start.visible = told.lead
	if _start.disabled == told.can_start:
		Parts.set_off(_start, not told.can_start)
	_show_heads()
	_mark()


## Lets the hops and nods go on.
func advance(delta_s: float) -> void:
	for color in _heads.size():
		if _hop[color] >= 1.0 and _nod_s[color] <= 0.0:
			continue
		_hop[color] = minf(_hop[color] + delta_s / HOP_S, 1.0)
		_nod_s[color] = maxf(_nod_s[color] - delta_s, 0.0)
		_put_head(color)


func _process(delta: float) -> void:
	advance(delta)


func _add_head(color: int) -> void:
	var head := TextureRect.new()
	head.name = "Head%d" % color
	head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.visible = false
	add_child(head)
	_heads.append(head)
	_side_of.append(Teams.NO_SIDE)
	_rest.append(Rect2())
	_from.append(Rect2())
	_hop.append(1.0)
	_nod_s.append(0.0)


## The TV with the word under it at the half's outer edge, so that the heads have the rest of it.
func _lay_out_half(side: int, half: Rect2) -> void:
	var air := half.size.y * AIR
	var wide := half.size.x * COLUMN - air
	var left := half.position.x + air if side == Teams.LEFT else half.end.x - air - wide
	var tv := Vector2(wide, wide / TV_SHAPE)
	var word_high := half.size.y * WORD_HIGH
	_tvs[side].position = Vector2(left, half.get_center().y - (tv.y + word_high) / 2.0)
	_tvs[side].size = tv
	_tvs[side].queue_redraw()
	var word := _words[side]
	word.add_theme_font_size_override("font_size", int(_area.size.y * SIDE_TEXT))
	word.position = Vector2(left, _tvs[side].position.y + tv.y)
	word.size = Vector2(wide, word_high)


## Where the heads of a half stand: beside its TV.
func _row(side: int) -> Rect2:
	var half := Rect2(_halves[side].position, _halves[side].size)
	var column := half.size.x * COLUMN
	var row := Rect2(half.position.x + (column if side == Teams.LEFT else 0.0), half.position.y,
			half.size.x - column, half.size.y)
	return row.grow(-half.size.y * AIR)


## The side each color stands on by the host's last looks.
func _picked() -> Array[int]:
	var sides: Array[int] = []
	var looks := client.looks() if client != null else null
	for color in Limits.PLAYER_COLORS:
		var mark := "" if looks == null else looks.picks.substr(color, 1)
		var side := int(mark) if mark.is_valid_int() else Teams.NO_SIDE
		sides.append(side if side == Teams.LEFT or side == Teams.RIGHT else Teams.NO_SIDE)
	return sides


func _show_heads() -> void:
	if client == null or client.looks() == null or _area.size.x <= 0.0:
		return
	var looks := client.looks()
	_own = looks.color
	var sides := _picked()
	for color in _heads.size():
		var moved := _side_of[color] != Teams.NO_SIDE and sides[color] != _side_of[color]
		_side_of[color] = sides[color]
		_heads[color].visible = sides[color] != Teams.NO_SIDE
		if not _heads[color].visible:
			continue
		var look := Heads.own(looks, client.seat()) if color == _own else Heads.held(looks, color)
		_heads[color].texture = Heads.for_look(look)
		if moved:
			_from[color] = Rect2(_heads[color].position, _heads[color].size)
			_hop[color] = 0.0
	for side in 2:
		_lay_out_row(side)


## This player's head first and large, the others after it, the row centered in its half.
func _lay_out_row(side: int) -> void:
	var colors: Array[int] = []
	for color in _heads.size():
		if _side_of[color] == side:
			colors.insert(0 if color == _own else colors.size(), color)
	var row := _row(side)
	var large := row.size.y
	var total := 0.0
	for color in colors:
		total += large if color == _own else large * OTHER_HEAD
	# With room for this player and one more, so that a head is as large on either side.
	var scale_to := minf(1.0, row.size.x / maxf(total, large * (1.0 + OTHER_HEAD)))
	var foot := row.get_center().y + large * scale_to / 2.0
	var at := row.get_center().x - total * scale_to / 2.0
	for color in colors:
		var edge := (large if color == _own else large * OTHER_HEAD) * scale_to
		_rest[color] = Rect2(at, foot - edge, edge, edge)
		at += edge
		_put_head(color)


func _put_head(color: int) -> void:
	var to := _rest[color]
	var gone := _hop[color]
	var at := to
	if gone < 1.0:
		at = Rect2(_from[color].position.lerp(to.position, gone), _from[color].size.lerp(to.size, gone))
		at.position.y -= sin(PI * gone) * to.size.y * HOP_ARC
	if _nod_s[color] > 0.0:
		at.position.y += absf(sin(TAU * (NOD_S - _nod_s[color]) / NOD_S)) * to.size.y * NOD_DEPTH
	_heads[color].position = at.position
	_heads[color].size = at.size


## The half this player stands in is the chosen one.
func _mark() -> void:
	var mine := _side_of[_own] if _own >= 0 else Teams.NO_SIDE
	for side in 2:
		Parts.mark(_halves[side], side == mine, _area.size.y)


## A side that is full, or one this player cannot leave their own side for, takes no more: its heads nod. The tap is
## asked all the same, as two who both ask trade places.
func _on_half(side: int) -> void:
	var mine := _side_of[_own] if _own >= 0 else Teams.NO_SIDE
	if client == null or side == mine or mine == Teams.NO_SIDE:
		return
	var there := _side_of.count(side)
	var here := _side_of.count(mine)
	if there >= maxi(Teams.MOST_A_SIDE, ceili((there + here) / 2.0)) or here <= 1:
		for color in _heads.size():
			if _side_of[color] == side:
				_nod_s[color] = NOD_S
	client.ask(Message.WHAT_PICK % side, _turn)


func _on_ready_pressed() -> void:
	client.ask(Message.WHAT_UNREADY if _ready_told else Message.WHAT_READY, _turn)


func _on_start_pressed() -> void:
	client.ask(Message.WHAT_START, _turn)


func _on_shown() -> void:
	if is_visible_in_tree():
		refresh()
		_go.grab_focus()


func _draw_tv(side: int) -> void:
	var tv := _tvs[side]
	var high := tv.size.y * (1.0 - TV_STAND.y)
	var frame := tv.size.y * TV_FRAME
	tv.draw_rect(Rect2(0, 0, tv.size.x, high), Style.INK)
	var screen := Rect2(frame, frame, tv.size.x - frame * 2.0, high - frame * 2.0)
	tv.draw_rect(screen, SCREEN_BACK)
	var stand := Vector2(tv.size.y * TV_STAND.x, tv.size.y * TV_STAND.y)
	tv.draw_rect(Rect2((tv.size.x - stand.x) / 2.0, high, stand.x, stand.y), Style.INK)
	var gap := tv.size.y * BOARD_GAP
	var edge := minf(screen.size.y - gap, (screen.size.x - gap * 3.0) / 2.0)
	var left := screen.get_center().x - edge - gap / 2.0
	for board in 2:
		var at := Vector2(left + (edge + gap) * board, screen.get_center().y - edge / 2.0)
		tv.draw_rect(Rect2(at, Vector2(edge, edge)), Parts.CHOSEN_FILL if board == side else BOARD_OFF)
