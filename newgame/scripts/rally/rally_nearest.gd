## The closest point of a closed polyline, with the same answer to the last bit as measuring every segment in order and
## keeping the first of the closest. Two things make it fast: the last few answers are kept by their exact point, and a
## grid built once lists for each cell the segments that can be closest anywhere in it.
extends RefCounted

## Cell side. Picked by measuring on a PC: 0.5 builds in about 25 ms; 0.25 takes over twice that to save about 1 us a
## new point, and the build happens at the start of a race.
const CELL_TILES := 0.5
## The grid reaches this far past the polyline's own points on every side: a car is on the road, well inside. A point
## outside takes every segment.
const MARGIN_TILES := 2.0
## Fine cells a side of one coarse cell (the build's first, rough pass).
const CELLS_IN_COARSE := 4
## Added to a cell's bound so that rounding can never drop a segment.
const SLACK_TILES := 1e-6
## Answers kept: two for each of 8 cars. In a recorded race 8 answer fewer of the repeats, 32 no more.
const MEMORY := 16
## The smallest part of a move leaves() answers for: under the smallest a stopped move is halved to (1/2^18).
const LEAST_PART := 1.0 / 262144.0
## More than rounding can put between two measures of one distance in tiles.
const ROUNDING_TILES := 1e-11

## Segments measured by the last find(); 0 when the answer was remembered.
var looked := 0
## The grid's near and far corner in tiles (each component a 64-bit float, which a Vector2 would not be), and its cells.
var from_x := 0.0
var from_y := 0.0
var to_x := 0.0
var to_y := 0.0
var columns := 0
var rows := 0

var _ax := PackedFloat64Array()
var _ay := PackedFloat64Array()
var _dx := PackedFloat64Array()
var _dy := PackedFloat64Array()
var _len2 := PackedFloat64Array()
## Segment numbers, ascending within each list: first all of them, then one list a cell, row by row. Cell c's list is
## _list[_from[c] .. _from[c + 1] - 1].
var _list := PackedInt32Array()
var _from := PackedInt32Array()
## The segments of the move narrow() named; empty when the grid picks them.
var _among := PackedInt32Array()
var _memory_x := PackedFloat64Array()
var _memory_y := PackedFloat64Array()
var _memory: Array[PackedFloat64Array] = []
var _oldest := 0


func _init(px: PackedFloat64Array, py: PackedFloat64Array) -> void:
	var m := px.size()
	for i in m:
		var j := (i + 1) % m
		_ax.append(px[i])
		_ay.append(py[i])
		_dx.append(px[j] - px[i])
		_dy.append(py[j] - py[i])
		_len2.append(_dx[i] * _dx[i] + _dy[i] * _dy[i])
		_list.append(i)
	_size_grid(px, py)
	_build_grid()
	# No point equals NAN, so an empty place never answers.
	_memory_x.resize(MEMORY)
	_memory_x.fill(NAN)
	_memory_y.resize(MEMORY)
	_memory.resize(MEMORY)


## The segments, ascending, that can be closest to some point of the straight move from (x0, y0) to (x1, y1): what
## find() takes to answer many points of one move. All of them when the move leaves the grid.
func along(x0: float, y0: float, x1: float, y1: float) -> PackedInt32Array:
	if not (_on_grid(x0, y0) and _on_grid(x1, y1)):
		return _list.slice(0, _ax.size())
	# A closest segment is listed by its point's cell, and the move's cells lie between those of its ends.
	var among := PackedInt32Array()
	var cells := 0
	for row in range(_row(minf(y0, y1)), _row(maxf(y0, y1)) + 1):
		for column in range(_column(minf(x0, x1)), _column(maxf(x0, x1)) + 1):
			var cell := row * columns + column
			among.append_array(_list.slice(_from[cell], _from[cell + 1]))
			cells += 1
	# A segment listed by two cells is then there twice, side by side: measuring it again changes no answer.
	if cells > 1:
		among.sort()
	var length := sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0))
	return _within((x0 + x1) / 2.0, (y0 + y1) / 2.0, length, among)


