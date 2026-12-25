## Where the party's end stands: the champions large on the street, the lower, longer camera that has the lots behind
## them as a backdrop, and what on the screen a card must leave free. Numbers only.
extends RefCounted

const Lot := preload("res://scripts/town/town_lot.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Crown := preload("res://scripts/town/town_crown.gd")

## Lower than the town's own, so that the lots stand behind the champions.
const PITCH_DEG := 20.0
## A champion's feet: on the street.
const STAGE_Z := 3.8
const STAGE_Y := 0.06
## A champion's card hangs this far before their feet, past the cup's foot, in the toy's units.
const CARD_AHEAD := 1.4
## Of the screen's height from the top: the champions' feet, and the room under them that their cards need.
const FEET_SHARE := 0.58
const CARD_ROOM_SHARE := 0.16
## Of the screen's height, from a champion's feet to their crown's top: by the number of champions, the wish. It is
## lowered in steps until no champion covers a face.
const WISH_SHARES: Array[float] = [0.44, 0.39, 0.33, 0.31]
const SHARE_STEP := 0.01
const LEAST_SHARE := 0.10
## From the feet to the crown's top, in the toy's units.
const TOY_HIGH := Crown.HEAD_TOP + Crown.TIP + Crown.TIP_BALL
## The cup beside the toy, in the toy's units: at its right foot and in front, under the raised hand.
const CUP_AT := Vector3(2.05, 0, 0.4)
## From a champion's left hand to the far side of the cup at their foot, in the toy's units.
const SPAN := Vector2(-2.2, 3.2)
## What a champion takes, as boxes (x, y, half width, half height) in the toy's units: head, crown, body, the two
## hands and the two arms.
const PARTS: Array[Vector4] = [Vector4(0, 2.1, 1.05, 0.95), Vector4(0, 3.55, 1.0, 0.45), Vector4(0, 0.7, 0.75, 0.95),
	Vector4(-1.65, 2.85, 0.45, 0.45), Vector4(1.8, 3.4, 0.45, 0.45), Vector4(-1.1, 2.05, 0.35, 0.4),
	Vector4(1.2, 2.3, 0.35, 0.55)]
const CUP_BOX := Vector4(2.05, 1.55, 1.25, 1.6)
## A standing toy's face: its middle over the feet and forward, and half its width and height, in the toy's units.
const FACE_AT := Vector3(0, Toy.NECK_HIGH + 1.25, 0.9)
const FACE_HALF := Vector2(0.95, 0.85)
## Kept in view behind: the newest reward, half its width and height in its own units, and a lot's edge inside its
## fences, in world units.
const REWARD_HALF := Vector2(24.0, 40.0)
const EDGE_IN := 0.5
## Kept free at each side and at the top, as shares of the screen.
const SIDE_SHARE := 0.015
const TOP_SHARE := 0.02
## The page's title ends this far down: no champion reaches higher.
const TITLE_SHARE := 0.11
## The camera stays before the middle of the row, so that it need not go further back. Each champion stands as near to
## their place in the middle as no face allows, tried every so far across the street, in world units.
const GRID_STEP := 0.3
const GRID_HALF := 16.0
## Kept between two champions side by side, and around every box, in the toy's units.
const BETWEEN := 0.15
const MARGIN := 0.12
## Of another player's newest reward, at most this share goes behind one champion.
const REWARD_HIDDEN_MOST := 0.62

## Where each champion's feet stand, left to right, and their size.
var feet: Array[Vector3] = []
var scale := 0.0
var eye := Transform3D.IDENTITY
## The lots whose champions stand, left to right, and the lots whose own toy stands at home.
var won: Array[int] = []
var others: Array[int] = []
## On the screen, in px: what the champions take, and the faces of the toys at home.
var taken: Array[Rect2] = []
var faces: Array[Rect2] = []
## On the screen, in px: every player's newest reward at home with the front of its round base.
var newest: Array[Rect2] = []

var _lots: Array[Lot] = []
var _rewards: Array[Rect2] = []
var _size := Vector2.ZERO
var _tan := 0.0
var _feet_share := 0.0


## `screen` is the picture's size (x, y) and what the page keeps under it (z), in px; `fov_deg` the upright angle.
func _init(lots: Array[Lot], winners: Array[int], at_home: Array[int], screen: Vector3, fov_deg: float) -> void:
	_lots = lots
	won = winners
	others = at_home
	_size = Vector2(screen.x, screen.y)
	_tan = tan(deg_to_rad(fov_deg) * 0.5)
	_feet_share = minf(FEET_SHARE, 1.0 - screen.z / screen.y - CARD_ROOM_SHARE)
	var share := WISH_SHARES[mini(won.size(), WISH_SHARES.size()) - 1]
	while share > LEAST_SHARE and not _try(share, true):
		share -= SHARE_STEP
	# A crowd that fits at no such size stands side by side over the faces, smaller still on a squarer screen: every
	# champion must have a place.
	if share <= LEAST_SHARE:
		share = LEAST_SHARE
		while not _try(share, false) and share > SHARE_STEP:
			share -= SHARE_STEP
	_see_the_newest()


func _see_the_newest() -> void:
	for i in won + others:
		var lot := _lots[i]
		var half := REWARD_HALF * lot.newest_scale
		var box := _box(lot.newest + Vector3(0, half.y, 0), half)
		# Seen from above, the base reaches lower than its middle.
		box.size.y += box.size.x * 0.5 * sin(deg_to_rad(PITCH_DEG))
		newest.append(box)


## Stands everything for this share of the height; false when the champions find no places that cover no face.
func _try(share: float, careful: bool) -> bool:
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-PITCH_DEG))
	var stand := basis.inverse() * Vector3(0, STAGE_Y, STAGE_Z)
	var far := _far_enough(basis, stand)
	var pitch := deg_to_rad(PITCH_DEG)
	var lean := (share - _feet_share + 0.5) * 2.0 * _tan * sin(pitch)
	scale = share * 2.0 * _tan * far / (TOY_HIGH * (cos(pitch) + lean))
	eye = Transform3D(basis, basis * Vector3(0, stand.y + (_feet_share - 0.5) * 2.0 * _tan * far, far + stand.z))
	_see_the_others()
	var places := PackedFloat32Array()
	for k in int(GRID_HALF * 2.0 / GRID_STEP) + 1:
		var x := k * GRID_STEP - GRID_HALF
		if _may_stand(x, careful):
			places.append(x)
	var chosen := _side_by_side(places, (SPAN.y - SPAN.x + BETWEEN) * scale)
	if chosen.size() < won.size():
		return false
	feet = []
	taken = []
	for x in chosen:
		feet.append(Vector3(x, STAGE_Y, STAGE_Z))
		taken.append(_whole(_boxes(feet[-1])))
	return true


