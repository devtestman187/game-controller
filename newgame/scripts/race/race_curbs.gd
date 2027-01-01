## The road's edge: red and white blocks in the bends (inside all along, outside where a car drifts wide on the way
## out), and elsewhere a white line next to the road with a blue band outside it. Where a bend is comes from the road's
## own shape, so it works on any track and width. Each side is cut into an even number of equal blocks along the curb.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Map := preload("res://scripts/race/race_map.gd")

const CURB_TILES := 0.15
const LINE_TILES := 0.065
const BLOCK_TILES := 0.5
const RED := Color("#d63031")
const BLUE := Color("#2f6fd0")
## Over the road (0.04), under the dashes.
const HIGH_UNITS := 0.05
## The curb reaches this far over the road's edge, so that no ground shows between them.
const LAP_TILES := 0.006
## The road's shape and the curb's length are looked at every this much of the road, the curvature over this far each way.
const SAMPLE_TILES := 0.1
const TURN_HALF_TILES := 0.3
## A bend turns at least this much a tile.
const BEND_RAD_PER_TILE := 0.35
## Inside: a bend within this far before or after. Outside: a bend that ended within this far behind, on a road that is
## straight again this far ahead.
const INSIDE_TILES := 0.6
const EXIT_TILES := 1.2
const AHEAD_TILES := 0.7
const STRAIGHT_RAD_PER_TILE := 0.3
## No run of blocks and no gap between runs is shorter than this.
const LEAST_BLOCKS := 4
## Where the road turns at most FLAT_RAD_PER_TILE it is cut only this far apart: the chord then leaves the road's shape
## by under 0.04 tile, and the curb lies on the same chord as the road, so nothing shows between them.
const LONGEST_TILES := 1.5
const FLAT_RAD_PER_TILE := 0.12


## One side's blocks: `edges` is each block's start and the last one's end, in progress; `bent` which blocks are red
## and white; `red` which of those are the red ones.
class Layout extends RefCounted:
	var blocks := 0
	var edges := PackedFloat64Array()
	var bent: Array[bool] = []
	var red: Array[bool] = []


var _track: RallyTrack
## The curvature at each sample, signed: positive turns toward the right side.
var _turns := PackedFloat64Array()
var _layouts: Dictionary[float, Layout] = {}


func _init(track: RallyTrack) -> void:
	_track = track


## The blocks of the side -1 (left) or 1 (right), worked out once.
func layout(side: float) -> Layout:
	if not _layouts.has(side):
		_layouts[side] = _work_out(side)
	return _layouts[side]


## Where the road pieces pieces.x to pieces.y (each `step` long) are cut: at every piece where the road turns, and on
## the straights only every LONGEST_TILES, which saves triangles that show nothing.
func cuts(pieces: Vector2i, step: float) -> PackedFloat64Array:
	look_at_the_bends()
	var out := PackedFloat64Array([pieces.x * step])
	for i in range(pieces.x + 1, pieces.y + 1):
		var from := out[-1]
		if i == pieces.y or (i + 1) * step - from > LONGEST_TILES or not _straight(from, (i + 1) * step):
			out.append(i * step)
	return out


func _straight(from: float, to: float) -> bool:
	var sample := _track.length() / _turns.size()
	for k in range(floori(from / sample), ceili(to / sample) + 1):
		if absf(_turns[posmod(k, _turns.size())]) > FLAT_RAD_PER_TILE:
			return false
	return true


