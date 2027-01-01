## The big screen's framing of a party race: where the camera stands, so that the loop is large and low on the screen
## with the free room above it for the heads; where the loop then lies, for the flat parts beside and inside it; and how
## far a car's picture may be moved and still be wholly on the screen.
extends RefCounted

const View := preload("res://scripts/speed_view.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")

## Shares of the screen's height: the loop's own, and the free ground under it.
const LOOP_SHARE := 0.84
const BELOW_SHARE := 0.025
## A wide board (more tiles across than down) has this free under its curb, as the approved picture has it.
const WIDE_BELOW_SHARE := 0.055
## On a screen narrower than the loop, this share of the width stays free at each side. A wide board's loop with its
## curb is that narrow case at 16:9, and so takes nine tenths of the width.
const SIDE_SHARE := 0.05
## Over every car this share of the height stays free; nothing of a car is nearer than SPARE to another edge.
const TOP_SHARE := 0.015
const SPARE_SHARE := 0.006
## On a wide board no car or head comes nearer any edge than 2.5% of the screen; 0.3% more covers the slack of
## outline(), whose few points miss a head's true top by up to 1.6 px at 1080.
const WIDE_FREE_SHARE := 0.028
## How much more room, in units, clear() is asked for on a wide board: more than those wider margins take.
const WIDE_CLEAR_EXTRA := 2.5
## Places round the loop's edges that the fit is worked out from.
const PLACES := 200
## The directions in which a mesh's furthest points are kept: the neighbors of a cube's middle.
const DIRECTIONS := 27
## What of a car stands outside its body mesh, in the car's units: half a wheel's width past its middle, and the
## wind-up key's wings out and behind its middle.
const WHEEL_HALF_WIDE := 0.23
const KEY_WINGS := Vector3(0.7, 0.0, 0.7)


## True for a board with more tiles across than down, whose loop is framed by the width.
static func wide_board(track: RallyTrack) -> bool:
	return track.board_tiles.x > track.board_tiles.y


## The camera's place for a screen of that size, looking down at the fixed angle.
static func camera_at(track: RallyTrack, size: Vector2) -> Transform3D:
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-View.TILT))
	var tan_v := tan(deg_to_rad(View.FOV) * 0.5)
	var tan_h := tan_v * size.x / size.y
	var broad := wide_board(track)
	var low := tan_v * (-1.0 + 2.0 * (WIDE_BELOW_SHARE if broad else BELOW_SHARE))
	var high := low + tan_v * 2.0 * LOOP_SHARE
	var above := -INF
	var below := INF
	var wide := -INF
	# The wide board's picture counts the curb, so that no part of it comes near an edge.
	for p in road(track, track.road_width / 2.0 + (Scenery.CURB_TILES if broad else 0.0)):
		var q := basis.inverse() * p
		above = maxf(above, q.y + high * q.z)
		below = minf(below, q.y + low * q.z)
		wide = maxf(wide, q.z + absf(q.x) / (tan_h * (1.0 - 2.0 * SIDE_SHARE)))
	var far := maxf((above - below) / (high - low), wide)
	return Transform3D(basis, basis * Vector3(0.0, below - low * far, far))


## The points on both sides of the loop, `beside` tiles from its middle, on the ground.
static func road(track: RallyTrack, beside: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in PLACES:
		for side: float in [-beside, beside]:
			var p: RallyVec = track.point_beside(track.length() * i / PLACES, side)
			out.append(Map.to_world(track, p.x, p.y))
	return out


## The box on a screen of that size that holds the loop out to `beside` tiles from its middle.
static func screen_box(track: RallyTrack, size: Vector2, beside: float) -> Rect2:
	var eye := camera_at(track, size).affine_inverse()
	var points := road(track, beside)
	var box := Rect2(_projected(eye, size, points[0]), Vector2.ZERO)
	for p in points:
		box = box.expand(_projected(eye, size, p))
	return box


static func _projected(eye: Transform3D, size: Vector2, at: Vector3) -> Vector2:
	var q := eye * at
	return size * 0.5 + Vector2(q.x, -q.y) / -q.z / tan(deg_to_rad(View.FOV) * 0.5) * size.y * 0.5


## The box on a screen of that size round points given in the camera's own space, all of them in front of it. It shows
## what the camera's own projection would, without a call to the camera for each point.
static func box_seen(size: Vector2, seen: PackedVector3Array) -> Rect2:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for q in seen:
		var flat := Vector2(q.x, -q.y) / -q.z
		low = low.min(flat)
		high = high.max(flat)
	var scale := size.y * 0.5 / tan(deg_to_rad(View.FOV) * 0.5)
	return Rect2(size * 0.5 + low * scale, (high - low) * scale)


## A few points that reach as far as the mesh does, so that a picture's edge can be found cheaply.
static func outline(mesh: Mesh) -> PackedVector3Array:
	return furthest(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])


## How far the farthest point lies from the origin.
static func longest(points: PackedVector3Array) -> float:
	var out := 0.0
	for p in points:
		out = maxf(out, p.length())
	return out


## Each point once, in the order it first comes in. A mesh repeats a corner for every triangle that has it, about five
## times, and a look at all of them in every direction is what takes long.
static func unique(points: PackedVector3Array) -> PackedVector3Array:
	var seen: Dictionary[Vector3, bool] = {}
	for p in points:
		seen[p] = true
	return PackedVector3Array(seen.keys())