## Until widen(), find() is asked only about points of the straight move from (x0, y0) to (x1, y1).
func narrow(x0: float, y0: float, x1: float, y1: float) -> void:
	_among = along(x0, y0, x1, y1)


func widen() -> void:
	_among.clear()


## [segment index, fraction along it, distance] of the closest point to (x, y). The caller must not change it.
## The segments measured are the narrowed move's, else the cell's, else (off the grid) all. _on_grid, _row and _column
## are written out here: three calls more cost this often asked function a third of its time again.
func find(x: float, y: float) -> PackedFloat64Array:
	# The array's own search, not a loop in script: every question passes here, a remembered one and a new one alike.
	var known := _memory_x.find(x)
	while known >= 0:
		if _memory_y[known] == y:
			looked = 0
			return _memory[known]
		known = _memory_x.find(x, known + 1)
	var list := _list if _among.is_empty() else _among
	var first := 0
	var end := _ax.size() if _among.is_empty() else _among.size()
	if _among.is_empty() and x >= from_x and x < to_x and y >= from_y and y < to_y:
		var column := mini(int((x - from_x) / CELL_TILES), columns - 1)
		var cell := mini(int((y - from_y) / CELL_TILES), rows - 1) * columns + column
		first = _from[cell]
		end = _from[cell + 1]
	var best_segment := 0
	var best_t := 0.0
	var best_distance := INF
	for k in range(first, end):
		var i := list[k]
		var ax := _ax[i]
		var ay := _ay[i]
		var dx := _dx[i]
		var dy := _dy[i]
		var t := clampf(((x - ax) * dx + (y - ay) * dy) / _len2[i], 0.0, 1.0)
		var qx := ax + dx * t
		var qy := ay + dy * t
		var distance := sqrt((x - qx) * (x - qx) + (y - qy) * (y - qy))
		if distance < best_distance:
			best_segment = i
			best_t = t
			best_distance = distance
	looked = end - first
	var found := PackedFloat64Array([best_segment, best_t, best_distance])
	_memory_x[_oldest] = x
	_memory_y[_oldest] = y
	_memory[_oldest] = found
	_oldest = (_oldest + 1) % MEMORY
	return found


## Of the narrowed move only, which starts at (x, y) and goes by (dx, dy): true only when every spot from LEAST_PART to
## half of it is surely more than `than` from every segment. A segment's distance along a straight move bends upward
## only, so it stays above the line it starts on, and a line above `than` at both ends is above it between.
func leaves(x: float, y: float, dx: float, dy: float, than: float) -> bool:
	var bound := than + ROUNDING_TILES
	for i in _among:
		# No direction: find() never answers with it.
		if _len2[i] == 0.0:
			continue
		var sx := _dx[i]
		var sy := _dy[i]
		var t := clampf(((x - _ax[i]) * sx + (y - _ay[i]) * sy) / _len2[i], 0.0, 1.0)
		var ex := x - (_ax[i] + sx * t)
		var ey := y - (_ay[i] + sy * t)
		var distance := sqrt(ex * ex + ey * ey)
		if distance <= 0.0:
			return false
		# How fast this segment's distance grows along the move, at its start.
		var grows := (ex * dx + ey * dy) / distance
		if distance + minf(grows * LEAST_PART, grows * 0.5) <= bound:
			return false
	return not _among.is_empty()


