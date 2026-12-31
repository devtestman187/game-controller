## The starting grid on the wide loop: a white box, a bar ahead of the nose and two short sides, at each place where the
## rules start a car (rally_grid.gd).
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Limits := preload("res://scripts/limits.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyGrid := preload("res://scripts/rally/rally_grid.gd")
const RaceStart := preload("res://scripts/race/race_start.gd")
const Map := preload("res://scripts/race/race_map.gd")

## The bar begins this far ahead of the car's middle, past the nose of the biggest car (1.33 tiles long).
const BAR_AHEAD_TILES := 0.7
const LINE_WIDE_TILES := 0.06
## The sides, from the bar's front back.
const LONG_TILES := 0.5
## From the lane's middle to a box's outer edge: the sides show outside the wheels and stay on the road.
const HALF_WIDE_TILES := 0.45
## Over the road and the dashes' height.
const HIGH_UNITS := 0.064


static func add(m: Models.Mesher, track: RallyTrack) -> void:
	if not RaceStart.one_per_row(track.id):
		return
	for row in Limits.RACE_CARS:
		_box(m, track, RallyGrid.spot(row, row))


## True when the stretch of road from span.x to span.y (progress 0 up to the length) reaches into the grid.
static func covers(track: RallyTrack, span: Vector2) -> bool:
	if not RaceStart.one_per_row(track.id):
		return false
	var last := RallyGrid.spot(Limits.RACE_CARS - 1, Limits.RACE_CARS - 1)
	return span.y > track.length() + last.progress + BAR_AHEAD_TILES + LINE_WIDE_TILES - LONG_TILES


static func _box(m: Models.Mesher, track: RallyTrack, spot: RallyGrid.Spot) -> void:
	var front := spot.progress + BAR_AHEAD_TILES + LINE_WIDE_TILES
	var left := spot.lateral - HALF_WIDE_TILES
	var right := spot.lateral + HALF_WIDE_TILES
	Map.strip(m, track, Vector2(front - LINE_WIDE_TILES, front), Vector3(left, right, HIGH_UNITS), Kit.WHITE)
	var sides := Vector2(front - LONG_TILES, front - LINE_WIDE_TILES)
	Map.strip(m, track, sides, Vector3(left, left + LINE_WIDE_TILES, HIGH_UNITS), Kit.WHITE)
	Map.strip(m, track, sides, Vector3(right - LINE_WIDE_TILES, right, HIGH_UNITS), Kit.WHITE)