## The same few points out of any points, such as those of several meshes.
static func furthest(all: PackedVector3Array) -> PackedVector3Array:
	var points := unique(all)
	var found := PackedVector3Array()
	found.resize(DIRECTIONS)
	# Direction i and DIRECTIONS - 1 - i are opposite, so one pass finds the furthest point of both.
	@warning_ignore("integer_division")
	for i in DIRECTIONS / 2:
		@warning_ignore("integer_division")
		var way := Vector3(i % 3 - 1, i / 3 % 3 - 1, i / 9 - 1)
		var ahead := points[0]
		var behind := points[0]
		var most := way.dot(ahead)
		var least := most
		for p in points:
			var along := way.dot(p)
			if along > most:
				most = along
				ahead = p
			elif along < least:
				least = along
				behind = p
		found[i] = ahead
		found[DIRECTIONS - 1 - i] = behind
	var out := PackedVector3Array()
	for i in DIRECTIONS:
		# The middle one is no direction. Several directions often end at one point, and every point is paid for in
		# each picture.
		@warning_ignore("integer_division")
		if i != DIRECTIONS / 2 and not out.has(found[i]):
			out.append(found[i])
	return out


## The wheels and the key, which are drawn apart from the body, as points round a car in its own units.
static func fittings(car: Vehicle) -> PackedVector3Array:
	var reach := AABB()
	for at in car.wheels:
		var size := at.basis.get_scale()
		var radius := CarParts.WHEEL_RADIUS * size.y
		var far := Vector3(absf(at.origin.x) + WHEEL_HALF_WIDE * size.x, 2.0 * radius, at.origin.z + radius)
		reach = reach.expand(Vector3(far.x, far.y, at.origin.z - radius)).expand(far)
	var out := PackedVector3Array()
	var key := car.key_at + KEY_WINGS
	for x: float in [-1.0, 1.0]:
		for z: float in [reach.position.z, reach.end.z]:
			out.append(Vector3(x * reach.end.x, 0.0, z))
			out.append(Vector3(x * reach.end.x, reach.end.y, z))
		out.append(Vector3(x * key.x, key.y, key.z))
	return out


## True when a car that lies within `reach` of `at` (in the world) has all of `most` to move in, every way.
## It asks less than room() does and never says more: false only means the outline has to be worked through.
static func clear(eye: Transform3D, size: Vector2, at: Vector3, reach: float, most: float) -> bool:
	var edges := _edges(size)
	var top := edges.x
	var bottom := edges.y
	var side := edges.z
	var cot := edges.w
	var q := eye.affine_inverse() * at
	var up := (top * -q.z - q.y - reach * sqrt(top * top + 1.0)) / (1.0 - top * cot)
	var down := (bottom * -q.z - q.y + reach * sqrt(bottom * bottom + 1.0)) / (1.0 - bottom * cot)
	var wide := side * (-q.z - most * cot) - absf(q.x) - reach * sqrt(side * side + 1.0)
	return up >= most and down <= -most and wide >= most


# The screen's top, bottom and side edges as slopes from the camera (each with its spare), and how much further from the
# camera a picture is for each unit it is moved up. `free` is a share of the screen that every edge keeps at least.
static func _edges(size: Vector2, free := 0.0) -> Vector4:
	var tan_v := tan(deg_to_rad(View.FOV) * 0.5)
	var aspect := size.x / size.y
	return Vector4(tan_v * (1.0 - 2.0 * maxf(TOP_SHARE + SPARE_SHARE, free)),
		-tan_v * (1.0 - 2.0 * maxf(SPARE_SHARE, free)),
		tan_v * (aspect - 2.0 * maxf(SPARE_SHARE, free * aspect)), 1.0 / tan(deg_to_rad(View.TILT)))


## How far a car drawn as `points` (in the world) may be moved along the ground and stay wholly on the screen, measured
## on the screen's plane (x to the right, y up), in units. It never offers more than `most` but to get the car back on.
## `free` is a share of the screen that every edge keeps at least.
static func room(eye: Transform3D, size: Vector2, points: PackedVector3Array, most: float, free := 0.0) -> Rect2:
	var edges := _edges(size, free)
	var top := edges.x
	var bottom := edges.y
	var side := edges.z
	var cot := edges.w
	# One pass over the points: the sides' room depends on how near the picture may come, which only shifts both sides.
	# Every bound is kept as a lowest value, so that two vectors hold all five: the upper ones with their sign turned.
	var one := Vector3(INF, INF, INF)
	var other := Vector2(INF, INF)
	for q in eye.affine_inverse() * points:
		var deep := -q.z
		one = one.min(Vector3(top * deep - q.y, q.y - bottom * deep, side * deep - q.x))
		other = other.min(Vector2(side * deep + q.x, deep - absf(q.x) / side))
	var up := one.x / (1.0 - top * cot)
	var down := -one.y / (1.0 - bottom * cot)
	var right := one.z
	var left := -other.x
	# The lowest place from which no side would push the picture inward.
	var unpushed := -other.y / cot
	# Lower is nearer the camera, where the screen is narrower. Room to move down is given up, as far as the picture's
	# own place, before the picture is pushed inward for it.
	var nearest := maxf(maxf(down, -most), minf(unpushed, minf(maxf(down, 0.0), up)))
	right += side * nearest * cot
	left -= side * nearest * cot
	var x := _within(left, right, most)
	var y := _within(nearest, up, most)
	return Rect2(x.x, y.x, x.y - x.x, y.y - y.x)


# The part of from..to that lies within `most` of zero; its nearest end when none does.
static func _within(from: float, to: float, most: float) -> Vector2:
	var low := minf(maxf(from, -most), to)
	return Vector2(low, maxf(minf(to, most), low))
