## Where the trophy houses stand and where the camera looks: numbers only. A foot is the middle of a foundation's
## foot (house_sizes.gd). The camera never turns: it looks a little down, glides and comes closer. Every camera here
## has the upright angle FOV_DEG and is a pure answer, so whoever keeps the heights the same keeps the picture still.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseSizes := preload("res://scripts/house/house_sizes.gd")

const FOV_DEG := 26.0
## Flat enough to look into the floors.
const PITCH_DEG := 6.0
const HOUSES_MOST := 8
## From one house's middle to the next, up to HouseSizes.WIDE_MOST houses and above it.
const APART_WIDE := 6.5
const APART_NARROW := 4.75
## Over the roof: a toy with raised arms and the winner's crown, 4.14 high (measured, town_toy.gd); the winner's flag
## stays under it. An arm halfway up, as the toy cheers, reaches 2.79 to each side.
const TOY_HIGH := 4.2
const TOY_HALF := 2.8
## The winner's flag: its pole at this share of the house's width from the middle, its cloth this far outwards.
const POLE_SHARE := 0.38
const FLAG_OUT := 1.4
const TOY_DEEP_HALF := 1.0

## The big screen's taken places, in px at SCREEN_HIGH_PX lines; they grow with the screen's height.
const SCREEN_HIGH_PX := 1080.0
## The title plate, centered at the top; wide enough for the longest title.
const PLATE_PX := Vector2(900, 96)
## The one flat button in the bottom right corner, and "New party" of the same size to its left at the end.
const BUTTON_PX := Vector2(380, 90)
## The button's distance to the right and bottom edges, and between the two buttons.
const BUTTON_EDGE_PX := Vector2(12, 10)
const BUTTON_GAP_PX := 16.0
## The share of the width left free at each side.
const SIDE_SHARE := 0.015
## Under houses that stand beside the buttons: the least that keeps a 1-star opening 46 px after 7 games.
const LOW_EDGE_PX := 4.0

## The big screens the party is played on: the TV's and two tablets' shapes. A camera's distance goes by the shape,
## so whoever asks for the nearest and farthest cameras (house_sight.gd) asks on these.
const SCREENS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 800), Vector2(1024, 768)]

const PHONES: Array[Vector2] = [Vector2(956, 440), Vector2(844, 390)]

## A phone's left share, kept for the card with the name and the stars.
const CARD_SHARE := 0.36
const PHONE_EDGE_PX := 8.0
const PHONE_FLOORS := 3

## Where a fit puts the spare room: ANCHOR_FOOT stands the points on the frame's lower edge.
const ANCHOR_FOOT := 0.0
const ANCHOR_MIDDLE := 0.5


static func places(houses: int) -> Array[Vector3]:
	var count := clampi(houses, 1, HOUSES_MOST)
	var apart := APART_WIDE if count <= HouseSizes.WIDE_MOST else APART_NARROW
	var out: Array[Vector3] = []
	for i in count:
		out.append(Vector3((i - (count - 1) * 0.5) * apart, 0, 0))
	return out


## The title plate and the button, and at the end of the party "New party" as a third.
static func reserved(view: Vector2, safe: Rect2, ended: bool) -> Array[Rect2]:
	var s := view.y / SCREEN_HIGH_PX
	var plate := PLATE_PX * s
	var button := BUTTON_PX * s
	var corner := safe.end - button - BUTTON_EDGE_PX * s
	var out: Array[Rect2] = [Rect2(Vector2(safe.get_center().x - plate.x * 0.5, safe.position.y), plate),
		Rect2(corner, button)]
	if ended:
		out.append(Rect2(corner - Vector2(button.x + BUTTON_GAP_PX * s, 0), button))
	return out


## The camera for the whole row. `tallest` is HouseSizes.height of the tallest house as it will be after the coming
## floor; `ended` when "New party" is shown too. The houses stand on the line over the buttons, as large as the width
## and the height allow. Where they are larger left of the buttons and down at the lower edge (few houses with high
## towers), they stand there.
static func row(houses: int, tallest: float, view: Vector2, safe: Rect2, ended := false) -> Transform3D:
	var high := over(houses, tallest, view, safe)
	var frame := _beside(view, safe, ended)
	if frame.size.x <= 0.0:
		return high
	var beside := _fit(_row_corners(houses, tallest), frame, view, ANCHOR_FOOT)
	return beside if _away(beside) < _away(high) else high


## row() for a page whose own button is wider or taller than the layout's: the houses stand on the line over it.
static func over(houses: int, tallest: float, view: Vector2, safe: Rect2) -> Transform3D:
	return _fit(_row_corners(houses, tallest), _between(view, safe), view, ANCHOR_FOOT)


static func _row_corners(houses: int, tallest: float) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for foot in places(houses):
		points.append_array(_house_corners(foot, clampi(houses, 1, HOUSES_MOST), 0.0, tallest))
	return points


