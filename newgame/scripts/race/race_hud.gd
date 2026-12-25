## What lies flat over the race: place, lap, bolts, the map, the countdown, the last call and the two arrows. It lets
## every touch through; race_input.gd reads them.
extends Control

const RaceSession := preload("res://scripts/race/race_session.gd")
const Chip := preload("res://scripts/race/race_chip.gd")
const HudMap := preload("res://scripts/race/race_hud_map.gd")
const Arrows := preload("res://scripts/race/race_arrows.gd")
const Words := preload("res://scripts/race/race_words.gd")
const RaceCount := preload("res://scripts/race/race_count.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")

## How long "Go!" stays, in seconds of race time: long enough to read, gone before the first bend.
const GO_SHOW_S := 1.0
## How long the player's place stays large after their finish: long enough to read one word.
const FINISH_SHOW_S := 2.0
## The standings are asked for this often: working them out each picture costs time and no child reads faster.
const RANK_EVERY_S := 0.1
## Float slack, so that pictures adding up to exactly that long count as that long.
const TIMER_SLACK_S := 1e-9
## Sizes as shares of the safe height.
const TEXT_HIGH := 0.06
## The player's place at their finish.
const PLACE_HIGH := 0.2
const MARGIN := 0.02
const MAP_SIDE := 0.3
## On a screen narrower than this (a tablet) the sizes follow the safe width too, so that the two columns stay clear of
## the car in the middle. From this shape on, everything is a share of the safe height alone.
const WIDE_ASPECT := 16.0 / 9.0
## The most of a narrow screen's safe width for the text, the finish place, the map with the Back over it and an arrow.
const TEXT_WIDE := 0.029
const PLACE_WIDE := 0.11
const MAP_WIDE := 0.2
const ARROW_WIDE := 0.13
## Half the width of the band the player's car drives in, seen from above, as a share of the safe height: measured over
## a lap at the flattest tilt, where it is widest. A wider screen's map keeps out of it,
const CAR_BAND := 0.56
## but is never narrower than this share of the safe width, for its dots to stay readable.
const MAP_LEAST_WIDE := 0.16
## The race's Back takes the top right corner, over the map.
const BACK_TALL := 0.13
## The least a child's finger hits, for a low screen.
const BACK_MIN_PX := 48.0

var place_chip := Chip.new()
var lap_chip := Chip.new()
var bolts_chip := Chip.new()
var count_chip := RaceCount.new()
var call_chip := Chip.new()
var map := HudMap.new()
var arrows := Arrows.new()
## A TV has no finger for the arrows.
var tv := false

var _safe := Rect2()
var _counting := false
var _go_left_s := 0.0
var _finished := false
var _finish_left_s := 0.0
# The race shown, and the values its texts were made from: a text is made anew only when its value changes.
var _session: RaceSession
# The race's board, which gives the small map its shape.
var _board: Vector2i = Data.LOOP_A_BOARD_TILES
var _rank_in_s := 0.0
var _place := 0
var _lap := 0
var _bolts := -1
var _count := 0
var _call := 0
# The chips at the left edge, top to bottom.
var _column: Array[Chip] = [place_chip, lap_chip, bolts_chip, call_chip]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The count last: in the middle it stands over everything else.
	for part: Control in [place_chip, lap_chip, bolts_chip, call_chip, map, arrows, count_chip]:
		add_child(part)
	count_chip.hide()
	call_chip.hide()


func lay_out(safe: Rect2) -> void:
	_safe = safe
	for chip in _column:
		chip.set_font_px(roundi(_fitted(TEXT_HIGH, TEXT_WIDE)))
	count_chip.lay_out_count(get_viewport_rect().size, safe, roundi(_fitted(PLACE_HIGH, PLACE_WIDE)))
	_place_map()
	arrows.lay_out(safe, _fitted(Arrows.RADIUS * 2.0, ARROW_WIDE))
	_arrange()


# A size in pixels: a share of the safe height, and on a narrow screen no more than a share of the safe width.
func _fitted(high_share: float, wide_share: float) -> float:
	var px := _safe.size.y * high_share
	if _safe.size.x < _safe.size.y * WIDE_ASPECT:
		px = minf(px, _safe.size.x * wide_share)
	return px


## The map has its board's shape, in the top right under the Back: as tall as MAP_SIDE, or smaller where the screen's
## width asks.
func _place_map() -> void:
	var most := _safe.size.x * MAP_WIDE
	if _safe.size.x >= _safe.size.y * WIDE_ASPECT:
		var beside := _safe.size.x * 0.5 - _safe.size.y * (CAR_BAND + MARGIN)
		most = maxf(_safe.size.x * MAP_LEAST_WIDE, beside)
	var wide := minf(HudMap.box_for(_board, _safe.size.y * MAP_SIDE).x, most)
	map.size = Vector2(wide, wide * _board.y / _board.x)
	var corner := back_rect()
	map.lay_digits(_safe.size.y)
	map.position = Vector2(_safe.end.x - map.size.x - _safe.size.y * MARGIN, corner.end.y + _safe.size.y * MARGIN)


