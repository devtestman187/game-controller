## How the trophy house's cameras see into a floor, as three slopes: how far a line of sight moves down, up or
## sideways for each unit it goes back from the front edges. A prize fitted by them is behind no ledge, beam, roof or
## pillar. The golden floor's prize stands before the frame instead: its slopes say how far a line of sight moves down
## or up for each unit the prize comes forward of the stars and the roof's edge, so that it covers neither.
## The cameras are house_layout.gd's: each slope is the steepest of the nearest and the farthest of them.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")

## The edge that stands furthest forward, the roof's awning (z): the front of every other edge is just behind it.
const EDGE_Z := 1.48
## The most floors a house gets (7 games, the last one counting twice), which gives the farthest camera.
const FLOORS_MOST := 8
## The faces of the stars (z), in front of the frame.
const STAR_Z := 1.49


## Worked out once: a floor at one height looks the same in every house. At most 2 kinds of frame, 3 star counts,
## 8 row sizes and about 40 heights: a few kilobytes.
static var _kept: Dictionary[String, Vector3] = {}


## (down, up, sideways) for the floor standing at `foot` in a row of `houses`, each 0 or more.
static func slopes(each: HouseFloor, houses: int, foot: float) -> Vector3:
	var key := "%s %d %d %.3f" % [each.golden, each.stars, houses, foot]
	if not _kept.has(key):
		_kept[key] = _worked_out(each, houses, foot)
	return _kept[key]


static func _worked_out(each: HouseFloor, houses: int, foot: float) -> Vector3:
	var low := maxf(foot, Sizes.BASE_HIGH)
	var top := HouseMesh.floor_top(each, low)
	var own := top + Sizes.ROOF_HIGH
	var most_parts := FLOORS_MOST * (HouseFloor.PARTS_BARE + HouseFloor.STARS_MOST)
	var tallest := maxf(own, Sizes.BASE_HIGH + Sizes.PART * most_parts + Sizes.ROOF_HIGH)
	# The house furthest out, whose pillars hide the most of one side.
	var across := absf(Layout.places(houses)[0].x)
	var half := HouseMesh.inside(each, houses, low).size.x * 0.5
	var out := Vector3.ZERO
	for eye in Layout.row_eyes(houses, [own, tallest]):
		var seen := _from(eye, top, low + HouseMesh.ledge(each, houses))
		seen.z = maxf(0.0, across - half) / (eye.z - EDGE_Z)
		if each.golden:
			seen = _before(eye, top, low + HouseMesh.star_top(each, houses))
		out = out.max(seen)
	# A closer view and a phone stand right in front of the house: from this floor up to its own roof, to the
	# tallest one's, or (the phone) three floors of 3 stars on.
	var near: Array[Vector3] = []
	for high: float in [own, tallest]:
		near.append_array(Layout.close_eyes(low, high))
	var three := Layout.PHONE_FLOORS * (HouseFloor.PARTS_BARE + HouseFloor.STARS_MOST)
	near.append_array(Layout.phone_eyes(low, minf(low + Sizes.PART * three + Sizes.ROOF_HIGH, tallest)))
	if each.golden:
		near.append_array(_phone_from_below(low, own))
	for eye in near:
		if each.golden:
			out = out.max(_before(eye, top, low + HouseMesh.star_top(each, houses)))
		else:
			out = out.max(_from(eye, top, low + HouseMesh.ledge(each, houses)))
	return out


# A phone shows the floor under the golden one too, and glides up from the foot: halfway it looks up from that much
# lower, where the golden floor is seen already.
static func _phone_from_below(low: float, high: float) -> Array[Vector3]:
	var under := maxf(0.0, low - Sizes.PART * (HouseFloor.PARTS_BARE + HouseFloor.STARS_MOST))
	var out := Layout.phone_eyes(under, high)
	for eye in Layout.phone_eyes(under, high):
		out.append(eye - Vector3(0, under * 0.5, 0))
	return out


# (down, up, 0) for a prize before the frame: down to the stars' top at `stars`, up to the floor's top edge.
static func _before(eye: Vector3, top: float, stars: float) -> Vector3:
	return Vector3(maxf(0.0, eye.y - stars) / (eye.z - STAR_Z), maxf(0.0, top - eye.y) / (eye.z - EDGE_Z), 0)


# (down, up, 0) as seen from `eye`, under the edge at height `ceiling` and over the one at `ledge`.
static func _from(eye: Vector3, ceiling: float, ledge: float) -> Vector3:
	return Vector3(maxf(0.0, eye.y - ceiling), maxf(0.0, ledge - eye.y), 0) / (eye.z - EDGE_Z)
