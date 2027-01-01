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
## Over the roof: a toy with raised arms and the winner's crown; the highest is an angel's halo, 4.19 (measured,
## town_toy.gd); the winner's flag stays under it. An arm halfway up, as the toy cheers, reaches 2.41 to each side:
## TOY_HALF leaves it room to spare.
const TOY_HIGH := 4.2
const TOY_HALF := 2.8
## A toy that only stands, arms down: as wide as an elephant's ears, as high as that halo (measured, town_toy.gd).
const TOY_STANDING_HALF := 1.46
const TOY_STANDING_HIGH := 4.19
## The winner's flag: its pole at this share of the house's width from the middle, its cloth this far outwards.
const POLE_SHARE := 0.38
const FLAG_OUT := 1.4
const TOY_DEEP_HALF := 1.0

## The big screen's taken places, in px at SCREEN_HIGH_PX lines; they grow with the screen's height.
const SCREEN_HIGH_PX := 1080.0
## The title plate, centered at the top; wide enough for the longest title.
const PLATE_PX := Vector2(900, 96)
## The one flat button in the bottom right corner: 12 % of the screen's height, and wide enough for "Play again" in
## words 8 % of it.
const BUTTON_PX := Vector2(440, 129.6)
## The button's distance to the right and bottom edges.
const BUTTON_EDGE_PX := Vector2(12, 10)
## The share of the width left free at each side.
const SIDE_SHARE := 0.015
## Under the feet of houses beside the button, for two rows of names: more would leave a 1-star opening under 46 px
## after 7 games.
const FEET_UNDER_PX := 100.0
## The least of it, in px of the picture: a phone's two rows of 17 px names under a count that hangs over its
## foundation. The towers give up height, not the names.
const FEET_UNDER_LEAST_PX := 56.0
## The least gap between the houses and the button, as a share of the screen's width.
const BESIDE_GAP_SHARE := 0.02
## The row stays in the middle while a 1-star prize is at least this high, px at SCREEN_HIGH_PX lines: easy to see.
const PRIZE_LARGE_PX := 60.0
## The share of the width a moved row leaves free at the left. The boxes kept for a toy are deeper than its arms, so
## the toy itself gets 0.65 % (4:3) to 0.95 % (TV) more than this: 1.5 % at least. A full street whose prizes would be
## under PRIZE_LEAST_PX goes down to SIDE_LEAST_SHARE, which still leaves its toys 1 %.
const BESIDE_SIDE_SHARE := 0.0085
const SIDE_LEAST_SHARE := 0.0038
const PRIZE_LEAST_PX := 46.0
## A 1-star floor's opening: its 3 parts less the front edge.
const PRIZE_OPENING := HouseSizes.PART * 3.0 - HouseSizes.LEDGE
## Where a fit puts the spare room at a side: the points on the frame's right edge.
const SIDE_RIGHT := 1.0
## Two camera distances this near are the same size of house: the fits round differently.
const SAME_AWAY := 0.001

## The big screens the party is played on: the TV's and two tablets' shapes. A camera's distance goes by the shape,
## so whoever asks for the nearest and farthest cameras (house_sight.gd) asks on these.
const SCREENS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 800), Vector2(1024, 768)]

const PHONES: Array[Vector2] = [Vector2(956, 440), Vector2(844, 390)]

## A phone's left share, kept for the card with the name and the stars.
const CARD_SHARE := 0.36
## Thin: the toy of a bear with no hat, the lowest there is, still stands 0.28 of the screen high.
const PHONE_EDGE_PX := 4.0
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


## The title plate and the button.
static func reserved(view: Vector2, safe: Rect2) -> Array[Rect2]:
	var s := view.y / SCREEN_HIGH_PX
	var plate := PLATE_PX * s
	var button := BUTTON_PX * s
	return [Rect2(Vector2(safe.get_center().x - plate.x * 0.5, safe.position.y), plate),
		Rect2(safe.end - button - BUTTON_EDGE_PX * s, button)]


## The camera for the whole row. `tallest` is HouseSizes.height of the tallest house as it will be after the coming
## floor. The houses stand beside the button, their feet where the writing under them still fits, as large as the
## height and the room left of the button allow. They stand in the middle of the screen as long as that shows them as
## large as the whole room would, or their prizes are still large; else they move left until the row ends on the
## button's line, and get smaller only when it is too wide for that too.
static func row(houses: int, tallest: float, view: Vector2, safe: Rect2) -> Transform3D:
	var points := _row_corners(houses, tallest)
	var room := _beside(view, safe, BESIDE_SIDE_SHARE)
	var half := room.end.x - safe.get_center().x
	var middle := Rect2(safe.get_center().x - half, room.position.y, 2.0 * half, room.size.y)
	var centered := _fit(points, middle, view, ANCHOR_FOOT)
	var pushed := _fit(points, room, view, ANCHOR_FOOT, SIDE_RIGHT)
	if houses >= HOUSES_MOST and _prize_px(pushed, tallest, view) < PRIZE_LEAST_PX:
		pushed = _fit(points, _beside(view, safe, SIDE_LEAST_SHARE), view, ANCHOR_FOOT, SIDE_RIGHT)
	var as_large := _away(centered) < _away(pushed) + SAME_AWAY
	return centered if as_large or _prize_px(centered, tallest, view) >= PRIZE_LARGE_PX else pushed