func _see_the_others() -> void:
	faces = []
	_rewards = []
	for i in others:
		var lot := _lots[i]
		faces.append(_box(lot.toy + FACE_AT * lot.toy_scale, FACE_HALF * lot.toy_scale))
		var reward := REWARD_HALF * lot.newest_scale
		_rewards.append(_box(lot.newest + Vector3(0, reward.y, 0), reward))


# What a champion with their feet at `at` takes on the screen.
func _boxes(at: Vector3) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for part in PARTS:
		out.append(_box(at + Vector3(part.x, part.y, 0) * scale, (Vector2(part.z, part.w) + Vector2.ONE * MARGIN) * scale))
	out.append(_box(at + Vector3(CUP_BOX.x, CUP_BOX.y, CUP_AT.z) * scale, Vector2(CUP_BOX.z, CUP_BOX.w) * scale))
	return out


static func _whole(boxes: Array[Rect2]) -> Rect2:
	var out := boxes[0]
	for one in boxes:
		out = out.merge(one)
	return out


# Whether a champion whose toy stands at `x` is in the picture, covers no face and leaves the rewards to be seen.
func _may_stand(x: float, careful: bool) -> bool:
	var free := Rect2(_size.x * SIDE_SHARE, _size.y * TITLE_SHARE, _size.x * (1.0 - 2.0 * SIDE_SHARE), _size.y)
	var boxes := _boxes(Vector3(x, STAGE_Y, STAGE_Z))
	for part in boxes:
		if not free.encloses(part):
			return false
		for face in faces:
			if careful and part.intersects(face):
				return false
	# The toy alone, without the cup at its foot.
	var toy := _whole(boxes.slice(0, PARTS.size()))
	for reward in _rewards:
		if careful and toy.intersection(reward).get_area() > reward.get_area() * REWARD_HIDDEN_MOST:
			return false
	return true


