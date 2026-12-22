## What lies flat over the big screen's party race. In the middle of the loop, off the road: the lap, the drivers'
## heads in place order, and the clock of the last call. The count takes their place at the start and the places card
## at the end. The page lays it out, calls refresh after the race has moved, and acts on the two signals.
extends Control

const RaceSession := preload("res://scripts/race/race_session.gd")
const Chip := preload("res://scripts/race/race_chip.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const Places := preload("res://scripts/race/race_party_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Style := preload("res://scripts/style.gd")

## A head in the strip, and the room round it, as shares of the safe height.
const HEAD_HIGH := 0.085
const GAP := 0.008
## The floor for a child's text: the room inside the loop holds no more.
const TEXT_HIGH := 0.05
## Smaller than the race for one's count, which may lie over the road: the most the ground above the lap holds.
const COUNT_HIGH := 0.09
## The count's box is tighter than a chip's, which leaves the room to its digits.
const COUNT_PAD := Vector2(0.2, 0.0)
## Where the free ground inside the loop is, from the screen's middle, in safe heights: the camera fits the loop by
## its height, so these hold on every screen shape. The middle of the column, and its top edge.
const ROOM_MIDDLE_X := -0.11
const ROOM_TOP := -0.175

signal again_pressed
signal back_pressed


## One head of the strip.
class Head extends TextureRect:
	## The car it shows now.
	var car := ""


var lap_chip := Chip.new()
var count_chip := Chip.new()
var call_chip := Chip.new()
var strip := Panel.new()
## Left to right: first place first.
var heads: Array[Head] = []
var card := Places.new()

var _safe := Rect2()
# The race shown, each of its cars' heads, and the values the texts were made from.
var _session: RaceSession
var _faces: Dictionary[String, Texture2D] = {}
var _rank_in_s := 0.0
var _go_left_s := 0.0
var _counting := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.name = "Strip"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Style.CARD
	box.set_corner_radius_all(12)
	strip.add_theme_stylebox_override("panel", box)
	for i in RaceSession.MAX_PLAYERS:
		var head := Head.new()
		head.name = "Head%d" % i
		head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(head)
		heads.append(head)
	count_chip.pad_share = COUNT_PAD
	for part: Control in [lap_chip, strip, count_chip, call_chip, card]:
		add_child(part)
	card.again_pressed.connect(again_pressed.emit)
	card.back_pressed.connect(back_pressed.emit)
	count_chip.hide()
	call_chip.hide()
	card.hide()


func lay_out(safe: Rect2) -> void:
	_safe = safe
	for chip: Chip in [lap_chip, call_chip]:
		chip.set_font_px(ceili(safe.size.y * TEXT_HIGH))
	count_chip.set_font_px(roundi(safe.size.y * COUNT_HIGH))
	card.lay_out(safe)
	_arrange()


## delta_s: the race time since the last call.
func refresh(session: RaceSession, delta_s: float) -> void:
	if session != _session:
		_start_over(session)
	if session.race_over():
		_show_card(session)
	else:
		_show_count(session.countdown_left_s(), delta_s)
		_show_standings(session, delta_s)
		_show_call(session.last_call_left_s())
	var middle := not card.visible and not count_chip.visible
	# The clock takes the lap's place: it starts when the leader is home, so the lap has nothing left to tell.
	lap_chip.visible = middle and not call_chip.visible
	# The heads stay up through the count and the clock: only the places card takes their place.
	strip.visible = not card.visible
	_arrange()


func _start_over(session: RaceSession) -> void:
	_session = session
	_rank_in_s = 0.0
	_go_left_s = 0.0
	_counting = false
	card.hide()
	_faces.clear()
	for look in PartyView.looks_of(session):
		_faces[look.id] = Face.paint(Kit.COLORS[look.color], look.hat)
	for head in heads:
		head.car = ""


# The lap and the order, asked for only so often: working them out each picture costs time and no child reads faster.
func _show_standings(session: RaceSession, delta_s: float) -> void:
	_rank_in_s -= delta_s
	if delta_s > 0.0 and _rank_in_s > RaceHud.TIMER_SLACK_S:
		return
	_rank_in_s = RaceHud.RANK_EVERY_S
	var order := session.places()
	lap_chip.show_text("Lap %d of %d" % [session.lap_of(order[0]), session.sim.settings.laps])
	for i in heads.size():
		heads[i].visible = i < order.size()
		if i < order.size() and heads[i].car != order[i]:
			heads[i].car = order[i]
			heads[i].texture = _faces[order[i]]


func _show_count(left_s: float, delta_s: float) -> void:
	if left_s > 0.0:
		_counting = true
		count_chip.show_text(str(ceili(left_s)))
	elif _counting:
		_counting = false
		_go_left_s = RaceHud.GO_SHOW_S
		count_chip.show_text("Go!")
	else:
		_go_left_s = maxf(0.0, _go_left_s - delta_s)
	count_chip.visible = _counting or _go_left_s > RaceHud.TIMER_SLACK_S


func _show_call(left_s: float) -> void:
	call_chip.visible = left_s > 0.0
	if call_chip.visible:
		call_chip.show_text("Last call! %d" % ceili(left_s))


# Opened once, so that a later picture leaves the chosen button where the player put it.
func _show_card(session: RaceSession) -> void:
	if card.visible:
		return
	count_chip.hide()
	call_chip.hide()
	var pictures: Array[Texture2D] = []
	for id in session.places():
		pictures.append(_faces[id])
	card.show_places(pictures)
	card.open()


# Two rows inside the loop: the lap or the clock, and the heads under it. The count takes the lap's place: it stands on
# the same bottom edge and grows upward, so the heads never move.
func _arrange() -> void:
	var high := _safe.size.y
	var gap := roundf(high * GAP)
	var head := roundf(high * HEAD_HIGH)
	var cars := heads.filter(func(h: Head) -> bool: return h.visible).size()
	strip.size = Vector2(cars * (head + gap) + gap, head + gap * 2.0)
	for i in heads.size():
		heads[i].size = Vector2(head, head)
		heads[i].position = Vector2(gap + i * (head + gap), gap)
	var middle := _safe.get_center().x + high * ROOM_MIDDLE_X
	var top := _safe.get_center().y + high * ROOM_TOP
	for chip: Chip in [lap_chip, call_chip]:
		chip.position = Vector2(middle - chip.size.x / 2.0, top).round()
	strip.position = Vector2(middle - strip.size.x / 2.0, top + lap_chip.size.y + gap).round()
	var floor_y := top + lap_chip.size.y
	count_chip.position = Vector2(middle - count_chip.size.x / 2.0, floor_y - count_chip.size.y).round()