## How many px something as large as it is far away takes on this screen.
static func focal_px(view: Vector2) -> float:
	return view.y * 0.5 / tan(deg_to_rad(FOV_DEG) * 0.5)


# The smallest opening of a 1-star floor, the lowest or the highest of the house, in px at SCREEN_HIGH_PX lines.
static func _prize_px(eye: Transform3D, tallest: float, view: Vector2) -> float:
	var focal := focal_px(view)
	var least := INF
	for low: float in [HouseSizes.BASE_HIGH, tallest - HouseSizes.ROOF_HIGH - PRIZE_OPENING]:
		var foot := eye.affine_inverse() * Vector3(0, low, 0)
		var head := eye.affine_inverse() * Vector3(0, low + PRIZE_OPENING, 0)
		least = minf(least, (head.y / -head.z - foot.y / -foot.z) * focal)
	return least * SCREEN_HIGH_PX / view.y


## row() for a picture with the crown over it, which makes it high: a row that row() would move left stands in the
## middle over the button's line instead, if its prizes are still large there. Nothing can touch the button then.
static func crowned(houses: int, tallest: float, view: Vector2, safe: Rect2) -> Transform3D:
	var out := row(houses, tallest, view, safe)
	var middle := out.affine_inverse() * Vector3.ZERO
	var focal := focal_px(view)
	# Within a px of the middle: it did not move.
	if absf(view.x * 0.5 + middle.x / -middle.z * focal - safe.get_center().x) < 1.0:
		return out
	var raised := over(houses, tallest, view, safe)
	return raised if _prize_px(raised, tallest, view) >= PRIZE_LARGE_PX else out


## row() for a page whose own button is wider or taller than the layout's: the houses stand on the line over it.
static func over(houses: int, tallest: float, view: Vector2, safe: Rect2) -> Transform3D:
	return _fit(_row_corners(houses, tallest), _between(view, safe), view, ANCHOR_FOOT)


static func _row_corners(houses: int, tallest: float) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for foot in places(houses):
		points.append_array(_house_corners(foot, clampi(houses, 1, HOUSES_MOST), 0.0, tallest))
	return points


## Where row() stands on every screen, for a tallest house of each of these heights.
static func row_eyes(houses: int, heights: Array[float]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for view in SCREENS:
		for tallest in heights:
			out.append(row(houses, tallest, view, Rect2(Vector2.ZERO, view)).origin)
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


## The height at which the newest `newest` floors start, the golden one counting as two: 0, the ground, when there are
## no older ones.
static func shown_from(floors: Array[HouseFloor], newest: int) -> float:
	var older := floors.size()
	var counted := 0
	while older > 0 and counted < newest:
		older -= 1
		counted += floors[older].counts()
	if older == 0:
		return 0.0
	return HouseSizes.BASE_HIGH + HouseSizes.PART * HouseFloor.parts_of(floors.slice(0, older))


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


# The part under the title plate and left of the button, down to the line the feet stand on, with `side` of the width
# free at the left.
static func _beside(view: Vector2, safe: Rect2, side: float) -> Rect2:
	var frame := _between(view, safe)
	frame.position.x = safe.position.x + safe.size.x * side
	frame.end.x = reserved(view, safe)[1].position.x - BESIDE_GAP_SHARE * view.x
	frame.end.y = safe.end.y - maxf(FEET_UNDER_PX * view.y / SCREEN_HIGH_PX, FEET_UNDER_LEAST_PX)
	return frame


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


# The nearest camera that holds the points inside `frame` (px of `view`). Spare room sideways goes by `side`
# (ANCHOR_MIDDLE shares it, SIDE_RIGHT puts the points on the right edge), spare room in the height by `anchor`.
static func _fit(points: Array[Vector3], frame: Rect2, view: Vector2, anchor: float,
		side := ANCHOR_MIDDLE) -> Transform3D:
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
	return Transform3D(basis, basis * Vector3(lerpf(west - left * far, east - right * far, side),
		lerpf(below - low * far, above - high * far, anchor), far))
