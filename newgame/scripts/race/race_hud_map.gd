## The small map, with no card: the loop as a white road with a dark outline, slightly see-through, its start line, and
## every car as its player's animal head in the car's color, so that no car is told apart by color alone. The own head is
## larger, has a white ring and lies on top. The road is drawn by this control, once for each size; the heads by a layer
## of their own over it, when a car has moved or a place has changed.
extends Control

const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceCars := preload("res://scripts/race/race_cars.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Style := preload("res://scripts/style.gd")

## Enough points that the loop's bends look round at the map's size.
const LOOP_POINTS := 64
## A head's picture as a share of the safe height, and the least it may be (docs/kid-readability.md's face floors): px on
## a phone, a share of the screen's height on a larger screen.
const HEAD_HIGH := 0.055
const LEAST_PHONE_PX := 28.0
const LEAST_HIGH := 0.04
const PHONE_UNDER_PX := 600.0
## The own head's size against the others', and the radius of its white ring as a share of its side.
const OWN_LARGER := 1.35
const OWN_RING := 0.52
## How far a head may reach past the map's box, as a share of the safe height: the margin round the box.
const PAST := 0.02
## The road's dark outline is this many roads wide, and both let a little of the race through.
const OUTLINE_WIDE := 1.75
const INK_ALPHA := 0.85
const ROAD_ALPHA := 0.92
## The start line: this many roads long across the road, in this many squares, two rows of them.
const START_LONG := 1.6
const START_SQUARES := 4
## The disc under the own head: its side and how far out it is solid before its edge fades.
const DISC_PX := 128
const DISC_SOLID := 0.95

## The player's own car, drawn larger, on top and in the color of the race for one; set before the first picture.
var player_id := RaceSession.PLAYER_ID
## Car places in tiles, by id, as last shown.
var _cars: Dictionary[String, Vector2] = {}
## The race whose looks are shown, and each of its cars' color and head.
var _session: RaceSession
var _colors: Dictionary[String, int] = {}
var _heads: Dictionary[String, Texture2D] = {}
## The loop in tiles, closed, and the start line's middle and way; the track never changes during a race.
var _loop := PackedVector2Array()
var _start_at := Vector2.ZERO
var _start_way := Vector2.RIGHT
## The traced track's board, width and height in tiles.
var _board: Vector2i = Data.LOOP_A_BOARD_TILES
var _dots := Control.new()
## The heads' picture sides and the room past the box, set by lay_heads() from the screen.
var _other_px := LEAST_PHONE_PX
var _own_px := LEAST_PHONE_PX * OWN_LARGER
var _past_px := 0.0
## Car ids from first place to last, as the standings were last shown.
var _places: Array[String] = []
var _disc := _make_disc()


## The box for a board at this height: as wide as the board's tiles ask, so that the board fills it.
static func box_for(board: Vector2i, high_px: float) -> Vector2:
	return Vector2(high_px * board.x / board.y, high_px)


func _init() -> void:
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dots.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## safe_high and screen_high size the heads.
func lay_heads(safe_high: float, screen_high: float) -> void:
	var least := LEAST_PHONE_PX if screen_high < PHONE_UNDER_PX else screen_high * LEAST_HIGH
	_other_px = ceilf(maxf(least, safe_high * HEAD_HIGH))
	_own_px = roundf(_other_px * OWN_LARGER)
	_past_px = floorf(safe_high * PAST)
	queue_redraw()
	_dots.queue_redraw()


## order: car ids from first place to last, the same list the place mark and the ranking are written from.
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
		_take_looks(session)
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
	return on_map(_cars.get(id, Vector2.ZERO))


## Half the side of the car's head picture.
func dot_radius(id: String) -> float:
	return (_own_px if id == player_id else _other_px) / 2.0


func head_of(id: String) -> Texture2D:
	return _heads.get(id)


## The order the heads are drawn in, from the bottom up: a better place lies over a worse one, and the player's own car
## over them all.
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


## The two ends of the start line in the map's pixels; none before a race shows.
func start_line() -> PackedVector2Array:
	if _loop.is_empty():
		return PackedVector2Array()
	var middle := on_map(_start_at)
	var across := _start_way.orthogonal() * road_px() * START_LONG / 2.0
	return PackedVector2Array([middle - across, middle + across])


## The heads are painted before the race where the page builds ahead (race_ahead.gd); here they are then only taken.
func _take_looks(session: RaceSession) -> void:
	_session = session
	_colors.clear()
	_heads.clear()
	var ids: Array[String] = []
	ids.assign(session.sim.cars.keys())
	for look in RaceCars.looks_for(ids, session.players):
		_colors[look.id] = look.color
		_heads[look.id] = HeadPicture.paint(look.ink(), HeadLook.new(look.animal, look.face, look.hat))


func _draw() -> void:
	if _loop.is_empty():
		return
	var line := PackedVector2Array()
	for tile in _loop:
		line.append(on_map(tile))
	draw_polyline(line, Color(Style.INK, INK_ALPHA), road_px() * OUTLINE_WIDE, true)
	draw_polyline(line, Color(Style.CARD, ROAD_ALPHA), road_px(), true)
	_draw_start()


# Two rows of dark and white squares across the road.
func _draw_start() -> void:
	var ends := start_line()
	var side := ends[0].distance_to(ends[1]) / START_SQUARES
	# Rectangles turned with the line: they are drawn in one call, which shapes are not.
	draw_set_transform(ends[0], (ends[1] - ends[0]).angle())
	for i in START_SQUARES:
		for row in 2:
			draw_rect(Rect2(side * i, side * (row - 1), side, side), Style.INK if (i + row) % 2 == 0 else Style.CARD)
	draw_set_transform(Vector2.ZERO)


## How wide the road is drawn: the same pixels as a square map of this height, on any board.
func road_px() -> float:
	return size.y * Data.ROAD_WIDTH_TILES / _longer_side() * 0.5


func _draw_dots() -> void:
	for id in draw_order():
		if _cars.has(id):
			_draw_head(id)


func _draw_head(id: String) -> void:
	var at := dot_at(id)
	var side := dot_radius(id) * 2.0
	if id == player_id:
		_dots.draw_texture_rect(_disc, Rect2(at, Vector2.ZERO).grow(side * OWN_RING), false, Style.CARD)
	_dots.draw_texture_rect(_heads[id], Rect2(at, Vector2.ZERO).grow(side / 2.0), false)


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
## is split evenly. The inset is what the own head's half has over the room past the box, so that a car anywhere on the
## board, also out on the grass, has its whole head within the margin round the box.
func on_map(tile: Vector2) -> Vector2:
	var inset := maxf(_own_px / 2.0 - _past_px, 0.0)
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
	var start: RallyVec = track.point_at(0.0)
	var way: RallyVec = track.tangent_at(0.0)
	_start_at = Vector2(start.x, start.y)
	_start_way = Vector2(way.x, way.y)
