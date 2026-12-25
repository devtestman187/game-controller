## The "Color help" card of Settings: its name and one large button a choice, each with its words and its eight colors
## as dots a child can point at. The chosen one has the chosen card's frame and a check mark, so that it is told apart
## without color. It holds no setting: the page says which is chosen, and hears what was pressed.
extends Panel

## A choice was pressed: its set number.
signal picked(set_number: int)

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Row := preload("res://scripts/party/screens/more_row.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

const TITLE_WORDS := "Color help"
## By set number.
const WORDS: Array[String] = ["Off", "Red-green", "Blue-yellow"]
const PLAYERS := 8
## The room above and below a low line's buttons, inside the card's border, as a share of the safe height, and between
## two buttons as a share of the card's width.
const PAD := 0.004
const GAP := 0.012
## Inside a button: the room between words and dots as a share of the safe height, and the widest a dot's place may be.
const LINE_GAP := 0.004
const CELL_MOST := 0.1
## A dot's and its ink line's radius as shares of its place.
const DOT := 0.4
const DOT_LINE := 0.05
## The check mark: its box as a share of the words' height, its strokes in points of that box and their width.
const TICK_SIDE := 0.8
## The room the mark takes before the words, as a share of its box: the box and a space.
const TICK_ROOM := 1.25
const TICK: PackedVector2Array = [Vector2(0.1, 0.55), Vector2(0.4, 0.85), Vector2(0.92, 0.18)]
const TICK_WIDE := 0.16
## The meta of a button's dots that says how large they came out, for the tests.
const DOT_META := &"dot_px"

## By set number.
var buttons: Array[Button] = []

var _title: Label
var _chosen := 0
var _high := 0.0


func _init() -> void:
	name = "Row_color_help"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = Style.label(TITLE_WORDS, Style.title_font(), 16)
	_title.name = "ColorHelpTitle"
	add_child(_title)
	for set_number in WORDS.size():
		_add_choice(set_number)


## Marks that set as the chosen one.
func put(set_number: int) -> void:
	_chosen = set_number
	_show()


## The button a remote starts on: the chosen one.
func chosen() -> Button:
	return buttons[_chosen]


## title_beside: the card is a low line, with its name left of the choices; else the name stands over them.
func lay_out(rect: Rect2, area: Rect2, title_beside: bool) -> void:
	position = rect.position
	size = rect.size
	_high = area.size.y
	add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(_high), _high))
	# A low line is two cards wide: half the share keeps its buttons as far in as a card's. A tall card has room to
	# breathe above and below.
	var side := rect.size.x * Row.SIDE * (0.5 if title_beside else 1.0)
	# A chosen button's thick frame must not run into the card's own border.
	var pad := Parts.edge_px(_high) + _high * PAD if title_beside else _high * Row.PAD_UNDER
	_title.add_theme_font_size_override("font_size", int(_high * Row.NAME_TEXT))
	Style.fit(_title)
	var room := Rect2(side, pad, rect.size.x - side * 2.0, rect.size.y - pad * 2.0)
	if title_beside:
		_title.position = Vector2(side, (rect.size.y - _title.size.y) / 2.0)
		room = room.grow_side(SIDE_LEFT, -(_title.size.x + side))
	else:
		_title.position = Vector2((rect.size.x - _title.size.x) / 2.0, pad)
		room = room.grow_side(SIDE_TOP, -_title.size.y)
	var gap := rect.size.x * GAP
	var wide := (room.size.x - gap * (buttons.size() - 1)) / buttons.size()
	for i in buttons.size():
		var at := Vector2(room.position.x + (wide + gap) * i, room.position.y)
		Parts.place(buttons[i], Rect2(at, Vector2(wide, room.size.y)), Row.CHOICE_TEXT, area)
		_lay_out_choice(buttons[i])
	_show()


func _add_choice(set_number: int) -> void:
	var b := Parts.button("color_help_%d" % set_number, "")
	b.pressed.connect(func() -> void: picked.emit(set_number))
	add_child(b)
	buttons.append(b)
	var words := Style.label(WORDS[set_number], Style.title_font(), 16)
	words.name = "Words"
	b.add_child(words)
	var tick := Control.new()
	tick.name = "Tick"
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.draw.connect(_draw_tick.bind(tick))
	b.add_child(tick)
	var dots := Control.new()
	dots.name = "Dots"
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots.bind(dots, set_number))
	b.add_child(dots)


## Words over the dots, the two centered in the button inside the widest frame; _center_words sets the words sideways.
## The dots stand in one line or two, whichever makes them larger.
func _lay_out_choice(b: Button) -> void:
	var words := b.get_node("Words") as Label
	var tick := b.get_node("Tick") as Control
	var dots := b.get_node("Dots") as Control
	var frame_px := roundf(_high * Parts.FOCUS_SHARE)
	var inner := Rect2(Vector2.ZERO, b.size).grow(-frame_px)
	words.add_theme_font_size_override("font_size", int(_high * Row.CHOICE_TEXT))
	Style.fit(words)
	var line := words.size.y
	var gap := _high * LINE_GAP
	var low := inner.size.y - line - gap
	var cell := 0.0
	var columns := PLAYERS
	for wanted: int in [PLAYERS, PLAYERS >> 1]:
		var fits := minf(inner.size.x / wanted, low / ceili(float(PLAYERS) / wanted))
		fits = minf(fits, _high * CELL_MOST)
		if fits > cell:
			cell = fits
			columns = wanted
	var block := Vector2(columns, ceili(float(PLAYERS) / columns)) * cell
	var top := inner.position.y + (inner.size.y - line - gap - block.y) / 2.0
	tick.position.y = top + line * (1.0 - TICK_SIDE) / 2.0
	words.position.y = top
	dots.position = Vector2(inner.get_center().x - block.x / 2.0, top + line + gap)
	dots.size = block
	dots.set_meta(DOT_META, cell * DOT * 2.0)
	dots.queue_redraw()


func _show() -> void:
	if _high <= 0.0:
		return
	for i in buttons.size():
		Parts.mark(buttons[i], i == _chosen, _high)
		(buttons[i].get_node("Tick") as Control).visible = i == _chosen
		_center_words(buttons[i], i == _chosen)


## Over the middle of the dots: the words alone, or the check mark and the words together when chosen.
func _center_words(b: Button, marked: bool) -> void:
	var words := b.get_node("Words") as Label
	var tick := b.get_node("Tick") as Control
	# A hidden mark has no size, so that it takes no room beside long words.
	tick.size = Vector2.ONE * words.size.y * TICK_SIDE if marked else Vector2.ZERO
	var mark_room := tick.size.x * TICK_ROOM
	words.position.x = b.size.x / 2.0 - (mark_room + words.size.x) / 2.0 + mark_room
	tick.position.x = words.position.x - mark_room
	tick.queue_redraw()


func _draw_tick(tick: Control) -> void:
	tick.draw_polyline(Transform2D.IDENTITY.scaled(tick.size) * TICK, Style.INK, tick.size.y * TICK_WIDE, true)


func _draw_dots(dots: Control, set_number: int) -> void:
	var cell: float = dots.get_meta(DOT_META, 0.0) / (DOT * 2.0)
	if cell <= 0.0:
		return
	var columns := roundi(dots.size.x / cell)
	for i in PLAYERS:
		var at := Vector2(i % columns + 0.5, floorf(float(i) / columns) + 0.5) * cell
		dots.draw_circle(at, cell * (DOT + DOT_LINE), Style.INK, true, -1.0, true)
		dots.draw_circle(at, cell * (DOT - DOT_LINE), PlayerColors.of_set(set_number, i), true, -1.0, true)
