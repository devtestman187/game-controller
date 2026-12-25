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
const AwaySign := preload("res://scripts/party/screens/away_sign.gd")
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


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `signs` in the order of the layout's lots. `above_px` and `below_px` are kept free of signs, as the camera was told.
## `eye` must already stand where the layout's camera puts it, in the same viewport as these signs.
func show_signs(signs: Array[SignData], layout: Layout, eye: Camera3D, above_px: float, below_px: float) -> void:
	var screen := get_viewport_rect().size
	var state: Array = [screen, above_px, below_px, eye.global_transform, eye.fov, layout.count]
	for one in signs:
		state.append([one.taken, one.name, one.color, one.points, one.more, one.ready, one.leads, one.away])
	if state == _shown:
		return
	_shown = state
	writes += 1
	size = screen
	for child in get_children():
		(child as Control).visible = false
	var free := Rect2(0.0, above_px, screen.x, screen.y - above_px - below_px)
	var count := mini(signs.size(), layout.lots.size())
	var taken: Array[Rect2] = []
	_px = _place_cards(signs.slice(0, count), layout, eye, free, taken)
	_place_small(signs.slice(0, count), layout, eye, free, taken)


# The largest text at which no card covers another, in one row if it stays large, else in two. Returns that size and
# adds the cards' boxes to `taken`.
func _place_cards(signs: Array[SignData], layout: Layout, eye: Camera3D, free: Rect2, taken: Array[Rect2]) -> int:
	var spots: Array[Vector2] = []
	var cards: Array[Card] = []
	for i in signs.size():
		spots.append(eye.unproject_position(layout.lots[i].card))
		var card: Card = null
		if signs[i].taken:
			card = _child("Card%d" % i, Card.new) as Card
			card.set_player(signs[i])
		cards.append(card)
	var high := get_viewport_rect().size.y
	var floor_px := PHONE_FLOOR_PX if high < PHONE_UNDER_PX else ceili(high * FLOOR_SHARE)
	var px := floor_px
	var rects: Array[Rect2] = []
	for rows: int in [1, 2]:
		var least := ceili(floor_px * ONE_ROW_OVER_FLOOR) if rows == 1 else floor_px
		# Two rows are a crowd: larger text there would leave no place for the small signs.
		var large := floor_px * MOST_OVER_FLOOR if rows == 1 else float(floor_px + 2)
		var most := maxi(roundi(large), roundi(high * MOST_SHARE))
		for tried in range(most, least - 1, -1):
			px = tried
			rects = Places.cards(_sizes(cards, px), spots, free, rows)
			if Places.fits(rects, free):
				return _arrange(cards, rects, px, taken)
	# No size fits: the two rows at the floor are the best there is.
	return _arrange(cards, rects, px, taken)


func _sizes(cards: Array[Card], px: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for card in cards:
		out.append(card.size_at(px) if card != null else Vector2.ZERO)
	return out


func _arrange(cards: Array[Card], rects: Array[Rect2], px: int, taken: Array[Rect2]) -> int:
	for i in cards.size():
		if cards[i] != null:
			cards[i].arrange(px)
			cards[i].position = rects[i].position.round()
			cards[i].visible = true
			taken.append(cards[i].get_rect())
	return px


# "+2" beside the card, the away sign on the toy's chest and the crown on its hat, each lifted clear of what is there.
func _place_small(signs: Array[SignData], layout: Layout, eye: Camera3D, free: Rect2, taken: Array[Rect2]) -> void:
	# Where the crowns want to be: the cards' row is not for "+2" where that would push a crown out.
	var crowns: Array[Rect2] = []
	for i in signs.size():
		if signs[i].taken and signs[i].leads:
			crowns.append(_crown_rect(layout.lots[i], eye))
	for i in signs.size():
		if signs[i].taken and signs[i].more > 0:
			_more(i, signs[i].more, eye.unproject_position(layout.lots[i].more), free, taken + crowns)
			taken.append((get_node("More%d" % i) as Control).get_rect())
	for i in signs.size():
		if signs[i].taken and signs[i].away:
			var chest := layout.lots[i].toy + Vector3.UP * CHEST_UNITS * layout.lots[i].toy_scale
			# The sign stays on its own lot: it may only move up and down there, or it covers a neighbor's things.
			var column := _column(layout, i, eye, free, chest)
			var room := column.size.x - 2.0 * Places.GAP_PX
			_settle(_away(i, signs[i], room), eye.unproject_position(chest), column, taken)
	for i in signs.size():
		if signs[i].taken and signs[i].leads:
			var crown := _child("Crown%d" % i, PlayerMark.new) as PlayerMark
			var at := Places.clear_of(_crown_rect(layout.lots[i], eye), taken, free)
			crown.position = at.position
			crown.size = at.size
			crown.show_mark(RowPlayer.Mark.CROWN)
			crown.visible = true
			taken.append(at)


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


# "+2" goes in the cards' row, where it covers no reward. A crowded row has no room: then at its own spot. `used` is a
# copy of what is taken, so the caller adds the sign's own box.
func _more(index: int, count: int, spot: Vector2, free: Rect2, used: Array[Rect2]) -> void:
	var chip := _chip("More%d" % index, "+%d" % count)
	var card := get_node("Card%d" % index) as Control
	var row := Rect2(Vector2(spot.x, card.get_rect().get_center().y) - chip.size * 0.5, chip.size)
	var clear := Places.clear_of(row, used, free) == row
	_settle(chip, row.get_center() if clear else spot, free, used)


# The game's own away sign: the gray head with "<name> is away" on one or two lines, or the head alone where the words
# are wider than the lot.
func _away(index: int, data: SignData, room: float) -> AwaySign:
	var sign := _child("Away%d" % index, AwaySign.new) as AwaySign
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


func _chip(called: String, words: String) -> Chip:
	var chip := _child(called, Chip.new) as Chip
	chip.set_words(words, _px)
	return chip


# Shows a small sign around `middle`, lifted clear of what is already there.
func _settle(sign: Control, middle: Vector2, free: Rect2, taken: Array[Rect2]) -> void:
	var at := Places.clear_of(Rect2(middle - sign.size * 0.5, sign.size), taken, free)
	sign.position = at.position.round()
	sign.visible = true
	taken.append(at)


# The child of that name, made the first time it is asked for.
func _child(called: String, make: Callable) -> Control:
	var node := get_node_or_null(called) as Control
	if node == null:
		node = make.call()
		node.name = called
		add_child(node)
	return node