## The curb of both sides beside the road segment span.x to span.y.
func draw(m: Models.Mesher, span: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		_draw_side(m, span, side)


func _draw_side(m: Models.Mesher, span: Vector2, side: float) -> void:
	var plan := layout(side)
	var half := _track.road_width / 2.0
	var in_from := Map.on_road(_track, span.x, side * (half - LAP_TILES), HIGH_UNITS)
	var in_to := Map.on_road(_track, span.y, side * (half - LAP_TILES), HIGH_UNITS)
	var from: float = span.x
	var near := in_from
	var far := Map.on_road(_track, from, side * (half + CURB_TILES), HIGH_UNITS)
	var k := plan.edges.bsearch(from, false) - 1
	while from < span.y:
		# A white line and blue band run on unbroken over the blocks: only red and white blocks are cut apart.
		while k + 1 < plan.blocks and not plan.bent[k] and not plan.bent[k + 1] and plan.edges[k + 1] < span.y:
			k += 1
		var to := minf(span.y, plan.edges[k + 1]) if k + 1 < plan.blocks else float(span.y)
		# The inner edge follows the road piece's straight side, the outer one the bend.
		var next_near := in_from.lerp(in_to, (to - span.x) / (span.y - span.x))
		var next_far := Map.on_road(_track, to, side * (half + CURB_TILES), HIGH_UNITS)
		var across: Array[Vector3] = [near, next_near, next_far, far]
		if plan.bent[k]:
			_quad(m, across, side, RED if plan.red[k] else Kit.WHITE)
		else:
			var share := (LINE_TILES + LAP_TILES) / (CURB_TILES + LAP_TILES)
			var mid := near.lerp(far, share)
			var next_mid := next_near.lerp(next_far, share)
			_quad(m, [near, next_near, next_mid, mid], side, Kit.WHITE)
			_quad(m, [mid, next_mid, next_far, far], side, BLUE)
		from = to
		near = next_near
		far = next_far
		k += 1


# Corners: near from, near to, far to, far from; turned over on the left side, so that both face up.
func _quad(m: Models.Mesher, corners: Array[Vector3], side: float, color: Color) -> void:
	if side < 0.0:
		corners.reverse()
	m.quad(corners, color)


func _work_out(side: float) -> Layout:
	look_at_the_bends()
	var count := _turns.size()
	var step := _track.length() / count
	var lateral := side * (_track.road_width / 2.0 + CURB_TILES / 2.0)
	# How long the curb is from the start to each sample.
	var along := PackedFloat64Array([0.0])
	var at := Map.on_road(_track, 0.0, lateral, 0.0)
	for i in count:
		var next := Map.on_road(_track, (i + 1) * step, lateral, 0.0)
		along.append(along[i] + at.distance_to(next) / Map.UNITS_PER_TILE)
		at = next
	var out := Layout.new()
	out.blocks = maxi(1, roundi(along[count] / BLOCK_TILES / 2.0)) * 2
	var each := along[count] / out.blocks
	out.edges.append(0.0)
	for k in range(1, out.blocks):
		var i := along.bsearch(k * each) - 1
		out.edges.append((i + (k * each - along[i]) / (along[i + 1] - along[i])) * step)
	out.edges.append(_track.length())
	for k in out.blocks:
		var i := clampi(roundi((out.edges[k] + out.edges[k + 1]) / 2.0 / step), 0, count - 1)
		out.bent.append(_bends_here(i, side))
	_even_out(out.bent)
	_make_odd(out.bent)
	out.red = _reds(out.bent)
	return out


## The road's curvature, asked once: a piece of its own when the curb is built ahead.
func look_at_the_bends() -> void:
	if not _turns.is_empty():
		return
	var count := roundi(_track.length() / SAMPLE_TILES)
	var step := _track.length() / count
	var headings := PackedFloat64Array()
	for i in count:
		var t: RallyVec = _track.tangent_at(i * step)
		headings.append(atan2(t.y, t.x))
	var reach := roundi(TURN_HALF_TILES / step)
	for i in count:
		var turned := angle_difference(headings[posmod(i - reach, count)], headings[(i + reach) % count])
		_turns.append(turned / (2.0 * reach * step))


# The most the road turns toward `toward` (+1 right) from `from` to `to` tiles past sample `i`.
func _sharpest(i: int, toward: float, from: float, to: float) -> float:
	var step := _track.length() / _turns.size()
	var out := 0.0
	for k in range(roundi(from / step), roundi(to / step) + 1):
		out = maxf(out, _turns[posmod(i + k, _turns.size())] * toward)
	return out


func _bends_here(i: int, side: float) -> bool:
	if _sharpest(i, side, -INSIDE_TILES, INSIDE_TILES) > BEND_RAD_PER_TILE:
		return true
	var ahead := roundi(AHEAD_TILES / (_track.length() / _turns.size()))
	if absf(_turns[(i + ahead) % _turns.size()]) >= STRAIGHT_RAD_PER_TILE:
		return false
	return _sharpest(i, -side, -EXIT_TILES, 0.0) > BEND_RAD_PER_TILE


# Round the closed side: short runs of blocks grow, one block at each end in turn, then short gaps close.
static func _even_out(bent: Array[bool]) -> void:
	for want: bool in [true, false]:
		var short := _short_run(bent, want)
		while short.y > 0:
			if want:
				var add := short.x - 1 if short.y % 2 == 0 else short.x + short.y
				bent[posmod(add, bent.size())] = true
			else:
				for k in short.y:
					bent[(short.x + k) % bent.size()] = true
			short = _short_run(bent, want)


# A white block at a run's end lies beside the white line and reads as a longer white piece, so every run is odd and can
# begin and end red. An even run takes a block from a gap beside it that can spare one, else gives its last block back,
# else (too short for that) joins the next run.
static func _make_odd(bent: Array[bool]) -> void:
	var count := bent.size()
	var run := _even_run(bent)
	while run.y > 0:
		var after := run.x + run.y
		if _length_from(bent, after, 1) > LEAST_BLOCKS:
			bent[after % count] = true
		elif _length_from(bent, run.x - 1, -1) > LEAST_BLOCKS:
			bent[posmod(run.x - 1, count)] = true
		elif run.y > LEAST_BLOCKS + 1:
			bent[(after - 1) % count] = false
		else:
			for k in _length_from(bent, after, 1):
				bent[(after + k) % count] = true
		run = _even_run(bent)


# How many blocks from `from` on, going `step` (1 or -1), are like the one there.
static func _length_from(bent: Array[bool], from: int, step: int) -> int:
	var count := bent.size()
	var long := 1
	while long < count and bent[posmod(from + long * step, count)] == bent[posmod(from, count)]:
		long += 1
	return long


# (start, length) of a run of blocks with an even length, or (0, 0).
static func _even_run(bent: Array[bool]) -> Vector2i:
	for i in bent.size():
		if bent[i] and not bent[i - 1]:
			var long := _length_from(bent, i, 1)
			if long % 2 == 0:
				return Vector2i(i, long)
	return Vector2i.ZERO


# Red and white in turn along each run, from red.
static func _reds(bent: Array[bool]) -> Array[bool]:
	var out: Array[bool] = []
	out.resize(bent.size())
	var gap := maxi(0, bent.find(false))
	var along := 0
	for off in bent.size():
		var k := (gap + off) % bent.size()
		along = along + 1 if bent[k] else 0
		out[k] = along % 2 == 1
	return out


# (start, length) of a run of `value` shorter than the least, or (0, 0).
static func _short_run(bent: Array[bool], value: bool) -> Vector2i:
	for i in bent.size():
		if bent[i] != value or bent[i - 1] == value:
			continue
		var long := 1
		while bent[(i + long) % bent.size()] == value:
			long += 1
		if long < LEAST_BLOCKS:
			return Vector2i(i, long)
	return Vector2i.ZERO
