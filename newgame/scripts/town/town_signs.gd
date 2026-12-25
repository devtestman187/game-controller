## The flat signs over the town, from plain data and the camera: each player's name card, "+2" for rewards without
## room, the away sign, and the crown over a leader's toy. All flat, so they add no triangles. Children are named
## "Card0", "More0", "Away0", "Crown0" after their lot.
extends Control

const Style := preload("res://scripts/style.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const SignData := preload("res://scripts/town/town_sign_data.gd")
const Card := preload("res://scripts/town/town_sign_card.gd")
const Chip := preload("res://scripts/town/town_sign_chip.gd")
const Places := preload("res://scripts/town/town_sign_places.gd")
const Step := preload("res://scripts/town/town_step.gd")
const AwaySign := preload("res://scripts/party/screens/away_sign.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
## The top of the tallest toy's hat over its feet, in the toy's units, and the height of its chest.
const TOY_HIGH_UNITS := 4.0
const CHEST_UNITS := 1.1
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
## The crown's width and height in text sizes.
const CROWN := Vector2(2.0, 1.45)

## How often the signs were written: it stays while nothing changes.
var writes := 0

var _shown: Array = []
## The cards' text size, which the small signs share.
var _px := 0
## What the placed signs take, and where the crowns want to be: from one step to the next.
var _taken: Array[Rect2] = []
var _crowns: Array[Rect2] = []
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
	var out: Array[Step] = [Step.new("signs", _begin.bind(shown, layout, eye, Vector2(above_px, below_px))), Step.new("name font", Card.load_name_font),
		Step.new("number font", Card.load_number_font)]
	for i in shown.size():
		if shown[i].taken:
			out.append(Step.new("card", _ready_card.bind(i, shown[i])))
	out.append(Step.new("cards", _place_cards.bind(shown)))
	for i in shown.size():
		if shown[i].taken and shown[i].more > 0:
			out.append(Step.new("more", _more.bind(i, shown[i].more)))
	for i in shown.size():
		if shown[i].taken and shown[i].away:
			out.append(Step.new("away head", _ready_head.bind(shown[i].seat)))
			out.append(Step.new("away sign", _ready_away.bind(i, shown[i])))
			out.append(Step.new("away", _place_away.bind(i, shown[i])))
	for i in shown.size():
		if shown[i].taken and shown[i].leads:
			out.append(Step.new("crown", _place_crown.bind(i)))
	out.append(Step.new("signs", _end.bind(signs, layout, eye, above_px, below_px)))
	return out


func _state(signs: Array[SignData], layout: Layout, eye: Camera3D, above_px: float, below_px: float) -> Array:
	var state: Array = [get_viewport_rect().size, above_px, below_px, eye.global_transform, eye.fov, layout.count]
	for one in signs:
		state.append([one.taken, one.name, one.color, one.points, one.more, one.ready, one.leads, one.away])
	return state


# Hides the signs that are no longer wanted.
# Takes what the later steps place by. `kept` is what stays free above (x) and below (y).
func _begin(signs: Array[SignData], layout: Layout, eye: Camera3D, kept: Vector2) -> void:
	_shown = []
	size = get_viewport_rect().size
	_layout = layout
	_eye = eye
	_free = Rect2(0.0, kept.x, size.x, size.y - kept.x - kept.y)
	var wanted: Array[String] = []
	for i in signs.size():
		if not signs[i].taken:
			continue
		var has: Dictionary[String, bool] = {"Card": true, "More": signs[i].more > 0, "Away": signs[i].away,
			"Crown": signs[i].leads}
		for kind in has:
			if has[kind]:
				wanted.append("%s%d" % [kind, i])
	for child in get_children():
		if not wanted.has(String(child.name)):
			(child as Control).visible = false


func _end(signs: Array[SignData], layout: Layout, eye: Camera3D, above_px: float, below_px: float) -> void:
	_shown = _state(signs, layout, eye, above_px, below_px)
	writes += 1


# The gray head is painted the first time it is asked for.
func _ready_head(seat: int) -> void:
	Heads.of(seat, true)


# A new away sign with its player's head, unseen until it is placed.
func _ready_away(index: int, data: SignData) -> void:
	if has_node("Away%d" % index):
		return
	var sign := _child("Away%d" % index, AwaySign.new) as AwaySign
	sign.set_player(data.seat, data.name)
	sign.visible = false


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
	# Where the crowns want to be: the cards' row is not for "+2" where that would push a crown out.
	_crowns.clear()
	for i in signs.size():
		if signs[i].taken and signs[i].leads:
			_crowns.append(_crown_rect(_layout.lots[i], _eye))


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
		if _is_new(cards[i], [one.name, one.points, one.color, one.ready, _px]):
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


# The away sign on the toy's chest, lifted clear of what is there. It stays on its own lot: it may only move up and
# down there, or it covers a neighbor's things.
func _place_away(index: int, data: SignData) -> void:
	var at := _layout.lots[index]
	var chest := at.toy + Vector3.UP * CHEST_UNITS * at.toy_scale
	var column := _column(_layout, index, _eye, _free, chest)
	var room := column.size.x - 2.0 * Places.GAP_PX
	_settle(_away(index, data, room), _eye.unproject_position(chest), column)


func _place_crown(index: int) -> void:
	var crown := _child("Crown%d" % index, PlayerMark.new) as PlayerMark
	var at := Places.clear_of(_crown_rect(_layout.lots[index], _eye), _taken, _free)
	if crown.size != at.size or not crown.has_meta("shown"):
		crown.size = at.size
		crown.show_mark(RowPlayer.Mark.CROWN)
		crown.set_meta("shown", true)
	_show_at(crown, at.position)
	_taken.append(at)


# The strip of the screen between the lot's two fences, both where the toy stands and where its newest reward does:
# the view narrows toward the back, so the inner edge of the two is taken on each side.
func _column(layout: Layout, index: int, eye: Camera3D, free: Rect2, chest: Vector3) -> Rect2:
	var lot := layout.lots[index]
	var left := free.position.x
	var right := free.end.x
	for at: Vector3 in [chest, lot.newest]:
		var side := Vector3(layout.apart * 0.5, 0, 0)
		var middle := Vector3(lot.middle_x, at.y, at.z)
		left = maxf(left, eye.unproject_position(middle - side).x)
		right = minf(right, eye.unproject_position(middle + side).x)
	return Rect2(left, free.position.y, maxf(right - left, 0.0), free.size.y)


# Right over the toy's hat.
func _crown_rect(lot: Layout.Lot, eye: Camera3D) -> Rect2:
	var foot := eye.unproject_position(lot.toy + Vector3.UP * TOY_HIGH_UNITS * lot.toy_scale)
	var box := CROWN * _px
	return Rect2(foot - Vector2(box.x * 0.5, box.y), box)


# "+2" goes beside its card in the cards' row, where it covers no reward. A crowded row has no room: then at its own
# spot.
func _more(index: int, count: int) -> void:
	var chip := _child("More%d" % index, Chip.new) as Chip
	if _is_new(chip, [count, _px]):
		chip.set_words("+%d" % count, _px)
	var spot := _eye.unproject_position(_layout.lots[index].more)
	var card := get_node("Card%d" % index) as Control
	var row := Rect2(Vector2(spot.x, card.get_rect().get_center().y) - chip.size * 0.5, chip.size)
	var used := _taken + _crowns
	var clear := Places.clear_of(row, used, _free) == row
	var at := Places.clear_of(Rect2((row.get_center() if clear else spot) - chip.size * 0.5, chip.size), used, _free)
	_show_at(chip, at.position.round())
	_taken.append(chip.get_rect())


# The game's own away sign: the gray head with "<name> is away" on one or two lines, or the head alone where the words
# are wider than the lot.
func _away(index: int, data: SignData, room: float) -> AwaySign:
	var sign := _child("Away%d" % index, AwaySign.new) as AwaySign
	if not _is_new(sign, [data.seat, data.name, _px, room]):
		return sign
	sign.set_player(data.seat, data.name)
	var box := StyleBoxFlat.new()
	box.bg_color = Style.PAPER
	box.border_color = Style.INK
	box.set_border_width_all(maxi(1, roundi(_px * Chip.EDGE)))
	box.set_corner_radius_all(roundi(_px * Chip.PAD_SIDE))
	sign.set_look(box, _px)
	for lines: int in [1, 2, 0]:
		sign.arrange(lines)
		if sign.size.x <= room:
			break
	return sign


# Shows a small sign around `middle`, lifted clear of what is already there.
func _settle(sign: Control, middle: Vector2, free: Rect2) -> void:
	var at := Places.clear_of(Rect2(middle - sign.size * 0.5, sign.size), _taken, free)
	_show_at(sign, at.position.round())
	_taken.append(at)


# The child of that name, made the first time it is asked for.
func _child(called: String, make: Callable) -> Control:
	var node := get_node_or_null(called) as Control
	if node == null:
		node = make.call()
		node.name = called
		add_child(node)
	return node
