## Carved wheels, mudguards and lamps for models that drive. Each is placed by the mesher's place, part and marks. A
## wheel's or lamp's face looks away from the middle of the vehicle: toward +z where at.z >= 0, else toward -z.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")

const SPOKES := 6
## The tyre's and the cap's sides.
const ROUND_SIDES := 14
const CAP_SIDES := 8


## A wheel around "at" with radius r: a thick tyre, a sunk disc in "color", honey spokes and a cream cap.
static func wheel(m: Mesher, at: Vector3, r: float, width: float, color: Color) -> void:
	var was := m.place
	m.place = was * _outward(at)
	var half := width * 0.5
	var tyre := color.darkened(0.45)
	m.lathe([Vector2(0, -half), Vector2(r * 0.84, -half), Vector2(r, -half * 0.45), Vector2(r, half * 0.45),
		Vector2(r * 0.84, half), Vector2(r * 0.68, half), Vector2(r * 0.62, half - 0.9), Vector2(0, half - 0.9)],
		[tyre, tyre, tyre.lightened(0.08), tyre, tyre.lightened(0.12), color, color], ROUND_SIDES, true)
	var hub := half - 0.9
	for i in SPOKES:
		var way := Vector3(sin(TAU * i / SPOKES), 0, cos(TAU * i / SPOKES))
		m.rod([way * r * 0.18 + Vector3(0, hub + 0.2, 0), way * r * 0.64 + Vector3(0, hub + 0.2, 0)], r * 0.085,
			Palette.HONEY, 4)
	m.lathe([Vector2(r * 0.3, hub), Vector2(r * 0.24, half + 0.5), Vector2(0, half + 0.9)],
		[Palette.HONEY, Palette.CREAM], CAP_SIDES, true)
	m.place = was


## A mudguard arched over a wheel around "at": a band from radius inner to outer, from back to front z = deep.
static func mudguard(m: Mesher, at: Vector2, radii: Vector2, deep: Vector2, color: Color) -> void:
	var line := PackedVector2Array()
	for i in 7:
		line.append(at + Vector2.from_angle(lerpf(0.12, PI - 0.12, i / 6.0)) * radii.y)
	for i in 7:
		line.append(at + Vector2.from_angle(lerpf(PI - 0.12, 0.12, i / 6.0)) * radii.x)
	m.prism(line, Vector3(deep.x, deep.y, 0.6), color, true)


## A round lamp around "at" with a rim in "color" and a lens that shines.
static func lamp(m: Mesher, at: Vector3, r: float, color: Color) -> void:
	var was := m.place
	m.place = was * _outward(at)
	m.lathe([Vector2(r * 0.6, -2.4), Vector2(r, -0.6), Vector2(r, 0.8), Vector2(r * 0.82, 1.6),
		Vector2(r * 0.66, 1.0)], [color.darkened(0.15), color, color.lightened(0.15), color.darkened(0.1)],
		ROUND_SIDES, true)
	m.glow = 1.0
	m.lathe([Vector2(r * 0.68, 1.0), Vector2(r * 0.4, 2.0), Vector2(0, 2.3)],
		[color.lightened(0.55), color.lightened(0.75)], ROUND_SIDES, true)
	m.glow = 0.0
	m.place = was


## Turns the lathe's axis to point away from the middle, at "at".
static func _outward(at: Vector3) -> Transform3D:
	var side := 1.0 if at.z >= 0.0 else -1.0
	return Transform3D(Basis(Vector3.RIGHT, side * PI / 2.0), at)
