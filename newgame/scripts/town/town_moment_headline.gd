## The moment's words, "Ada won a trophy!" (a statue: "a statue"), on a white card by the winner's lot. It stands
## still from the new reward's drop until the camera leaves, and only fades in and out.
##
## It covers no sign and no winner's toy or new reward, wherever those get to meanwhile. Where there is such a place
## it covers no other toy or newest reward either. With several winners each
## has their own at their own lot; if one of them has no such place there are no words at all.
extends RefCounted

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const LotShow := preload("res://scripts/town/town_moment_lot.gd")
const Span := preload("res://scripts/town/town_moment_time.gd")
const Message := preload("res://scripts/join/message.gd")
const Style := preload("res://scripts/style.gd")

## Letters as a share of the screen's height: well over the name cards, so it is read first.
const TEXT_SHARE := 0.065
## Air between the card and what it must not cover, as a share of the height.
const GAP_SHARE := 0.015
## The card's rim around the words, as shares of the letter size.
const PAD := Vector2(0.55, 0.22)
const EDGE_PX := 3
const FADE_S := 0.4
## How often the toy and the reward are looked at to learn where they get to.
const LOOK_EVERY_S := 0.05


## What the cards are placed among, all in screen px.
class Around:
	## Each winner's toy and new reward together, and the reward alone.
	var owns: Array[Rect2] = []
	var rewards: Array[Rect2] = []
	## What no card may touch.
	var taken: Array[Rect2] = []
	## Where cards may be, and the air they keep.
	var room := Rect2()
	var gap := 0.0


var _cards: Array[Panel] = []


## With the camera and the signs standing where the moment holds them. `kept`: free above (x) and below (y).
## Poses the winners' lots on the way, so the moment must be posed again before it is seen.
func place(view: View, shows: Array[LotShow], winners: Array[int], lots: Array[ViewLot], kept: Vector2) -> void:
	var screen := view.get_viewport().get_visible_rect().size
	var around := _around(view, shows, winners, screen, kept)
	var bare := around.taken.duplicate()
	# First clear of everyone else too. Where that leaves no place, words over somebody are still better than none.
	around.taken.append_array(_standing(view, winners, lots))
	if not _place_all(view, winners, lots, around):
		around.taken = bare
		_place_all(view, winners, lots, around)


# A card for each winner, or none at all: false where one of them has no place.
func _place_all(view: View, winners: Array[int], lots: Array[ViewLot], around: Around) -> bool:
	var screen := view.get_viewport().get_visible_rect().size
	for k in winners.size():
		var card := _card(lots[winners[k]], winners[k], screen)
		if not _settle(card, k, around):
			card.free()
			drop()
			return false
		card.visible = false
		view.signs.add_child(card)
		_cards.append(card)
		around.taken.append(Rect2(card.position, card.size).grow(around.gap))
	return true


func pose(time_s: float) -> void:
	var alpha := Span.eased(time_s, Span.DROP_AT_S, FADE_S) - Span.eased(time_s, Span.BACK_AT_S - FADE_S, FADE_S)
	for card in _cards:
		card.modulate.a = alpha
		card.visible = alpha > 0.0


func drop() -> void:
	for card in _cards:
		card.get_parent().remove_child(card)
		card.free()
	_cards.clear()


static func _around(view: View, shows: Array[LotShow], winners: Array[int], screen: Vector2, kept: Vector2) -> Around:
	var out := Around.new()
	out.gap = screen.y * GAP_SHARE
	out.room = Rect2(out.gap, kept.x + out.gap, screen.x - 2.0 * out.gap,
		screen.y - kept.x - kept.y - 2.0 * out.gap)
	for k in winners.size():
		var swept := _swept(view, shows[k], winners[k])
		out.taken.append_array(swept)
		out.owns.append(swept[0].merge(swept[1]))
		out.rewards.append(swept[1])
	for sign: Control in view.signs.get_children():
		if sign.visible:
			out.taken.append(sign.get_global_rect())
	return out


# The toys and newest rewards of the players who did not win: they stand still, and no card may hide one either.
static func _standing(view: View, winners: Array[int], lots: Array[ViewLot]) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in lots.size():
		if lots[i].free or winners.has(i):
			continue
		for part: String in ["Toy", "Reward0"]:
			var node := view.get_node_or_null("Built/Lot%d/%s" % [i, part]) as Node3D
			if node != null and node.visible:
				out.append(_grown_over(Rect2(), view.camera, node))
	return out


