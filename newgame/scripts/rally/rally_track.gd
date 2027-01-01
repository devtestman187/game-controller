## An authored closed loop on the board. The centerline is a closed centripetal Catmull-Rom spline through the
## waypoints (tile units, y grows down), sampled about every 0.25 tile into a dense polyline. Progress is arc length
## along that polyline, in tiles; a cumulative length table turns progress into a position.
extends RefCounted

const Same := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
## Not named "Corner": the engine has a global enum of that name.
const CornerSpec := preload("res://scripts/rally/rally_corner.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const Spline := preload("res://scripts/rally/rally_spline.gd")
const Nearest := preload("res://scripts/rally/rally_nearest.gd")

## Distance between samples of the dense polyline, about, in tiles.
const SAMPLE_STEP_TILES := 0.25
## A point exactly on the road edge counts as on it despite rounding.
const EDGE_SLACK_TILES := 1e-9

var id: String
var waypoints: Array[RallyVec]
var items: Array[ItemSpec]
var corners: Array[CornerSpec]
## Where along the loop (arc length) the rabbit crosses the road.
var rabbit_progress: float
## The track's ramps; a race uses them only with its ramps setting on.
var ramps: Array[RampSpec] = []
## The board's width and height in tiles; the road lies on it, from (0, 0).
var board_tiles: Vector2i = Data.LOOP_A_BOARD_TILES
var road_width: float = Data.ROAD_WIDTH_TILES
## Where a wall and where grass lies beside the road; null on loop_a, which keeps its one wall.
var edges: RallyEdges = null

# The polyline: _px/_py are the sample points (the loop closes from the last back to the first), _cum[i] is the arc
# length at sample i and _cum[n] the full length, _hx/_hy the unit heading at each sample.
var _px := PackedFloat64Array()
var _py := PackedFloat64Array()
var _cum := PackedFloat64Array()
var _hx := PackedFloat64Array()
var _hy := PackedFloat64Array()
var _road_cells: Array[Vector2i] = []
var _search: Nearest
## Milliseconds the search grid took to build, for the speed log.
var grid_ms: float = 0.0

static var _loop_a: Same = null
static var _loop_b: Same = null


## The track with this id, or null. The same object each time.
static func by_id(track_id: String) -> Same:
	if track_id == "loop_b":
		if _loop_b == null:
			_loop_b = _build_loop_b()
		return _loop_b
	if track_id != "loop_a":
		return null
	if _loop_a == null:
		_loop_a = new(track_id, Data.loop_a_waypoints(), Data.loop_a_items(), Data.loop_a_corners(),
				Data.LOOP_A_RABBIT_PROGRESS_TILES)
		_loop_a.ramps = Data.loop_a_ramps()
	return _loop_a


# Loop B's things are authored as spots on the board, so they are placed once the loop can say how far along each is.
static func _build_loop_b() -> Same:
	var no_items: Array[ItemSpec] = []
	var no_corners: Array[CornerSpec] = []
	var track := new("loop_b", LoopB.waypoints(), no_items, no_corners, 0.0)
	var at := func(spot: Vector2) -> float: return track.nearest_progress(spot.x, spot.y)
	track.board_tiles = LoopB.BOARD_TILES
	track.items = LoopB.items(at)
	track.corners = LoopB.corners(at)
	track.ramps = LoopB.ramps(at)
	track.rabbit_progress = at.call(LoopB.RABBIT_SPOT + LoopB.SHIFT)
	return track


func _init(track_id: String, points: Array[RallyVec], on_road: Array[ItemSpec], turns: Array[CornerSpec],
		rabbit_at: float) -> void:
	id = track_id
	waypoints = points
	items = on_road
	corners = turns
	rabbit_progress = rabbit_at
	_sample()
	_measure()
	_head()
	if id == "loop_b":
		edges = RallyEdges.new(_cum[_px.size()])
	var started := Time.get_ticks_usec()
	_search = Nearest.new(_px, _py)
	grid_ms = (Time.get_ticks_usec() - started) / 1000.0


## Centerline length in tiles.
func length() -> float:
	return _cum[_px.size()]


## The board cells whose centers lie on the road, for the scenery.
func road_cells() -> Array[Vector2i]:
	if _road_cells.is_empty():
		for y in board_tiles.y:
			for x in board_tiles.x:
				if is_on_road(x + 0.5, y + 0.5):
					_road_cells.append(Vector2i(x, y))
	return _road_cells


## World position at `progress` tiles of arc length along the loop (wraps).
func point_at(progress: float) -> RallyVec:
	var p := _wrap(progress)
	var i := _segment_of(p)
	return _point_on(i, (p - _cum[i]) / (_cum[i + 1] - _cum[i]))


## Unit heading at `progress`, interpolated between the sample headings.
func tangent_at(progress: float) -> RallyVec:
	var p := _wrap(progress)
	var i := _segment_of(p)
	return _tangent_on(i, (p - _cum[i]) / (_cum[i + 1] - _cum[i]))


## The point `lateral` tiles to the right of the centerline at `progress` (right of the heading is (-ty, tx)).
func point_beside(progress: float, lateral: float) -> RallyVec:
	# One search of the lengths for both the point and the heading: the computer drivers ask this in every step.
	var p := _wrap(progress)
	var i := _segment_of(p)
	var f := (p - _cum[i]) / (_cum[i + 1] - _cum[i])
	var at := _point_on(i, f)
	var t := _tangent_on(i, f)
	return RallyVec.new(at.x - t.y * lateral, at.y + t.x * lateral)


# The point the fraction `f` along segment `i`.
func _point_on(i: int, f: float) -> RallyVec:
	var j := (i + 1) % _px.size()
	return RallyVec.new(_px[i] + (_px[j] - _px[i]) * f, _py[i] + (_py[j] - _py[i]) * f)


func _tangent_on(i: int, f: float) -> RallyVec:
	var j := (i + 1) % _px.size()
	var dx := _hx[i] + (_hx[j] - _hx[i]) * f
	var dy := _hy[i] + (_hy[j] - _hy[i]) * f
	var l := sqrt(dx * dx + dy * dy)
	return RallyVec.new(dx / l, dy / l)


## The point `away` tiles from the road's middle, straight out through (x, y); null for the middle itself.
func at_distance(x: float, y: float, away: float) -> RallyVec:
	var c := point_at(nearest_progress(x, y))
	var dist := sqrt((x - c.x) * (x - c.x) + (y - c.y) * (y - c.y))
	if dist <= 0.0:
		return null
	return RallyVec.new(c.x + (x - c.x) / dist * away, c.y + (y - c.y) / dist * away)


## Until widen(), the questions are about points of the straight move from (x0, y0) to (x1, y1) only, and each is
## answered sooner with the same answer.
func narrow(x0: float, y0: float, x1: float, y1: float) -> void:
	_search.narrow(x0, y0, x1, y1)


func widen() -> void:
	_search.widen()


## Of the narrowed move only, for the move by (dx, dy) from (x, y): true only when every spot of its first half, down
## to the smallest part a halving asks about, is surely more than `than` tiles from the centerline.
func leaves(x: float, y: float, dx: float, dy: float, than: float) -> bool:
	return _search.leaves(x, y, dx, dy, than)


## For reaches(): the places whose closest point can lie within `back` tiles before one of `ends` (progresses).
func cells_reaching(ends: PackedFloat64Array, back: float) -> PackedByteArray:
	var wanted := PackedByteArray()
	wanted.resize(_px.size())
	for i in _px.size():
		var long := _cum[i + 1] - _cum[i]
		for end: float in ends:
			if fposmod(end - _cum[i] + EDGE_SLACK_TILES, length()) <= back + long + 2.0 * EDGE_SLACK_TILES:
				wanted[i] = 1
	return _search.cells_listing(wanted)


## False only when nearest_progress(x, y) surely lies in none of those stretches.
func reaches(cells: PackedByteArray, x: float, y: float) -> bool:
	return _search.in_cells(cells, x, y)


## Progress of the centerline point closest to (x, y), in 0..length.
func nearest_progress(x: float, y: float) -> float:
	var n := _nearest(x, y)
	var i := int(n[0])
	return _wrap(_cum[i] + n[1] * (_cum[i + 1] - _cum[i]))


## Distance from (x, y) to the centerline, in tiles.
func distance_to_centerline(x: float, y: float) -> float:
	return _nearest(x, y)[2]


## True when (x, y) is within half the road width of the centerline.
func is_on_road(x: float, y: float) -> bool:
	return distance_to_centerline(x, y) <= road_width / 2.0 + EDGE_SLACK_TILES


## Signed offset from the centerline: positive to the right of the heading.
func lateral_offset(x: float, y: float) -> float:
	var n := _nearest(x, y)
	var i := int(n[0])
	var j := (i + 1) % _px.size()
	var dx := _px[j] - _px[i]
	var dy := _py[j] - _py[i]
	var l := sqrt(dx * dx + dy * dy)
	var cx := _px[i] + dx * n[1]
	var cy := _py[i] + dy * n[1]
	return ((x - cx) * -dy + (y - cy) * dx) / l


func _sample() -> void:
	var n := waypoints.size()
	for i in n:
		var around: Array[RallyVec] = [
			waypoints[(i - 1 + n) % n], waypoints[i], waypoints[(i + 1) % n], waypoints[(i + 2) % n]]
		var dx := around[2].x - around[1].x
		var dy := around[2].y - around[1].y
		var steps := maxi(2, ceili(sqrt(dx * dx + dy * dy) / SAMPLE_STEP_TILES))
		for s in steps:
			var q := Spline.point(around, float(s) / steps)
			_px.append(q.x)
			_py.append(q.y)


func _measure() -> void:
	var m := _px.size()
	_cum.resize(m + 1)
	_cum[0] = 0.0
	for i in m:
		var j := (i + 1) % m
		var dx := _px[j] - _px[i]
		var dy := _py[j] - _py[i]
		_cum[i + 1] = _cum[i] + sqrt(dx * dx + dy * dy)


# The unit direction from the previous sample to the next one, so headings change smoothly.
func _head() -> void:
	var m := _px.size()
	_hx.resize(m)
	_hy.resize(m)
	for i in m:
		var a := (i - 1 + m) % m
		var b := (i + 1) % m
		var dx := _px[b] - _px[a]
		var dy := _py[b] - _py[a]
		var l := sqrt(dx * dx + dy * dy)
		_hx[i] = dx / l
		_hy[i] = dy / l


func _wrap(p: float) -> float:
	var l := length()
	var w := fposmod(fposmod(p, l) + l, l)
	return 0.0 if w >= l else w


# The sample index whose arc range holds p (p already wrapped).
func _segment_of(p: float) -> int:
	# The array's own binary search, not a loop in script: every place asked for along the road passes here. It gives
	# the first length past p; the last one of all is the loop's end, which no sample starts at.
	return mini(_cum.bsearch(p, false) - 1, _px.size() - 1)


# The closest centerline point as [segment index, fraction along it, distance].
func _nearest(x: float, y: float) -> PackedFloat64Array:
	return _search.find(x, y)
