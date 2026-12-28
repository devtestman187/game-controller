## What lies flat over the big screen's party race: the open ranking at the top right, with the clock of the last call
## in its lap line's place. The count stands in the middle of the screen, and the places card comes at the end. The
## page lays it out, calls refresh after the race has moved, and acts on the two signals.
extends Control

const RaceSession := preload("res://scripts/race/race_session.gd")
const Chip := preload("res://scripts/race/race_chip.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const RaceCount := preload("res://scripts/race/race_count.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Places := preload("res://scripts/race/race_party_places.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Ranking := preload("res://scripts/race/race_party_ranking.gd")
const Style := preload("res://scripts/style.gd")

## The floor for a child's text.
const TEXT_HIGH := 0.05
## The clock has no room above and under its words: it stands in the lap line's own height, over the rows.
const CALL_PAD := Vector2(Chip.PAD_WIDE, 0.0)
## A wide board's Back, as shares of the safe height: its width, and how far in from the right edge it ends, which is
## left of the ranking's widest row (a lap time with its split).
const WIDE_BACK_WIDE := 0.17
const WIDE_BACK_IN := 0.4

signal again_pressed
signal back_pressed


var ranking := Ranking.new()
var count_chip := RaceCount.new()
var call_chip := Chip.new()
var card := Places.new()
## False where the page says itself who won: the finished race then keeps its ranking and no card comes.
var places_card := true

var _safe := Rect2()
# The clock's font, with the room above and under its digits trimmed.
var _call_font := Style.number_font() as FontVariation
# What else holds a corner of the screen: a touch host's Back.
var _taken := Rect2()
# The race shown, each of its cars' faces, and the values the count was made from.
var _session: RaceSession
var _faces: Dictionary[String, Texture2D] = {}
var _go_left_s := 0.0
var _counting := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	call_chip.pad_share = CALL_PAD
	call_chip.label.add_theme_font_override("font", _call_font)
	for part: Control in [ranking, count_chip, call_chip, card]:
		add_child(part)
	card.again_pressed.connect(again_pressed.emit)
	card.back_pressed.connect(back_pressed.emit)
	count_chip.hide()
	call_chip.hide()
	card.hide()


func lay_out(safe: Rect2) -> void:
	for piece in lay_out_steps(safe):
		piece.call()


## lay_out() in short pieces, to run in order.
func lay_out_steps(safe: Rect2) -> Array[Callable]:
	return [_lay_out_middle.bind(safe), _lay_out_ranking, _lay_out_call]


func _lay_out_middle(safe: Rect2) -> void:
	_safe = safe
	count_chip.lay_out_count(get_viewport_rect().size, safe)
	card.lay_out(safe)


# The last call takes the lap line's place, and its height.
func _lay_out_call() -> void:
	_fit_line(call_chip, _call_font, ceili(_safe.size.y * TEXT_HIGH), int(ranking.lap.size.y))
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


## car_boxes: where the cars show on the screen. delta_s: the race time since the last call.
func give_way(car_boxes: Array[Rect2], delta_s: float) -> void:
	ranking.give_way(car_boxes, delta_s)
	Ranking.fade(call_chip, car_boxes, delta_s)


## Gives each row the face for what its driver shows on `view`; call after refresh.
func show_moods(view: PartyView) -> void:
	for i in ranking.rows.size():
		if ranking.rows[i].visible:
			ranking.show_mood(i, view.reaction_of(ranking.rows[i].car))


## This race's faces and rows, and then its count, ahead of its first refresh(), which does both itself.
func take_up(session: RaceSession) -> void:
	_start_over(session)


func count_up(session: RaceSession) -> void:
	_show_count(session.countdown_left_s(), 0.0)


## delta_s: the race time since the last call.
func refresh(session: RaceSession, delta_s: float) -> void:
	if session != _session:
		_start_over(session)
	var over := session.race_over()
	if over and places_card:
		_show_card(session)
	else:
		_show_count(session.countdown_left_s(), delta_s)
		ranking.refresh(session, delta_s)
		# A finished race has no last call left to make, even when every car was home before its end.
		_show_call(0.0 if over else session.last_call_left_s())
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
	var happy_faces: Dictionary[String, Texture2D] = {}
	var ids: Array[String] = []
	ids.assign(session.sim.cars.keys())
	for look in Cars.looks_for(ids, session.players):
		var drawn := HeadLook.new(look.animal, look.face, look.hat)
		_faces[look.id] = HeadPicture.paint(look.ink(), drawn)
		happy_faces[look.id] = HeadPicture.paint(look.ink(), drawn, true)
	ranking.start(session, _faces, happy_faces)


func _show_count(left_s: float, delta_s: float) -> void:
	if left_s > 0.0:
		_counting = true
		count_chip.show_count(str(ceili(left_s)))
	elif _counting:
		_counting = false
		_go_left_s = RaceHud.GO_SHOW_S
		count_chip.show_count(RaceCount.GO)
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


func _lay_out_ranking() -> void:
	var beside := _taken.end.x <= _safe.end.x - _safe.size.y * WIDE_BACK_IN + 0.5
	var taken_px := _taken.end.y if _taken.has_area() and not beside else 0.0
	ranking.lay_out(_safe, taken_px)


# The text keeps its size; its line is made `high` px by trimming the empty room above and under it.
func _fit_line(chip: Chip, font: FontVariation, px: int, high: int) -> void:
	font.spacing_top = 0
	font.spacing_bottom = 0
	var over := maxi(0, ceili(font.get_height(px)) - high)
	font.spacing_top = -floori(over / 2.0)
	font.spacing_bottom = -ceili(over / 2.0)
	chip.set_font_px(px)


func _arrange() -> void:
	call_chip.position = Vector2(ranking.right_px - call_chip.size.x, ranking.top_px).round()