# The screen boxes of all the toy, and the new reward, pass through while the words are up.
static func _swept(view: View, show: LotShow, lot: int) -> Array[Rect2]:
	var holder := view.get_node("Built/Lot%d" % lot) as Node3D
	var nodes: Array[Node3D] = [holder.get_node("Toy") as Node3D, holder.get_node("Reward0") as Node3D]
	var out: Array[Rect2] = []
	for node in nodes:
		out.append(Rect2())
	var time := Span.DROP_AT_S
	while time < Span.BACK_AT_S + LOOK_EVERY_S:
		show.pose(time)
		for i in nodes.size():
			if nodes[i].visible:
				out[i] = _grown_over(out[i], view.camera, nodes[i])
		time += LOOK_EVERY_S
	show.pose(0.0)
	return out


# `box` stretched over the corners of every mesh's own box; an empty one starts at the first corner.
static func _grown_over(box: Rect2, eye: Camera3D, node: Node3D) -> Rect2:
	var out := box
	var parts := node.find_children("*", "MeshInstance3D", true, false)
	parts.append(node)
	for part: Node in parts:
		var mesh := part as MeshInstance3D
		if mesh == null:
			continue
		for n in 8:
			var at := eye.unproject_position(mesh.global_transform * mesh.get_aabb().get_endpoint(n))
			out = Rect2(at, Vector2.ZERO) if out == Rect2() else out.expand(at)
	return out


## Who won what, from the lot's newest reward.
static func words_of(lot: ViewLot) -> String:
	if lot.rewards[lot.rewards.size() - 1].kind == Message.REWARD_STATUE:
		return "%s won a statue!" % lot.name
	return "%s won a trophy!" % lot.name


static func _card(lot: ViewLot, index: int, screen: Vector2) -> Panel:
	var px := roundi(screen.y * TEXT_SHARE)
	var card := Panel.new()
	card.name = "Headline%d" % index
	var box := StyleBoxFlat.new()
	box.bg_color = Style.CARD
	box.border_color = Style.INK
	box.set_border_width_all(EDGE_PX)
	box.set_corner_radius_all(roundi(px * 0.5))
	card.add_theme_stylebox_override("panel", box)
	var words := Style.label(words_of(lot),Style.title_font(), px)
	words.name = "Words"
	words.add_theme_constant_override("line_spacing", 0)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(words)
	return card


# One line, or else two with the name on top.
static func _set_lines(card: Panel, lines: int) -> void:
	var words := card.get_node("Words") as Label
	var text := words.text.replace("\n", " ")
	if lines == 2:
		var at := text.rfind(" won ")
		text = text.substr(0, at) + "\n" + text.substr(at + 1)
	words.text = text
	var px := words.get_theme_font_size("font_size")
	var need := words.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, px)
	words.size = need.ceil()
	words.position = (PAD * px).round()
	card.size = words.size + 2.0 * words.position


# Winner `k`'s card goes where it hides the least: at the top, else just above their lot, below it or at the bottom;
# at each height over the lot, else (a lone winner's) beside the reward. One line before two. False if nowhere.
static func _settle(card: Panel, k: int, around: Around) -> bool:
	var own := around.owns[k]
	var room := around.room
	for lines: int in [1, 2]:
		_set_lines(card, lines)
		var size := card.size
		if size.x > room.size.x:
			continue
		var xs: Array[float] = [own.get_center().x - size.x * 0.5]
		if around.owns.size() == 1:
			xs.append_array([around.rewards[k].position.x - around.gap - size.x, around.rewards[k].end.x + around.gap])
		else:
			xs.append_array(_outer_sides(k, size.x, around))
		var ys: Array[float] = [room.position.y, own.position.y - around.gap - size.y, own.end.y + around.gap,
			room.end.y - size.y]
		for y in ys:
			for x in xs:
				var spot := Rect2(Vector2(clampf(x, room.position.x, room.end.x - size.x), y).round(), size)
				if room.grow(1.0).encloses(spot) and _is_free(spot, around.taken) and _is_nearest(spot, k, around.owns):
					card.position = spot.position
					return true
	return false


# Among several winners a card may stand beside its own lot only where no other winner is on that side, so that it
# still says whose it is.
static func _outer_sides(k: int, width: float, around: Around) -> Array[float]:
	var own := around.owns[k]
	var centers: Array = around.owns.map(func(other: Rect2) -> float: return other.get_center().x)
	var out: Array[float] = []
	if own.get_center().x <= centers.min():
		out.append(own.position.x - around.gap - width)
	if own.get_center().x >= centers.max():
		out.append(own.end.x + around.gap)
	return out


static func _is_free(spot: Rect2, taken: Array[Rect2]) -> bool:
	return taken.all(func(other: Rect2) -> bool: return not spot.intersects(other))


# Nobody could take the words for another winner's.
static func _is_nearest(spot: Rect2, k: int, owns: Array[Rect2]) -> bool:
	var mine := absf(spot.get_center().x - owns[k].get_center().x)
	for j in owns.size():
		if j != k and absf(spot.get_center().x - owns[j].get_center().x) <= mine:
			return false
	return true