## Where the page puts its Back: the top right corner, no wider than the map may be under it. The HUD itself takes no
## touch, so the button is not one of its parts.
func back_rect() -> Rect2:
	var corner := corner_rect(_safe)
	var wide := _fitted(MAP_SIDE, MAP_WIDE)
	return Rect2(corner.end.x - wide, corner.position.y, wide, corner.size.y)


## The same corner for the party race's two pages, which have no map.
static func corner_rect(safe: Rect2) -> Rect2:
	var margin := safe.size.y * MARGIN
	var wide := safe.size.y * MAP_SIDE
	var tall := maxf(BACK_MIN_PX, safe.size.y * BACK_TALL)
	return Rect2(safe.end.x - wide - margin, safe.position.y + margin, wide, tall)


## delta_s: the race time since the last call; held: what the player steers now.
func refresh(session: RaceSession, held: Steer.Kind, delta_s: float) -> void:
	if session != _session:
		_start_over(session)
	var finished := session.player_finished()
	# The place at the finish is read at once, whenever the standings were last asked for.
	_show_place(session, 0.0 if finished != _finished else delta_s)
	_show_lap_and_bolts(session)
	if finished:
		_show_finish(_place, delta_s)
	else:
		_show_countdown(session.countdown_left_s(), delta_s)
	_finished = finished
	arrows.visible = not finished and not tv
	var call_s := session.last_call_left_s()
	# Never with the large count or place: the column has room for one of the two.
	call_chip.visible = call_s > 0.0 and not count_chip.visible
	if call_chip.visible and ceili(call_s) != _call:
		_call = ceili(call_s)
		call_chip.show_text("Last call! %d" % _call)
	map.show_cars(session)
	arrows.show_held(held)
	_arrange()


func _start_over(session: RaceSession) -> void:
	_session = session
	_board = session.sim.track.board_tiles
	_place_map()
	_counting = false
	_go_left_s = 0.0
	_finished = false
	_rank_in_s = 0.0
	_place = 0
	_lap = 0
	_bolts = -1
	_count = 0
	_call = 0


## delta_s 0 asks for the standings now.
func _show_place(session: RaceSession, delta_s: float) -> void:
	_rank_in_s -= delta_s
	if delta_s > 0.0 and _rank_in_s > TIMER_SLACK_S:
		return
	_rank_in_s = RANK_EVERY_S
	var places := session.places()
	map.show_places(places)
	var place := places.find(session.players[0].id) + 1
	if place != _place:
		_place = place
		place_chip.show_text("%s of %d" % [Words.ordinal(place), RaceSession.GRID.size()])


func _show_lap_and_bolts(session: RaceSession) -> void:
	if session.lap() != _lap:
		_lap = session.lap()
		lap_chip.show_text("Lap %d of %d" % [_lap, session.sim.settings.laps])
	if session.bolts() != _bolts:
		_bolts = session.bolts()
		bolts_chip.show_text("Bolts: %d" % _bolts)


func _show_countdown(left_s: float, delta_s: float) -> void:
	if left_s > 0.0:
		_counting = true
		if ceili(left_s) != _count:
			_count = ceili(left_s)
			count_chip.show_count(str(_count))
	elif _counting:
		_counting = false
		_go_left_s = GO_SHOW_S
		count_chip.show_count(RaceCount.GO)
	else:
		_go_left_s = maxf(0.0, _go_left_s - delta_s)
	count_chip.visible = _counting or _go_left_s > 0.0


## The player's place, large under the chips from their finish on: in the middle it would cover their car.
func _show_finish(place: int, delta_s: float) -> void:
	if not _finished:
		_counting = false
		_go_left_s = 0.0
		_finish_left_s = FINISH_SHOW_S
		count_chip.show_place("%s!" % Words.ordinal(place))
	else:
		_finish_left_s = maxf(0.0, _finish_left_s - delta_s)
	count_chip.visible = _finish_left_s > 0.0


## The chips stand in a column at the left edge, the finish place under it: the camera keeps the player's car and the
## road ahead in a band around the middle of the screen's width. Placed again after every change, as the last call comes
## and goes.
func _arrange() -> void:
	var margin := _safe.size.y * MARGIN
	var at := _safe.position + Vector2(margin, margin)
	for chip in _column:
		if chip.visible:
			chip.position = at
			at.y += chip.size.y + margin
	if count_chip.beside:
		count_chip.position = at
