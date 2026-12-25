## The small map: the loop and every car as a dot in its color. The loop is drawn by this panel, once for each size;
## the dots by a layer of their own over it, when a car has moved.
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
## Dot radii as shares of the map's height: the player's own car is found at a glance.
const PLAYER_DOT := 0.075
const OTHER_DOT := 0.05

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


## The box for a board at this height: as wide as the board's tiles ask, so that the board fills it.
static func box_for(board: Vector2i, high_px: float) -> Vector2:
	return Vector2(high_px * board.x / board.y, high_px)


func _init() -> void:
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := StyleBoxFlat.new()
	card.bg_color = Style.CARD
	card.set_corner_radius_all(12)
	add_theme_stylebox_override("panel", card)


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
	return size.y * (PLAYER_DOT if id == player_id else OTHER_DOT)


func dot_color(id: String) -> Color:
	var usual := RaceCars.COLOR_OF_CAR[RaceSession.PLAYER_ID if id == player_id else id]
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


# The player last, on top of any car beside them.
func _draw_dots() -> void:
	for id: String in _cars:
		if id != player_id:
			_draw_dot(id)
	if _cars.has(player_id):
		_draw_dot(player_id)


func _draw_dot(id: String) -> void:
	_dots.draw_circle(dot_at(id), dot_radius(id), Style.INK)
	_dots.draw_circle(dot_at(id), dot_radius(id) * 0.75, dot_color(id))


## The board fills the box in the direction that runs out first, at one scale both ways; the spare room is split evenly.
func _on_map(tile: Vector2) -> Vector2:
	var scale_px := minf(size.x / _board.x, size.y / _board.y)
	return (size - Vector2(_board) * scale_px) * 0.5 + tile * scale_px


func _longer_side() -> float:
	return maxi(_board.x, _board.y)


func _trace(track: RallyTrack) -> void:
	_board = track.board_tiles
	for i in LOOP_POINTS + 1:
		var at: RallyVec = track.point_at(track.length() * i / LOOP_POINTS)
		_loop.append(Vector2(at.x, at.y))
