## Small carved pieces for the one-color animals: stones, horns, thick leaves with a cut edge, a collar, claws and
## flat marks. Each is placed by the mesher's place, part and marks, and has fewer sides or edges when Mesher.small.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")

## A claw's sides; in the light size one fewer than the fewest a lathe would keep on its own.
const CLAW_SIDES := 5
const LIGHT_CLAW_SIDES := 4
## How far the outer two of the three claws turn from the middle one.
const CLAW_SPREAD_RAD := 0.55


## A stone with flat sides, stretched to its radii.
static func stone(m: Mesher, at: Transform3D, radii: Vector3, color: Color, sides := 7) -> void:
	var before := m.place
	m.place = before * at * Transform3D(Basis.from_scale(radii), Vector3.ZERO)
	m.lathe([Vector2(0.0, -1.0), Vector2(0.72, -0.72), Vector2(1.0, 0.0), Vector2(0.72, 0.72), Vector2(0.0, 1.0)],
		[color, color, color.lightened(0.05), color.lightened(0.12)], sides, true)
	m.place = before


## A straight horn with flat sides and a cut tip, from its foot along "way".
static func horn(m: Mesher, foot: Vector3, way: Vector3, radius: float, color: Color) -> void:
	var before := m.place
	m.place = before * Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), foot)
	var high := way.length()
	m.lathe([Vector2(radius, -0.8), Vector2(radius * 0.84, high * 0.45), Vector2(radius * 0.34, high * 0.94),
		Vector2(0.0, high)], [color, color.lightened(0.08), color.lightened(0.24)], 6, true)
	m.place = before


## A thick leaf with a light cut edge. It stands in the plane of "at" (x along it, y up); size is half its length, half
## its height and half its thickness. Each corner is a share of that size.
static func leaf(m: Mesher, at: Transform3D, size: Vector3, corners: Array[Vector2], color: Color) -> void:
	var before := m.place
	m.place = before * at
	var line := PackedVector2Array()
	for c in corners:
		line.append(Vector2(c.x * size.x, c.y * size.y))
	m.prism(line, Vector3(-size.z, size.z, minf(size.z * 0.8, 0.8)), color, true)
	m.place = before


## A chunky cloth ring with ten flat sides, for a scarf.
static func collar(m: Mesher, at: Transform3D, radius: float, thick: float, color: Color) -> void:
	var before := m.place
	m.place = before * at
	m.lathe([Vector2(radius - thick, -thick), Vector2(radius, -thick * 0.7), Vector2(radius + thick * 0.4, 0.0),
		Vector2(radius, thick * 0.8), Vector2(radius - thick, thick)], [color, color, color.lightened(0.08),
		color.lightened(0.16)], 10, true)
	m.place = before


## Three claws at the front of a foot; way is where the toes point.
static func claws(m: Mesher, foot: Vector3, way: Vector2, size: float, color: Color) -> void:
	var sides := LIGHT_CLAW_SIDES if Mesher.small else CLAW_SIDES
	for i in 3:
		var turn := way.rotated((i - 1) * CLAW_SPREAD_RAD)
		var at := foot + Vector3(turn.x, 0, turn.y) * size * 2.8
		stone(m, Transform3D(Basis(Vector3.UP, atan2(turn.x, turn.y)), at), Vector3(0.95, 1.05, 1.4) * size, color, sides)


## A flat round mark with straight sides on a skin; at is the place there, its z pointing out.
static func mark(m: Mesher, at: Transform3D, radius: float, color: Color, sides := 7) -> void:
	if Mesher.small:
		sides = maxi(roundi(sides * Mesher.LIGHT_SIDES), mini(sides, Mesher.FEWEST_SIDES))
	var before := m.place
	m.place = before * at
	m.prism(Mesher.ring_points(Vector2.ZERO, radius, sides, 0.3), Vector3(-0.5, 0.45, 0.25), color)
	m.place = before
