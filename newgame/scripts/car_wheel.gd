## The wheel of every toy car, in a file of its own so that the title can have it without the speed test's cars.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

## The wheel: the tire's corners and half width, the cream hub and how far from the middle it lies, and the bar's
## half height and half length and how far its ends are.
const TIRE_SIDES := 12
const TIRE_HALF_WIDTH := 0.225
const HUB_SIDES := 6
const HUB_RADIUS := 0.25
const HUB_OUT := 0.25
const BAR := Vector2(0.045, 0.4)
const BAR_OUT := 0.27
const BAR_COLOR := Color("#8a8a86")


## Few triangles, as a race holds up to 18 wheels: a round tire, and on each face a cream hub and a bar that shows it
## turn. The hub has no side of its own, and the bar only the two ends that stand out of the tire.
static func mesh(material: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	var tire := _ring(CarParts.WHEEL_RADIUS, TIRE_SIDES)
	var hub := _ring(HUB_RADIUS, HUB_SIDES)
	var wide := Vector3(TIRE_HALF_WIDTH, 0, 0)
	# The tread is shaded round.
	for i in TIRE_SIDES:
		var a := tire[i]
		var b := tire[(i + 1) % TIRE_SIDES]
		m.tri([a - wide, b - wide, b + wide], Kit.INK, [a.normalized(), b.normalized(), b.normalized()])
		m.tri([a - wide, b + wide, a + wide], Kit.INK, [a.normalized(), b.normalized(), a.normalized()])
	for face: float in [-1.0, 1.0]:
		var out := Vector3(face, 0, 0)
		_disc(m, tire, out * TIRE_HALF_WIDTH, Kit.INK, out)
		_disc(m, hub, out * HUB_OUT, Kit.CREAM, out)
		var end := out * BAR_OUT
		var high := Vector3(0, BAR.x, 0)
		var long := Vector3(0, 0, BAR.y)
		m.quad([end - high - long, end + high - long, end + high + long, end - high + long], BAR_COLOR, out)
	return m.mesh(material)


# The corners of a round face across the axle (X), one of them straight down.
static func _ring(radius: float, sides: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sides:
		out.append(Vector3(0, cos(TAU * i / sides), sin(TAU * i / sides)) * radius)
	return out


# A flat round face, cut into a fan from its first corner.
static func _disc(m: Models.Mesher, ring: PackedVector3Array, at: Vector3, color: Color, out: Vector3) -> void:
	for i in range(1, ring.size() - 1):
		m.flat(at + ring[0], at + ring[i], at + ring[i + 1], color, out)