## One byte a cell: 1 where the cell lists a segment that `wanted` (one byte a segment) has marked.
func cells_listing(wanted: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(columns * rows)
	for cell in out.size():
		for k in range(_from[cell], _from[cell + 1]):
			if wanted[_list[k]] != 0:
				out[cell] = 1
				break
	return out


## False only where find() can never answer (x, y) with a segment of the ones `cells` came from; true off the grid.
## _on_grid, _row and _column are written out as in find(): the drawing asks this for every car of every picture.
func in_cells(cells: PackedByteArray, x: float, y: float) -> bool:
	if x < from_x or x >= to_x or y < from_y or y >= to_y:
		return true
	var column := mini(int((x - from_x) / CELL_TILES), columns - 1)
	return cells[mini(int((y - from_y) / CELL_TILES), rows - 1) * columns + column] != 0


## Segments listed by all cells together.
func listed() -> int:
	return _list.size() - _ax.size()


func _on_grid(x: float, y: float) -> bool:
	return x >= from_x and x < to_x and y >= from_y and y < to_y


# The last cell also takes a point that rounds up onto the far edge.
func _column(x: float) -> int:
	return mini(int((x - from_x) / CELL_TILES), columns - 1)


func _row(y: float) -> int:
	return mini(int((y - from_y) / CELL_TILES), rows - 1)


func _size_grid(px: PackedFloat64Array, py: PackedFloat64Array) -> void:
	var low_x := INF
	var low_y := INF
	var high_x := -INF
	var high_y := -INF
	for i in px.size():
		low_x = minf(low_x, px[i])
		low_y = minf(low_y, py[i])
		high_x = maxf(high_x, px[i])
		high_y = maxf(high_y, py[i])
	from_x = low_x - MARGIN_TILES
	from_y = low_y - MARGIN_TILES
	columns = ceili((high_x + MARGIN_TILES - from_x) / CELL_TILES)
	rows = ceili((high_y + MARGIN_TILES - from_y) / CELL_TILES)
	to_x = from_x + columns * CELL_TILES
	to_y = from_y + rows * CELL_TILES


# Coarse cells first, then each fine cell picks only among its coarse cell's segments: the closest segment anywhere in
# the fine cell is also closest somewhere in the coarse one.
func _build_grid() -> void:
	var all := _list.duplicate()
	var side := CELLS_IN_COARSE * CELL_TILES
	var coarse_columns := ceili(float(columns) / CELLS_IN_COARSE)
	var coarse: Array[PackedInt32Array] = []
	for row in ceili(float(rows) / CELLS_IN_COARSE):
		for column in coarse_columns:
			coarse.append(_can_be_closest(column, row, side, all))
	for row in rows:
		for column in columns:
			var among := coarse[row / CELLS_IN_COARSE * coarse_columns + column / CELLS_IN_COARSE]
			_from.append(_list.size())
			_list.append_array(_can_be_closest(column, row, CELL_TILES, among))
	_from.append(_list.size())


# The segments of `among` that can be closest to a point of this cell. A point is at most half a diagonal from the
# center, so its closest segment is at most a whole diagonal farther from the center than the center's closest one.
func _can_be_closest(column: int, row: int, side: float, among: PackedInt32Array) -> PackedInt32Array:
	var x := from_x + (column + 0.5) * side
	var y := from_y + (row + 0.5) * side
	return _within(x, y, side * sqrt(2.0), among)


# The segments of `among` whose distance from (x, y) is at most `spread` more than the closest one's.
func _within(x: float, y: float, spread: float, among: PackedInt32Array) -> PackedInt32Array:
	var kept := PackedInt32Array()
	var away := PackedFloat64Array()
	var closest := INF
	for i in among:
		# No direction, so no nearest point: the scan never answers with it. Its NaN would also poison closest below.
		if _len2[i] == 0.0:
			continue
		var t := clampf(((x - _ax[i]) * _dx[i] + (y - _ay[i]) * _dy[i]) / _len2[i], 0.0, 1.0)
		var qx := x - _ax[i] - _dx[i] * t
		var qy := y - _ay[i] - _dy[i] * t
		var distance := sqrt(qx * qx + qy * qy)
		kept.append(i)
		away.append(distance)
		closest = minf(closest, distance)
	var bound := closest + spread + SLACK_TILES
	var out := PackedInt32Array()
	for k in kept.size():
		if away[k] <= bound:
			out.append(kept[k])
	return out
