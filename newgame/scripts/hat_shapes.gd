## The soft shapes of the cap, the bow and the tuft, on a driver's head (speed_cars.gd puts them there). Rounded all
## over, so that the ink line round them is even. Sizes are in units of a head of radius 1.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Loft := preload("res://scripts/loft.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## The cap's dome: a half egg this far over the head's middle, and its button on top.
const DOME_AT := Vector3(0, 0.45, 0)
const DOME := Vector3(1.03, 0.64, 0.98)
const BUTTON := Vector3(0.2, 0.09, 0.2)
## The peak: how far it turns from the front toward the side when worn so, where it leaves the dome, its length, half
## width and half thickness, how far its end hangs, and how much darker than the dome it is.
const PEAK_ASIDE_DEG := 46.0
const PEAK_FROM := 0.72
const PEAK_HIGH := 0.55
const PEAK_LONG := 1.04
const PEAK_HALF := 0.7
const PEAK_THICK := 0.1
const PEAK_HANG := 0.22
const PEAK_DEEPER := 0.22
## The rings along the peak, as parts of its length, and the corners of each.
const PEAK_RINGS: Array[float] = [0.0, 0.5, 0.8, 0.95, 1.0]
const PEAK_SIDES := 8
## The corners of the dome and of the button: few, as the town draws many hats.
const DOME_DETAIL := Vector2i(12, 3)
const BUTTON_DETAIL := Vector2i(6, 3)
const LOOP_SIDES := 14
const KNOT_DETAIL := Vector2i(6, 4)
## The bow's loops: their middles from the knot, their size, how far they lift outward, and the knot.
const LOOP_OUT := 0.33
const LOOP := Vector3(0.31, 0.24, 0.13)
const LOOP_LIFT_DEG := 12.0
const KNOT := Vector3(0.15, 0.18, 0.17)
## The tuft's locks, each from the top of the head: the bend and the tip of its middle line. A tall one that curls
## over, one to each side and one to the back, so that it is a tuft from any side.
const BENDS: Array[Vector3] = [Vector3(-0.2, 0.7, 0.0), Vector3(-0.16, 0.62, 0.0), Vector3(0.24, 0.52, 0.0),
	Vector3(0.0, 0.58, -0.26)]
const TIPS: Array[Vector3] = [Vector3(0.34, 0.7, -0.2), Vector3(-0.66, 0.44, 0.0), Vector3(0.68, 0.3, 0.0),
	Vector3(0.0, 0.34, -0.68)]
## Each lock's rings: how far along it, and its radius there.
const LOCK_RINGS: Array[Vector2] = [Vector2(0, 0.2), Vector2(0.42, 0.15), Vector2(0.77, 0.08),
	Vector2(1.0, 0.0)]
const LOCK_SIDES := 6


## A cap with its button and its rounded peak, the peak to the front or `aside`. `head` is the head's middle.
static func cap(m: Models.Mesher, head: Vector3, deep: Color, aside: bool) -> void:
	m.ball(head + DOME_AT, DOME, deep, DOME_DETAIL, PI / 2.0)
	m.ball(head + DOME_AT + Vector3(0, DOME.y - 0.02, 0), BUTTON, Kit.WHITE, BUTTON_DETAIL)
	var turn := Basis(Vector3.UP, deg_to_rad(PEAK_ASIDE_DEG if aside else 0.0))
	var rings: Array[PackedVector3Array] = []
	for along in PEAK_RINGS:
		var wide := PEAK_HALF * sqrt(1.0 - along * along)
		var thick := PEAK_THICK * sqrt(1.0 - pow(along, 6.0))
		var at := head + turn * Vector3(0, PEAK_HIGH - PEAK_HANG * along * along, PEAK_FROM + PEAK_LONG * along)
		rings.append(Loft.oval(at, turn.x * wide, Vector3.UP * thick, Vector3.DOWN * thick, PEAK_SIDES))
	Loft.skin(m, rings, deep.darkened(PEAK_DEEPER))


## Two round white loops and the knot between them, at `at`, leaning by `lean`.
static func bow(m: Models.Mesher, at: Vector3, deep: Color, lean: Basis, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		var rings: Array[PackedVector3Array] = []
		var turn := lean * Basis(Vector3.BACK, side * deg_to_rad(LOOP_LIFT_DEG))
		var middle := at + lean * Vector3(side * LOOP_OUT, 0.02, 0) * size
		for i in 4:
			var down := PI * i / 3.0
			var out := sin(down) * size
			rings.append(Loft.oval(middle + turn.z * cos(down) * LOOP.z * size, turn.x * LOOP.x * out,
				turn.y * LOOP.y * out, -turn.y * LOOP.y * out, LOOP_SIDES))
		Loft.skin(m, rings, Kit.WHITE)
	m.ball(at + lean.z * 0.05 * size, KNOT * size, deep, KNOT_DETAIL)


## Soft brown locks from the top of the head, `top`.
static func tuft(m: Models.Mesher, top: Vector3) -> void:
	for i in BENDS.size():
		var rings: Array[PackedVector3Array] = []
		for ring in LOCK_RINGS:
			var t := ring.x
			var at := BENDS[i] * (2.0 * t * (1.0 - t)) + TIPS[i] * (t * t)
			var way := (BENDS[i] * (2.0 - 4.0 * t) + TIPS[i] * (2.0 * t)).normalized()
			var across := way.cross(Vector3.BACK).normalized()
			var deep := across.cross(way) * ring.y
			rings.append(Loft.oval(top + at, across * ring.y, deep, -deep, LOCK_SIDES))
		Loft.skin(m, rings, Kit.WOOD)
