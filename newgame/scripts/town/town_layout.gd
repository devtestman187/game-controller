## The town's numbers, and nothing else: the row of lots along the street, the spots on each lot and the camera that
## holds them. The places are the approved look's (front yards), in world units (a race car is 1.9 wide).
extends RefCounted

const Lot := preload("res://scripts/town/town_lot.gd")
const End := preload("res://scripts/town/town_end.gd")

const LOTS_MOST := 8
## Up to this many lots are wide, with the older rewards beside the newest: letters and toys can be large then.
const WIDE_MOST := 2
const APART_WIDE := 12.4
const APART_NARROW := 6.5
## The lawn lies a little over the ground, so that the two never flicker.
const LAWN_Y := 0.06
## How far a lot reaches back from its front edge at z 0.
const DEEP := 8.4
## The far and near edges (z) of the pavement and of the street in front of the lots.
const PAVEMENT_Z := Vector2(0.5, 1.7)
const STREET_Z := Vector2(1.9, 5.7)
## A long lens from well above, so that the far lots look about as large as the near ones.
const FOV_DEG := 26.0
const PITCH_DEG := 33.0
## The share of the screen's width left free at each side.
const SIDE_SHARE := 0.015

const WIDE_SCALES := Vector3(0.1, 0.04, 1.35)
const NARROW_SCALES := Vector3(0.082, 0.035, 0.95)
## Where each champion's feet stand, left to right, and their size; empty while the party goes on.
var champions: Array[Vector3] = []
var champion_scale := 0.0
var end: End
var count: int
var wide: bool
## From one lot's middle to the next.
var apart: float
var lots: Array[Lot] = []


## A phone, which shows its own lot alone, asks for one lot. A number outside 1 to 8 is held to it.
func _init(lot_count: int) -> void:
	count = clampi(lot_count, 1, LOTS_MOST)
	wide = count <= WIDE_MOST
	apart = APART_WIDE if wide else APART_NARROW
	for i in count:
		var at := Vector3((i - (count - 1) * 0.5) * apart, LAWN_Y, 0.0)
		lots.append(_wide_lot(at) if wide else _narrow_lot(at))


## The end of the party: the champions of the lots `winners` stand large on the street, and the camera is the end's
## own. `at_home` are the lots whose own toy still stands; `below_px` is what the page keeps under the picture.
func stage(winners: Array[int], at_home: Array[int], size: Vector2, below_px: float) -> void:
	end = End.new(lots, winners, at_home, Vector3(size.x, size.y, below_px), FOV_DEG)
	champions = end.feet
	champion_scale = end.scale


## From the middle of the row to its end.
func row_half() -> float:
	return count * apart * 0.5


## Where the camera stands, at its fixed angle, so that the named lots (all of them when none is named) are inside
## the screen less what is taken above and below it, and as large as can be. FOV_DEG is its upright angle.
func camera(size: Vector2, above_px: float, below_px: float, only: Array[int] = []) -> Transform3D:
	if end != null and only.is_empty():
		return end.eye
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-PITCH_DEG))
	var tan_v := tan(deg_to_rad(FOV_DEG) * 0.5)
	# The slopes of the free part's edges, as seen from the camera.
	var right := (1.0 - 2.0 * SIDE_SHARE) * tan_v * size.x / size.y
	# Close up on named lots the picture keeps room over them: there the new reward falls in.
	var high := (1.0 - 2.0 * above_px / size.y) * tan_v
	var low := (2.0 * below_px / size.y - 1.0) * tan_v
	var above := -INF
	var below := INF
	var east := -INF
	var west := INF
	for lot in _named(only):
		for p in lot.corners:
			var q := basis.inverse() * p
			above = maxf(above, q.y + high * q.z)
			below = minf(below, q.y + low * q.z)
			east = maxf(east, q.x + right * q.z)
			west = minf(west, q.x - right * q.z)
	var far := maxf((above - below) / (high - low), (east - west) / (2.0 * right))
	return Transform3D(basis, basis * Vector3((east + west) * 0.5,
		(above - high * far + below - low * far) * 0.5, far))


func _named(only: Array[int]) -> Array[Lot]:
	if only.is_empty():
		return lots
	var out: Array[Lot] = []
	for i in only:
		out.append(lots[i])
	return out


func _lot(at: Vector3, scales: Vector3) -> Lot:
	var lot := Lot.new()
	lot.middle_x = at.x
	lot.newest_scale = scales.x
	lot.older_scale = scales.y
	lot.toy_scale = scales.z
	return lot


# The toy on the left, the newest reward right of the middle, the older ones in a row before it.
func _wide_lot(at: Vector3) -> Lot:
	var lot := _lot(at, WIDE_SCALES)
	lot.newest = at + Vector3(1.7, 0, -4.9)
	lot.older = [at + Vector3(-0.7, 0, -0.6), at + Vector3(1.6, 0, -0.6), at + Vector3(3.9, 0, -0.6)]
	lot.toy = at + Vector3(-3.7, 0, -3.4)
	lot.card = at + Vector3(-3.7, 0, 0.4)
	lot.more = at + Vector3(5.5, 0, -0.1)
	lot.corners = [at + Vector3(-5.9, 0, 1.4), at + Vector3(5.9, 0, 1.4), at + Vector3(0, 8.0, -4.9)]
	return lot


# The same, closer together, with the card on the street.
func _narrow_lot(at: Vector3) -> Lot:
	var lot := _lot(at, NARROW_SCALES)
	lot.newest = at + Vector3(0.75, 0, -5.5)
	lot.older = [at + Vector3(-2.15, 0, -0.7), at + Vector3(-0.1, 0, -0.7), at + Vector3(1.95, 0, -0.7)]
	lot.toy = at + Vector3(-2.2, 0, -4.0)
	lot.card = at + Vector3(0, 0, 2.3)
	lot.more = at + Vector3(2.5, 0, 1.5)
	lot.corners = [at + Vector3(-3.1, 0, 3.6), at + Vector3(3.1, 0, 3.6), at + Vector3(0, 7.0, -5.5)]
	return lot
