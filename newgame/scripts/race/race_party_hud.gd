## What lies flat over the big screen's party race. In a column at the left edge, beside the loop: the lap or the clock
## of the last call, and under it the drivers' heads, first place at the top. The count stands alone in the middle of
## the loop, and the places card comes at the end. The page lays it out, calls refresh after the race has moved, and
## acts on the two signals.
extends Control

const RaceSession := preload("res://scripts/race/race_session.gd")
const Chip := preload("res://scripts/race/race_chip.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const Places := preload("res://scripts/race/race_party_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Style := preload("res://scripts/style.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Map := preload("res://scripts/race/race_map.gd")

## The room between the column and the safe area's edge, and between its parts, as shares of the safe height.
const MARGIN := 0.015
const GAP := 0.008
## The floor for a child's text.
const TEXT_HIGH := 0.05
## The largest count that stays clear of the road inside the loop.
const COUNT_HIGH := 0.15
## The count's box is tighter than a chip's, which leaves the room to its digits.
const COUNT_PAD := Vector2(0.2, 0.0)
## How far a car with its driver reaches beyond its place on the road, in tiles: the column keeps this much off the
## road's edge.
const CAR_REACH_TILES := 1.25
## The middle of the free ground inside each loop, in its board's tiles: loop_a's point furthest from its road, and
## the middle of loop_b's wide right half (between its inner road and its right straight).
const INFIELD_TILES: Dictionary[String, Vector2] = {"loop_a": Vector2(5.8, 6.8), "loop_b": Vector2(12.6, 7.2)}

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
## Top to bottom: first place first.
var heads: Array[Head] = []
var card := Places.new()

var _safe := Rect2()
# The width the column has beside the loop, and the middle of the loop on the screen.
var _ground := 0.0
var _middle := Vector2.ZERO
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
	_find_loop()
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
	_find_loop()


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


# Where the loop really is on this screen: the camera fits it by the screen's size, not by the safe area's.
func _find_loop() -> void:
	var track: RallyTrack = RallyTrack.by_id(RaceSession.TRACK_ID) if _session == null else _session.sim.track
	var size := get_viewport_rect().size
	var half := track.road_width / 2.0
	var column_left := _safe.position.x + _safe.size.y * MARGIN
	_ground = Frame.screen_box(track, size, half + CAR_REACH_TILES).position.x - column_left
	var infield := INFIELD_TILES[track.id]
	_middle = Frame.on_screen(track, size, Map.to_world(track, infield.x, infield.y))


# The column: the lap or the clock on top, the faces under it, as large as the height and the ground beside the loop
# allow. The faces are sized for a full race, so they are the same size with fewer cars.
func _arrange() -> void:
	var high := _safe.size.y
	var margin := roundf(high * MARGIN)
	var gap := roundf(high * GAP)
	var corner := _safe.position + Vector2.ONE * margin
	for chip: Chip in [lap_chip, call_chip]:
		chip.position = corner.round()
	var top := corner.y + lap_chip.size.y + gap
	var most := RaceSession.MAX_PLAYERS
	var tall := (_safe.end.y - margin - top - gap * (most + 1)) / most
	# A wide board leaves no ground beside its loop: the faces keep the floor for a child, over the loop's edge.
	var head := floorf(maxf(minf(tall, _ground - gap * 2.0), high * TEXT_HIGH))
	var cars := heads.filter(func(h: Head) -> bool: return h.visible).size()
	strip.size = Vector2(head + gap * 2.0, cars * (head + gap) + gap)
	strip.position = Vector2(corner.x, top).round()
	for i in heads.size():
		heads[i].size = Vector2(head, head)
		heads[i].position = Vector2(gap, gap + i * (head + gap))
	count_chip.position = (_middle - count_chip.size / 2.0).round()