## Where row() stands on every screen, with and without "New party", for a tallest house of each of these heights.
static func row_eyes(houses: int, heights: Array[float]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for view in SCREENS:
		for tallest in heights:
			for ended: bool in [false, true]:
				out.append(row(houses, tallest, view, Rect2(Vector2.ZERO, view), ended).origin)
	return out


## Where close() stands on every screen over one house, at the origin, from height `low` to its toy.
static func close_eyes(low: float, high: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for view in SCREENS:
		out.append(close([Vector3.ZERO] as Array[Vector3], low, high, view, Rect2(Vector2.ZERO, view)).origin)
	return out


## Where a phone's camera stands, on the phones' two shapes, over a house shown from height `low` to its roof at
## `high`.
static func phone_eyes(low: float, high: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for view in PHONES:
		out.append(_phone_eye(low, high, view, Rect2(Vector2.ZERO, view)).origin)
	return out


## The height at which the newest `newest` floors start: 0, the ground, when there are no older ones.
static func shown_from(floors: Array[HouseFloor], newest: int) -> float:
	if floors.size() <= newest:
		return 0.0
	return HouseSizes.BASE_HIGH + HouseSizes.PART * HouseFloor.parts_of(floors.slice(0, floors.size() - newest))


## Closer, for the moment after a game: the houses at `feet` (one or two of places()) from height `low` to their
## toys, `high` being the taller one's HouseSizes.height.
static func close(feet: Array[Vector3], low: float, high: float, view: Vector2, safe: Rect2) -> Transform3D:
	var points: Array[Vector3] = []
	for foot in feet:
		# The wide size holds a narrow house too, so the row's size need not be asked for.
		points.append_array(_house_corners(foot, 1, low, high))
	return _fit(points, _between(view, safe), view, ANCHOR_MIDDLE)


## A phone's one house, at the origin: the newest three floors and the toy at progress 1; progress 0 is the foot of
## the house at the same distance, so going from 0 to 1 glides up it.
static func phone(floors: Array[HouseFloor], view: Vector2, safe: Rect2, progress: float) -> Transform3D:
	var low := shown_from(floors, PHONE_FLOORS)
	var eye := _phone_eye(low, HouseSizes.height(floors), view, safe)
	eye.origin.y -= (1.0 - clampf(progress, 0.0, 1.0)) * low
	return eye


# The camera beside a phone's card that holds the house from height `low` to its toy.
static func _phone_eye(low: float, high: float, view: Vector2, safe: Rect2) -> Transform3D:
	var frame := safe.grow(-PHONE_EDGE_PX)
	frame.position.x = safe.position.x + safe.size.x * CARD_SHARE
	frame.size.x = safe.end.x - frame.position.x
	return _fit(_house_corners(Vector3.ZERO, 1, low, high), frame, view, ANCHOR_FOOT)


# The part of the big screen under the title plate and over the buttons.
static func _between(view: Vector2, safe: Rect2) -> Rect2:
	var s := view.y / SCREEN_HIGH_PX
	var side := safe.size.x * SIDE_SHARE
	var top := safe.position.y + PLATE_PX.y * s
	var bottom := safe.end.y - (BUTTON_PX.y + BUTTON_EDGE_PX.y) * s
	return Rect2(safe.position.x + side, top, safe.size.x - 2.0 * side, bottom - top)


# The part under the title plate and between the buttons: from the middle as far to each side as the nearest button
# is, and down to the buttons' distance from the lower edge. No width when a button reaches past the middle.
static func _beside(view: Vector2, safe: Rect2, ended: bool) -> Rect2:
	var frame := _between(view, safe)
	var middle := safe.get_center().x
	var half := frame.size.x * 0.5
	for button: Rect2 in reserved(view, safe, ended).slice(1):
		half = minf(half, button.position.x - middle)
	var bottom := safe.end.y - LOW_EDGE_PX * view.y / SCREEN_HIGH_PX
	return Rect2(middle - half, frame.position.y, 2.0 * half, bottom - frame.position.y)


# How far back a camera stands along its own view: the less, the larger the houses.
static func _away(eye: Transform3D) -> float:
	return (eye.basis.inverse() * eye.origin).z


# The corners of one house between the heights `low` and `high` (its roof's top), with what stands on the roof.
static func _house_corners(foot: Vector3, houses: int, low: float, high: float) -> Array[Vector3]:
	var width := HouseSizes.width(houses)
	var body := Vector2((width + HouseSizes.ROOF_MORE) * 0.5, (HouseSizes.DEEP + HouseSizes.ROOF_MORE) * 0.5)
	var top := Vector2(maxf(TOY_HALF, width * POLE_SHARE + FLAG_OUT), TOY_DEEP_HALF)
	var out: Array[Vector3] = []
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for y: float in [low, high]:
				out.append(foot + Vector3(x * body.x, y, z * body.y))
			for y: float in [high, high + TOY_HIGH]:
				out.append(foot + Vector3(x * top.x, y, z * top.y))
	return out


# The nearest camera that holds the points inside `frame` (px of `view`). Spare room sideways is shared; spare room
# in the height goes by `anchor`.
static func _fit(points: Array[Vector3], frame: Rect2, view: Vector2, anchor: float) -> Transform3D:
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-PITCH_DEG))
	var tan_v := tan(deg_to_rad(FOV_DEG) * 0.5)
	# The slopes of the frame's edges as seen from the camera.
	var tan_view := Vector2(tan_v * view.x / view.y, tan_v)
	var left := (frame.position.x / view.x * 2.0 - 1.0) * tan_view.x
	var right := (frame.end.x / view.x * 2.0 - 1.0) * tan_view.x
	var low := (1.0 - frame.end.y / view.y * 2.0) * tan_view.y
	var high := (1.0 - frame.position.y / view.y * 2.0) * tan_view.y
	var above := -INF
	var below := INF
	var east := -INF
	var west := INF
	for p in points:
		var q := basis.inverse() * p
		above = maxf(above, q.y + high * q.z)
		below = minf(below, q.y + low * q.z)
		east = maxf(east, q.x + right * q.z)
		west = minf(west, q.x + left * q.z)
	var far := maxf((above - below) / (high - low), (east - west) / (right - left))
	return Transform3D(basis, basis * Vector3((east - right * far + west - left * far) * 0.5,
		lerpf(below - low * far, above - high * far, anchor), far))
