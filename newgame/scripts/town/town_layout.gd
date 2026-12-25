## The town's numbers, and nothing else: the row of lots along the street, the spots on each lot and the camera that
## holds them. The places are the approved look's (front yards), in world units (a race car is 1.9 wide).
extends RefCounted

const Lot := preload("res://scripts/town/town_lot.gd")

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
## The end of the party. A champion stands on the near side of the street: far enough forward that their head stays
## under the newest rewards at the back.
const CHAMPION_Z := 5.5
## Larger than a lot's own toy, with one lot or two and with more.
const CHAMPION_SCALE_WIDE := 1.75
const CHAMPION_SCALE_NARROW := 1.35
## From a champion's left hand to the far side of the cup at their foot, in the toy's units.
const CHAMPION_SPAN := Vector2(-2.35, 2.9)
## How far before a champion's feet the cup's stand reaches, in the toy's units.
const CHAMPION_FRONT := 1.8
## The cards go down before the champions: their spot is far forward, and the picture keeps this share of the
## screen's height under the champions for them, in one row and with more lots than FEW_LOTS in two.
const END_CARD_Z := 13.0
const CARD_SHARE := 0.19
const CARDS_SHARE := 0.28
const FEW_LOTS := 4
## Of the screen's height, kept over the town at the end.
const END_HEAD_SHARE := 0.015

## Where each champion's feet stand, left to right, and their size; empty while the party goes on.
var champions: Array[Vector3] = []
var champion_scale := 0.0
## The share of the screen's height the camera keeps free at the bottom for the cards.
var cards_share := 0.0
var count: int
var wide: bool
## From one lot's middle to the next.
var apart: float
var lots: Array[Lot] = []


## A phone, which shows its own lot alone, asks for one lot. A number outside 1 to 8 is held to it.
## `champion_count` above 0 is the end of the party: room is made for that many champions in front.
func _init(lot_count: int, champion_count := 0) -> void:
	count = clampi(lot_count, 1, LOTS_MOST)
	wide = count <= WIDE_MOST
	apart = APART_WIDE if wide else APART_NARROW
	for i in count:
		var at := Vector3((i - (count - 1) * 0.5) * apart, LAWN_Y, 0.0)
		lots.append(_wide_lot(at) if wide else _narrow_lot(at))
	if champion_count > 0:
		_make_room(champion_count)


# The champions stand side by side in the middle, smaller only when the row is too short for them; the cards go down
# before their feet.
func _make_room(champion_count: int) -> void:
	champion_scale = CHAMPION_SCALE_WIDE if wide else CHAMPION_SCALE_NARROW
	var span := CHAMPION_SPAN.y - CHAMPION_SPAN.x
	champion_scale *= minf(1.0, count * apart / (champion_count * span * champion_scale))
	var off_middle := (CHAMPION_SPAN.x + CHAMPION_SPAN.y) * 0.5
	for i in champion_count:
		var middle := (i - (champion_count - 1) * 0.5) * span - off_middle
		champions.append(Vector3(middle * champion_scale, LAWN_Y, CHAMPION_Z))
	cards_share = CARD_SHARE if count <= FEW_LOTS else CARDS_SHARE
	var front := CHAMPION_Z + CHAMPION_FRONT * champion_scale
	for lot in lots:
		lot.card.z = END_CARD_Z
		lot.corners.append(Vector3(lot.middle_x, 0, front))
	# The row of champions may be wider than the lots' own ground.
	lots[0].corners.append(Vector3(champions[0].x + CHAMPION_SPAN.x * champion_scale, 0, front))
	lots[-1].corners.append(Vector3(champions[-1].x + CHAMPION_SPAN.y * champion_scale, 0, front))


## From the middle of the row to its end.
func row_half() -> float:
	return count * apart * 0.5


## Where the camera stands, at its fixed angle, so that the named lots (all of them when none is named) are inside
## the screen less what is taken above and below it, and as large as can be. FOV_DEG is its upright angle.
func camera(size: Vector2, above_px: float, below_px: float, only: Array[int] = []) -> Transform3D:
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-PITCH_DEG))
	var tan_v := tan(deg_to_rad(FOV_DEG) * 0.5)
	# The slopes of the free part's edges, as seen from the camera.
	var right := (1.0 - 2.0 * SIDE_SHARE) * tan_v * size.x / size.y
	# Close up on named lots the picture keeps room over them: there the new reward falls in.
	var head := 0.0 if champions.is_empty() else END_HEAD_SHARE
	var high := (1.0 - 2.0 * (above_px / size.y + head)) * tan_v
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
