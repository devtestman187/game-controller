## What lies flat over the big screen's party race: the open ranking at the top right, with the clock of the last call
## in its lap line's place. The count stands alone in the middle of the loop, and the places card comes at the end. The
## page lays it out, calls refresh after the race has moved, and acts on the two signals.
extends Control

const RaceSession := preload("res://scripts/race/race_session.gd")
const Chip := preload("res://scripts/race/race_chip.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const Places := preload("res://scripts/race/race_party_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Ranking := preload("res://scripts/race/race_party_ranking.gd")

## The floor for a child's text.
const TEXT_HIGH := 0.05
## The largest count that stays clear of the road inside the loop.
const COUNT_HIGH := 0.15
## The count's box is tighter than a chip's, which leaves the room to its digits.
const COUNT_PAD := Vector2(0.2, 0.0)
## The clock has no room above and under its words, so the rows stay close under it.
const CALL_PAD := Vector2(Chip.PAD_WIDE, 0.0)
## The middle of the free ground inside each loop, in its board's tiles: the point furthest from its road on the screen.
## loop_b's is in its wide right half.
const INFIELD_TILES: Dictionary[String, Vector2] = {"loop_a": Vector2(5.8, 6.8), "loop_b": Vector2(11.55, 7.25)}
## A wide board's Back, as shares of the safe height: its width, and how far in from the right edge it ends, which is
## left of the ranking's widest row (a lap time with its split).
const WIDE_BACK_WIDE := 0.17
const WIDE_BACK_IN := 0.4

signal again_pressed
signal back_pressed


var ranking := Ranking.new()
var count_chip := Chip.new()
var call_chip := Chip.new()
var card := Places.new()

var _safe := Rect2()
# What else holds a corner of the screen: a touch host's Back.
var _taken := Rect2()
# The middle of the loop on the screen.
var _middle := Vector2.ZERO
# The race shown, each of its cars' faces, and the values the count was made from.
var _session: RaceSession
var _faces: Dictionary[String, Texture2D] = {}
var _go_left_s := 0.0
var _counting := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_chip.pad_share = COUNT_PAD
	call_chip.pad_share = CALL_PAD
	for part: Control in [ranking, count_chip, call_chip, card]:
		add_child(part)
	card.again_pressed.connect(again_pressed.emit)
	card.back_pressed.connect(back_pressed.emit)
	count_chip.hide()
	call_chip.hide()
	card.hide()


func lay_out(safe: Rect2) -> void:
	_safe = safe
	call_chip.set_font_px(ceili(safe.size.y * TEXT_HIGH))
	count_chip.set_font_px(roundi(safe.size.y * COUNT_HIGH))
	card.lay_out(safe)
	_lay_out_ranking()
	_find_loop()
	_arrange()


## Where a touch host's Back stands. A wide board's loop reaches nearly to the right edge, under the ranking, so there
## is no room for Back over the rows: it stands beside them, over the step in the loop's top side.
static func back_rect(safe: Rect2, track: RallyTrack) -> Rect2:
	var rect := RaceHud.corner_rect(safe)
	if Frame.wide_board(track):
		rect.size.x = safe.size.y * WIDE_BACK_WIDE
		rect.position.x = safe.end.x - safe.size.y * WIDE_BACK_IN - rect.size.x
	return rect


## Keeps the ranking under `taken` where that is in its half; an empty rectangle frees the corner again.
func keep_clear(taken: Rect2) -> void:
	_taken = taken
	_lay_out_ranking()
	_arrange()


## delta_s: the race time since the last call.
func refresh(session: RaceSession, delta_s: float) -> void:
	if session != _session:
		_start_over(session)
	if session.race_over():
		_show_card(session)
	else:
		_show_count(session.countdown_left_s(), delta_s)
		ranking.refresh(session, delta_s)
		_show_call(session.last_call_left_s())
	var middle := not card.visible and not count_chip.visible
	# The clock takes the lap's place: it starts when the leader is home, so the lap has nothing left to tell.
	ranking.lap.visible = middle and not call_chip.visible
	# The rows stay up through the count and the clock: only the places card takes their place.
	ranking.visible = not card.visible
	_arrange()


func _start_over(session: RaceSession) -> void:
	_session = session
	_go_left_s = 0.0
	_counting = false
	card.hide()
	_faces.clear()
	for look in PartyView.looks_of(session):
		_faces[look.id] = Face.paint(Kit.COLORS[look.color], look.hat)
	ranking.start(session, _faces)
	_find_loop()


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
	var infield := INFIELD_TILES[track.id]
	_middle = Frame.on_screen(track, size, Map.to_world(track, infield.x, infield.y))


func _lay_out_ranking() -> void:
	var beside := _taken.end.x <= _safe.end.x - _safe.size.y * WIDE_BACK_IN + 0.5
	var taken_px := _taken.end.y if _taken.has_area() and not beside else 0.0
	ranking.lay_out(_safe, taken_px, call_chip.size.y)


func _arrange() -> void:
	call_chip.position = Vector2(ranking.right_px - call_chip.size.x, ranking.top_px).round()
	count_chip.position = (_middle - count_chip.size / 2.0).round()
