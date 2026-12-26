## The card over one board of the big screen's Shape Race: the side's word (none with one board), how many pieces are
## in place, and the heads of who builds there. It is made once a match and writes only what changed.
extends Panel

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

const WORDS: Array[String] = ["Left", "Right"]
## The room at the card's ends and between its parts, in text sizes.
const PAD := 0.35
const GAP := 0.4
## A head's side as a share of the card's height, and how far the next one stands, in head sides: they overlap a
## little, as a group, so that a side of three fits beside its word and count.
const HEAD_HIGH := 0.9
const HEAD_STEP := 0.65

var _word: Label
var _count := Style.label("", Style.number_font(), 16)
var _heads: Array[TextureRect] = []
var _room := Rect2()
var _px := 0
var _high := 0.0


## `side` from the left; `with_word` when there are two boards; `heads` is how many build there.
func _init(side: int, with_word: bool, heads: int) -> void:
	name = "Side%d" % side
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word = Parts.line("Word%d" % side, WORDS[side] if with_word else "")
	add_child(_word)
	_count.name = "Count%d" % side
	add_child(_count)
	for i in heads:
		var head := TextureRect.new()
		head.name = "Head%d" % i
		head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(head)
		_heads.append(head)


## `room` is the layout's place for the words, `px` the text's size, `high` the safe height.
func lay_out(room: Rect2, px: int, high: float) -> void:
	_room = room
	_px = px
	_high = high
	_word.add_theme_font_size_override("font_size", px)
	_count.add_theme_font_size_override("font_size", px)
	add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	_arrange()


## `count` as "3/9"; `heads` in the side's order.
func show_side(count: String, heads: Array[Texture2D]) -> void:
	var changed := _count.text != count
	_count.text = count
	for i in _heads.size():
		_heads[i].texture = heads[i]
	if changed:
		_arrange()


# The card is as wide as what is on it, its middle on the room's middle.
func _arrange() -> void:
	if _px == 0:
		return
	var head := floorf(_room.size.y * HEAD_HIGH)
	var step := roundf(head * HEAD_STEP)
	var gap := roundf(_px * GAP)
	var pad := roundf(_px * PAD)
	var wide := pad * 2.0
	for label: Label in [_word, _count]:
		if label.text != "":
			Style.fit(label)
			wide += label.size.x + gap
	wide += head + step * (_heads.size() - 1) if not _heads.is_empty() else -gap
	size = Vector2(wide, _room.size.y)
	position = Vector2(roundf(_room.get_center().x - wide / 2.0), _room.position.y)
	var x := pad
	for label: Label in [_word, _count]:
		if label.text != "":
			label.position = Vector2(x, roundf((size.y - label.size.y) / 2.0))
			x += label.size.x + gap
	for one in _heads:
		one.size = Vector2(head, head)
		one.position = Vector2(x, roundf((size.y - head) / 2.0))
		x += step
