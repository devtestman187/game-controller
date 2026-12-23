## The windmill's measures, colors and parts, and the walls its builders share. One unit is one unit of the puzzle: the
## tower stands at x = 0 where the picture has it at 38, and the picture's lower edge (y = 64) is the top of the round
## base. Nothing here changes, so a worker thread may read it.
extends RefCounted

const Mesher := preload("res://scripts/shape/models/block_mesher.gd")

const SAND := Color("#B3A285")
const RED := Color("#C0392B")
const YELLOW := Color("#F2C200")
const PINK := Color("#E91E63")
const TEAL := Color("#00897B")
const SLATE := Color("#546E7A")
const BROWN := Color("#8E5B3A")
const BLUE := Color("#2E86C1")
const ORANGE := Color("#E9762B")
const GREEN := Color("#27AE60")
const PURPLE := Color("#A66CFF")
const IRON := Color("#3F4A54")
const TIMBER := Color("#9A6438")
const HONEY := Color("#D9A766")
const WARM := Color("#FFD36B")
const CREAM := Color("#FFF1D6")

## The parts in the shader's order; the sails and the hub (2 to 6) turn.
enum {TOWER, CAP, SAIL_UP, SAIL_DOWN, SAIL_RIGHT, SAIL_LEFT, HUB_PART, DOOR, SUN, MEADOW_LEFT, MEADOW_RIGHT, EXTRA}

const BASE_HEIGHT := 4.6
const HUB := Vector3(0, 43, 10.5)
## The sails lean back a little, as on a real windmill, so that they pass clear of the roof.
const LEAN_DEG := 10.0
const SAIL_FROM := 5.6
const SAIL_REACH := 19.4
const STONE_TOP := 15.4
const WALL_TOP := 28.0
const EAVES := 27.2
const ROOF_TOP := 44.6
const SIDES := 8

## The stone part's half width at each height: it widens to the ground.
const STONE_WIDTH: Array[Vector2] = [Vector2(0.4, 11.9), Vector2(4.4, 10.9), Vector2(8.4, 10.1), Vector2(15.4, 9.4)]

## The parts' ids, in the order of the numbers above, and their middles. All but "extra" are pieces of the puzzle.
const PARTS: Dictionary[String, Vector3] = {
	"tower": Vector3(0, 14, 0), "cap": Vector3(0, 36, 0), "sail up": Vector3(0, 55.3, 8.3),
	"sail down": Vector3(0, 30.7, 12.7), "sail right": Vector3(12.5, 43, 10.5), "sail left": Vector3(-12.5, 43, 10.5),
	"hub": HUB, "door": Vector3(0, 8, 11), "sun": Vector3(28, 52, 0), "meadow left": Vector3(-13.6, 3, 5),
	"meadow right": Vector3(13.6, 3, 5), "extra": Vector3(0, -1.5, 0)}


## A point of an eight-sided wall: u runs around it, 0 to 1 is the front side from left to right.
static func on_sides(u: float, y: float, half_width: float) -> Vector3:
	var a := (floorf(u) - 0.5) * TAU / SIDES
	var b := a + TAU / SIDES
	var far := half_width / cos(PI / SIDES)
	return (Vector3(sin(a), 0, cos(a)) * far).lerp(Vector3(sin(b), 0, cos(b)) * far, u - floorf(u)) + Vector3(0, y, 0)


## A plain band around all sides between the heights y.x and y.y of a skin(u, y, lift).
static func band(m: Mesher, skin: Callable, y: Vector2, color: Color) -> void:
	for s in SIDES:
		m.quad([skin.call(s, y.x, 0.0), skin.call(s + 0.9999, y.x, 0.0), skin.call(s + 0.9999, y.y, 0.0),
			skin.call(s, y.y, 0.0)], Vector3(0, y.x, 0), color)


## The frame of the axle: at the hub, leaning back.
static func axle_place() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-LEAN_DEG)), HUB)
