## The small map: the loop and every car as a dot with its place number, so that no car is told apart by color alone:
## a dark digit on a light middle in a thick ring of the car's color. The loop is drawn by this panel, once for each
## size; the dots by a layer of their own over it, when a car has moved or a place has changed.
extends Panel

const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceCars := preload("res://scripts/race/race_cars.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Style := preload("res://scripts/style.gd")

## Enough points that the loop's bends look round at the map's size.
const LOOP_POINTS := 64
## The digit's size as a share of the safe height, and the least it may be: it then meets the readability floor on a
## phone (14 px) and on a tablet and TV (2.5% of the height, with a notch and a home bar taken off the safe height).
const DIGIT_HIGH := 0.027
const DIGIT_LEAST_PX := 14
## The dot's radii as shares of the digit's size. The light middle holds the digit's corners (0.46 of the size from its
## center); the player's own car is found at a glance by its wider ring of color.
const MIDDLE_DOT := 0.5
const OTHER_DOT := 0.8
const PLAYER_DOT := 1.0
## The dark edge that parts a dot from the road and from its neighbors, as a share of the digit's size.
const DOT_EDGE := 0.08
## How far under the dot's center the digit's baseline lies: half the height of the digit's ink, as a share of its size.
const BASELINE_DOWN := 0.36
## How far the card is drawn past the map's box, as a share of the digit's size: a dot on a road near the edge then
## still lies on the card. Under the margin the box keeps to Back and the screen's edge.
const CARD_PAST := 0.35
## The disc every dot is drawn with: its side, a few times the largest dot, and how far out it is solid before its
## edge fades.
const DISC_PX := 128
const DISC_SOLID := 0.95

## The player's own car, drawn larger, on top and in the color of the race for one; set before the first picture.
var player_id := RaceSession.PLAYER_ID
## Car places in tiles, by id, as last shown.
var _cars: Dictionary[String, Vector2] = {}
## The race whose colors are shown, and each of its cars' color.
var _session: RaceSession
var _colors: Dictionary[String, int] = {}
## The loop in tiles, closed; the track never changes during a race.
var _loop := PackedVector2Array()
## The traced track's board, width and height in tiles.
var _board: Vector2i = Data.LOOP_A_BOARD_TILES
var _dots := Control.new()
## The size of the dots' digit; set by lay_digits() from the screen.
var digit_px := DIGIT_LEAST_PX
## Car ids from first place to last, as the standings were last shown.
var _places: Array[String] = []
var _font := Style.number_font()
var _card := StyleBoxFlat.new()
var _disc := _make_disc()


## The box for a board at this height: as wide as the board's tiles ask, so that the board fills it.
static func box_for(board: Vector2i, high_px: float) -> Vector2:
	return Vector2(high_px * board.x / board.y, high_px)


func _init() -> void:
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.bg_color = Style.CARD
	_card.set_corner_radius_all(12)
	add_theme_stylebox_override("panel", _card)


## safe_high: the height of the screen's safe area, which sizes the digits and so the dots.
func lay_digits(safe_high: float) -> void:
	digit_px = maxi(DIGIT_LEAST_PX, roundi(safe_high * DIGIT_HIGH))
	_card.set_expand_margin_all(floorf(digit_px * CARD_PAST))
	queue_redraw()
	_dots.queue_redraw()


## order: car ids from first place to last, the same list the place chip and the ranking are written from.
func show_places(order: Array[String]) -> void:
	if order != _places:
		_places.assign(order)
		_dots.queue_redraw()


func show_cars(session: RaceSession) -> void:
	if _loop.is_empty():
		_trace(session.sim.track)
		queue_redraw()
	var moved := false
	if session != _session:
		_take_colors(session)
		moved = true
	for id: String in session.sim.cars:
		var car: RallyCar = session.sim.cars[id]
		var at := Vector2(car.x, car.y)
		if not _cars.has(id) or _cars[id] != at:
			_cars[id] = at
			moved = true
	if moved:
		_dots.queue_redraw()


func dot_at(id: String) -> Vector2:
	return _on_map(_cars.get(id, Vector2.ZERO))


func dot_radius(id: String) -> float:
	return digit_px * (PLAYER_DOT if id == player_id else OTHER_DOT)


## The radius of the light middle the digit stands on.
func light_radius(_id: String) -> float:
	return digit_px * MIDDLE_DOT


## The number on the car's dot: its place from 1, or 0 before any standings were shown.
func number_of(id: String) -> int:
	return _places.find(id) + 1


## The order the dots are drawn in, from the bottom up: a better place lies over a worse one, and the player's own car
## over them all, so that no dot hides the number of one that leads it, nor the player's.
func draw_order() -> Array[String]:
	var order := _places.duplicate()
	order.reverse()
	if order.has(player_id):
		order.erase(player_id)
		order.append(player_id)
	return order


## A car of the race has the race's color for it, whatever it is called; the usual colors stand in before a race shows.
func dot_color(id: String) -> Color:
	var name_of_car := RaceSession.PLAYER_ID if id == player_id else id
	var usual: int = RaceCars.COLOR_OF_CAR.get(name_of_car, RaceCars.COLOR_OF_CAR[RaceSession.PLAYER_ID])
	return PlayerLook.of_color(_colors.get(id, usual)).ink()


func _take_colors(session: RaceSession) -> void:
	_session = session
	_colors.clear()
	var ids: Array[String] = []
	ids.assign(session.sim.cars.keys())
	for look in RaceCars.looks_for(ids, session.players):
		_colors[look.id] = look.color


func _draw() -> void:
	if _loop.is_empty():
		return
	var line := PackedVector2Array()
	for tile in _loop:
		line.append(_on_map(tile))
	draw_polyline(line, Kit.ROAD.darkened(0.2), road_px(), true)


## How wide the loop's line is drawn: the same pixels as a square map of this height, on any board.
func road_px() -> float:
	return size.y * Data.ROAD_WIDTH_TILES / _longer_side() * 0.5


func _draw_dots() -> void:
	for id in draw_order():
		if _cars.has(id):
			_draw_dot(id)


func _draw_dot(id: String) -> void:
	var at := dot_at(id)
	var radius := dot_radius(id)
	_draw_disc(at, radius, Style.INK)
	_draw_disc(at, radius - digit_px * DOT_EDGE, dot_color(id))
	_draw_disc(at, light_radius(id), Style.CARD)
	_dots.draw_string(_font, at + Vector2(-radius, digit_px * BASELINE_DOWN), str(number_of(id)),
		HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, digit_px, Style.INK)


## One tinted texture, not a circle shape: a car's three discs then cost one draw call, where shapes cost one each.
func _draw_disc(at: Vector2, radius: float, color: Color) -> void:
	_dots.draw_texture_rect(_disc, Rect2(at, Vector2.ZERO).grow(radius), false, color)


static func _make_disc() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, DISC_SOLID, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(Color.WHITE, 0.0)])
	var disc := GradientTexture2D.new()
	disc.gradient = fade
	disc.width = DISC_PX
	disc.height = DISC_PX
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	return disc


## The board fills the box, less the inset, in the direction that runs out first, at one scale both ways; the spare room
## is split evenly. The inset is what the largest dot's radius has over the card's margin, so that a car anywhere on the
## board, also out on the grass, has its whole dot on the card.
func _on_map(tile: Vector2) -> Vector2:
	var inset := maxf(digit_px * PLAYER_DOT - _card.expand_margin_left, 0.0)
	var room := size - Vector2.ONE * inset * 2.0
	var scale_px := minf(room.x / _board.x, room.y / _board.y)
	return (size - Vector2(_board) * scale_px) * 0.5 + tile * scale_px


func _longer_side() -> float:
	return maxi(_board.x, _board.y)


func _trace(track: RallyTrack) -> void:
	_board = track.board_tiles
	for i in LOOP_POINTS + 1:
		var at: RallyVec = track.point_at(track.length() * i / LOOP_POINTS)
		_loop.append(Vector2(at.x, at.y))
