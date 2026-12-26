## The flat signs over the town, from plain data and the camera: each player's name card, which says who is away, and
## "+2" for rewards without room. All flat, so they add no triangles. Children are named "Card0", "More0" after their
## lot.
extends Control

const Layout := preload("res://scripts/town/town_layout.gd")
const SignData := preload("res://scripts/town/town_sign_data.gd")
const Card := preload("res://scripts/town/town_sign_card.gd")
const Chip := preload("res://scripts/town/town_sign_chip.gd")
const Places := preload("res://scripts/town/town_sign_places.gd")
const End := preload("res://scripts/town/town_end.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
## Below this screen height it is a phone, with its own floor for text (the readability check's numbers).
const PHONE_UNDER_PX := 600.0
const PHONE_FLOOR_PX := 14
const FLOOR_SHARE := 0.025
## The largest text, where there is room: this share of the screen's height, and on a small screen this much over the
## floor.
const MOST_SHARE := 0.042
const MOST_OVER_FLOOR := 1.5
## One row is kept only while its text is this much over the floor; else two rows with larger text read better.
const ONE_ROW_OVER_FLOOR := 1.25
## At the end, a card moved further from its own toy than this share of the screen's height is another's to the eye:
## the text gets smaller first.
const CARD_STRAY := 0.2

## Kept free of signs at the left (x) and right (y) edge of the screen, in px. Set before the signs' steps are made.
var sides := Vector2.ZERO
## How often the signs were written: it stays while nothing changes.
var writes := 0

var _shown: Array = []
## The cards' text size, which the small signs share.
var _px := 0
## What the placed signs take: from one step to the next.
var _taken: Array[Rect2] = []
var _layout: Layout
var _eye: Camera3D
## The screen less what is kept free above and below.
var _free := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## All at once. `signs` in the order of the layout's lots. `above_px` and `below_px` are kept free of signs, as the
## camera was told. `eye` must stand where the layout's camera puts it, in the same viewport as these signs, when this
## is called.
func show_signs(signs: Array[SignData], layout: Layout, eye: Camera3D, above_px: float, below_px: float) -> void:
	if _state(signs, layout, eye, above_px, below_px) == _shown:
		return
	for step in steps(signs, layout, eye, above_px, below_px):
		step.run.call()


## False while a list of steps has begun and not ended.
func is_whole() -> bool:
	return not _shown.is_empty()


## The same as small steps, one sign each, to be run in order. A sign that says the same at the same place is not
## written. `eye` need only stand right when the steps run.
func steps(signs: Array[SignData], layout: Layout, eye: Camera3D, above_px: float, below_px: float) -> Array[Step]:
	var shown := signs.slice(0, mini(signs.size(), layout.lots.size()))
	var out: Array[Step] = [Step.new("signs", _begin.bind(shown, layout, eye, Vector2(above_px, below_px)), true),
		Step.new("name font", Card.load_name_font), Step.new("number font", Card.load_number_font)]
	for i in shown.size():
		if shown[i].taken and shown[i].away:
			out.append(Step.new("away head", _ready_head.bind(shown[i])))
	for i in shown.size():
		if shown[i].taken:
			out.append(Step.new("card", _ready_card.bind(i, shown[i])))
	out.append(Step.new("cards", _place_cards.bind(shown), true))
	for i in shown.size():
		if shown[i].taken and shown[i].more > 0:
			out.append(Step.new("more", _more.bind(i, shown[i].more), true))
	out.append(Step.new("signs", _end.bind(signs, layout, eye, above_px, below_px), true))
	return out


func _state(signs: Array[SignData], layout: Layout, eye: Camera3D, above_px: float, below_px: float) -> Array:
	var state: Array = [get_viewport_rect().size, above_px, below_px, sides, eye.global_transform, eye.fov,
		layout.count, PlayerColors.active()]
	for one in signs:
		state.append([one.taken, one.name, one.color, one.points, one.more, one.ready, one.away, one.hat, one.animal,
			one.face])
	return state


# Hides the signs that are no longer wanted.
# Takes what the later steps place by. `kept` is what stays free above (x) and below (y).
func _begin(signs: Array[SignData], layout: Layout, eye: Camera3D, kept: Vector2) -> void:
	_shown = []
	size = get_viewport_rect().size
	_layout = layout
	_eye = eye
	_free = Rect2(sides.x, kept.x, size.x - sides.x - sides.y, size.y - kept.x - kept.y)
	var wanted: Array[String] = []
	for i in signs.size():
		if not signs[i].taken:
			continue
		wanted.append("Card%d" % i)
		if signs[i].more > 0:
			wanted.append("More%d" % i)
	for child in get_children():
		if not wanted.has(String(child.name)):
			(child as Control).visible = false


func _end(signs: Array[SignData], layout: Layout, eye: Camera3D, above_px: float, below_px: float) -> void:
	_shown = _state(signs, layout, eye, above_px, below_px)
	writes += 1


# The gray head is painted the first time it is asked for.
func _ready_head(data: SignData) -> void:
	Heads.for_look(data.head_look(), true)


# A new card is made, filled and measured, unseen until it is placed: the first use of its fonts is its own.
func _ready_card(index: int, data: SignData) -> void:
	if has_node("Card%d" % index):
		return
	var card := _child("Card%d" % index, Card.new) as Card
	card.visible = false
	card.set_player(data)
	card.size_at(_floor_px())


func _floor_px() -> int:
	var high := get_viewport_rect().size.y
	return PHONE_FLOOR_PX if high < PHONE_UNDER_PX else ceili(high * FLOOR_SHARE)


# The largest text at which no card covers another, in one row if it stays large, else in two.
func _place_cards(signs: Array[SignData]) -> void:
	if _layout.end != null:
		_place_end_cards(signs)
		return
	var spots: Array[Vector2] = []
	var cards: Array[Card] = []
	for i in signs.size():
		spots.append(_eye.unproject_position(_layout.lots[i].card))
		var card: Card = null
		if signs[i].taken:
			card = _child("Card%d" % i, Card.new) as Card
			card.set_player(signs[i])
		cards.append(card)
	var high := get_viewport_rect().size.y
	var floor_px := _floor_px()
	var px := floor_px
	var rects: Array[Rect2] = []
	var fits := false
	for rows: int in [1, 2]:
		var least := ceili(floor_px * ONE_ROW_OVER_FLOOR) if rows == 1 else floor_px
		# Two rows are a crowd: larger text there would leave no place for the small signs.
		var large := floor_px * MOST_OVER_FLOOR if rows == 1 else float(floor_px + 2)
		var most := maxi(roundi(large), roundi(high * MOST_SHARE))
		for tried in range(most, least - 1, -1):
			px = tried
			rects = Places.cards(_sizes(cards, px), spots, _free, rows)
			fits = Places.fits(rects, _free)
			if fits:
				break
		# No size fits: the two rows at the floor are the best there is.
		if fits:
			break
	_px = px
	_arrange(signs, cards, rects)


# At the end of the party: each champion's card just under their own feet, the others under their toys at home,
# clear of the champions and of every face. The text is as large as lets all of them stand so.
func _place_end_cards(signs: Array[SignData]) -> void:
	var end := _layout.end
	var order: Array[int] = []
	var spots: Array[Vector2] = []
	for k in end.won.size():
		order.append(end.won[k])
		spots.append(_eye.unproject_position(end.feet[k] + Vector3(0, 0, End.CARD_AHEAD * end.scale)))
	# Under their toys and under the front of every newest reward, so that they are level with each other.
	var under := 0.0
	for reward in end.newest:
		under = maxf(under, reward.end.y + Places.GAP_PX)
	for i in end.others:
		order.append(i)
		var spot := _eye.unproject_position(_layout.lots[i].toy)
		spots.append(Vector2(spot.x, maxf(spot.y, under)))
	var cards: Array[Card] = []
	cards.resize(signs.size())
	for i in order:
		cards[i] = _child("Card%d" % i, Card.new) as Card
		cards[i].set_player(signs[i])
	var ordered: Array[Card] = []
	for i in order:
		ordered.append(cards[i])
	var rects := _hang(ordered, spots, end)
	var placed: Array[Rect2] = []
	placed.resize(signs.size())
	for k in order.size():
		placed[order[k]] = rects[k]
	_arrange(signs, cards, placed)
	_taken.append_array(end.taken + end.faces)


# The places for the end's cards, the champions' first, at the largest text that lets all stand well; sets that size.
func _hang(cards: Array[Card], spots: Array[Vector2], end: End) -> Array[Rect2]:
	var taken: Array[Rect2] = end.taken + end.faces + end.newest
	# The page's title and corner button lie at the top: no card by a toy goes up there.
	taken.append(Rect2(0.0, 0.0, size.x, size.y * End.TITLE_SHARE))
	var high := get_viewport_rect().size.y
	var floor_px := _floor_px()
	var most := maxi(roundi(floor_px * MOST_OVER_FLOOR), roundi(high * MOST_SHARE))
	var rects: Array[Rect2] = []
	for rows: int in [1, 2]:
		for px in range(most, floor_px - 1, -1):
			_px = px
			rects = Places.hung(_sizes(cards, px), spots, Vector2i(end.won.size(), rows), _free, taken)
			if Places.fits(rects, _free) and Places.apart(rects, taken, end.won.size()) \
					and Places.within(rects, spots, high * CARD_STRAY):
				return rects
	# No size fits: two rows at the floor are the best there is.
	return rects


func _sizes(cards: Array[Card], px: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for card in cards:
		out.append(card.size_at(px) if card != null else Vector2.ZERO)
	return out


func _arrange(signs: Array[SignData], cards: Array[Card], rects: Array[Rect2]) -> void:
	_taken.clear()
	for i in cards.size():
		if cards[i] == null:
			continue
		var one := signs[i]
		if _is_new(cards[i], [one.name, one.points, one.color, one.ready, one.away, one.seat, one.hat, one.animal, one.face, _px,
				PlayerColors.active()]):
			cards[i].arrange(_px)
		_show_at(cards[i], rects[i].position.round())
		_taken.append(cards[i].get_rect())


# Whether `sign` must be written: it was last written with something else.
static func _is_new(sign: Control, words: Array) -> bool:
	if sign.has_meta("words") and sign.get_meta("words") == words:
		return false
	sign.set_meta("words", words)
	return true


static func _show_at(sign: Control, at: Vector2) -> void:
	if sign.position != at:
		sign.position = at
	sign.visible = true


# "+2" goes beside its card in the cards' row, where it covers no reward. A crowded row has no room: then at its own
# spot. A champion's card is out on the street, away from their rewards: theirs stays at its own spot.
func _more(index: int, count: int) -> void:
	var chip := _child("More%d" % index, Chip.new) as Chip
	if _is_new(chip, [count, _px]):
		chip.set_words("+%d" % count, _px)
	var spot := _eye.unproject_position(_layout.lots[index].more)
	var card := get_node("Card%d" % index) as Control
	var line := card.get_rect().get_center().y
	var room := _free
	if _layout.end != null and _layout.end.won.has(index):
		line = spot.y
		# Never out on the street again when the champion stands before that spot.
		room.end.y = _eye.unproject_position(_layout.end.feet[_layout.end.won.find(index)]).y
	var row := Rect2(Vector2(spot.x, line) - chip.size * 0.5, chip.size)
	var clear := Places.clear_of(row, _taken, room) == row
	var at := Places.clear_of(Rect2((row.get_center() if clear else spot) - chip.size * 0.5, chip.size), _taken, room)
	_show_at(chip, at.position.round())
	_taken.append(chip.get_rect())


# The child of that name, made the first time it is asked for.
func _child(called: String, make: Callable) -> Control:
	var node := get_node_or_null(called) as Control
	if node == null:
		node = make.call()
		node.name = called
		add_child(node)
	return node