# One of `places` (rising) for each champion, `apart` or more from each other, as near as can be to a row in the
# middle; empty when there is no such row.
func _side_by_side(places: PackedFloat32Array, apart: float) -> PackedFloat32Array:
	var cost: Array[float] = []
	var rows: Array[PackedFloat32Array] = []
	cost.resize(places.size())
	cost.fill(0.0)
	rows.resize(places.size())
	for n in won.size():
		var ideal := (n - (won.size() - 1) * 0.5) * apart - (SPAN.x + SPAN.y) * 0.5 * scale
		var next: Array[float] = []
		var chains: Array[PackedFloat32Array] = []
		var best := INF
		var best_row := PackedFloat32Array()
		var before := 0
		for k in places.size():
			while n > 0 and before < places.size() and places[before] <= places[k] - apart:
				if cost[before] < best:
					best = cost[before]
					best_row = rows[before]
				before += 1
			var from := 0.0 if n == 0 else best
			next.append(from + (places[k] - ideal) * (places[k] - ideal))
			var row := best_row.duplicate()
			row.append(places[k])
			chains.append(row)
		cost = next
		rows = chains
	var out := PackedFloat32Array()
	var least := INF
	for k in places.size():
		if cost[k] < least:
			least = cost[k]
			out = rows[k]
	return out


## The camera's distance from the champions at which every lot behind them is in the picture.
func _far_enough(basis: Basis, stand: Vector3) -> float:
	var wide := (1.0 - 2.0 * SIDE_SHARE) * _tan * _size.x / _size.y
	var high := 1.0 - 2.0 * TOP_SHARE
	var far := 0.0
	for lot in _lots:
		var half := (_lots[1].middle_x - _lots[0].middle_x) * 0.5 if _lots.size() > 1 else absf(lot.toy.x) + 2.0
		var points: Array[Vector3] = [Vector3(lot.middle_x - half + EDGE_IN, 0, lot.toy.z),
			Vector3(lot.middle_x + half - EDGE_IN, 0, lot.toy.z),
			lot.newest + Vector3(0, REWARD_HALF.y * 2.0 * lot.newest_scale, 0)]
		for p in points:
			var q := basis.inverse() * p
			var behind := stand.z - q.z
			far = maxf(far, absf(q.x) / wide - behind)
			far = maxf(far, (q.y - stand.y - high * _tan * behind) / (_tan * (high + 2.0 * _feet_share - 1.0)))
	return far


## Where a point of the world falls on the screen, in px.
func spot(point: Vector3) -> Vector2:
	var q := eye.affine_inverse() * point
	return _size * 0.5 + Vector2(q.x, -q.y) / -q.z * _size.y * 0.5 / _tan


# A flat box facing the camera around `middle`.
func _box(middle: Vector3, half: Vector2) -> Rect2:
	var low := spot(middle - Vector3(half.x, half.y, 0))
	var high := spot(middle + Vector3(half.x, half.y, 0))
	return Rect2(Vector2(low.x, high.y), Vector2(high.x - low.x, low.y - high.y))
