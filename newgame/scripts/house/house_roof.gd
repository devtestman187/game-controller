## The trophy house's roof with its awning, and the flag on it, added to a Mesher. The roof ends exactly
## Sizes.ROOF_HIGH over its foot, flat on top for the toy; only the flag goes higher.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")

const CREAM := Color("#fff6e4")
const GOLD := Color("#ffd23f")
## Depths (z) of the eaves' front and of the flat top's front and back.
const EAVE := 1.46
const TOP_FRONT := 1.0
const TOP_BACK := -1.1
## How much narrower than the house the flat top is.
const TOP_LESS := 0.98
## The awning's bar over the eaves, and about how wide one of its scallops is.
const BAR_UP := 0.27
const BAR_HIGH := 0.09
const SCALLOP := 0.38
## The pole over the roof and its knob's radius: the flag's top is their sum over the toy's spot.
const POLE := 1.7
const KNOB := 0.09
const CLOTH_LONG := 0.7
const CLOTH_HIGH := 0.72
## The golden cloth is this much longer and higher, to be seen from the sofa.
const GOLD_GROWN := 1.7
## The pole stands this share of the house's width left of the middle.
const POLE_SHARE := 0.38
## The cloth is the last thing add_flag() makes: 4 quads of 2 triangles.
const CLOTH_CORNERS := 24


## `wide` is the house's width, `foot` the top of the highest floor.
static func add(m: Models.Mesher, wide: float, color: Color, foot: float) -> void:
	_slopes(m, wide, color, foot)
	_awning(m, wide + Sizes.ROOF_MORE, color, foot)


## The flag that stands on that roof. `gold_flag` is the party winner's: a golden cloth, larger than the others.
static func add_flag(m: Models.Mesher, wide: float, color: Color, foot: float, gold_flag := false) -> void:
	var pole := Vector3(-wide * POLE_SHARE, foot + Sizes.ROOF_HIGH, -0.3)
	_flag(m, pole, GOLD if gold_flag else color, GOLD_GROWN if gold_flag else 1.0)


static func _slopes(m: Models.Mesher, wide: float, color: Color, foot: float) -> void:
	var low := (wide + Sizes.ROOF_MORE) * 0.5
	var top := (wide - TOP_LESS) * 0.5
	var high := foot + Sizes.ROOF_HIGH
	var back := -Sizes.DEEP * 0.5
	m.quad([Vector3(-low, foot, EAVE), Vector3(low, foot, EAVE), Vector3(top, high, TOP_FRONT),
		Vector3(-top, high, TOP_FRONT)], color, Vector3.BACK)
	m.quad([Vector3(-top, high, TOP_FRONT), Vector3(top, high, TOP_FRONT), Vector3(top, high, TOP_BACK),
		Vector3(-top, high, TOP_BACK)], color.lightened(0.35), Vector3.UP)
	m.quad([Vector3(-low, foot, EAVE), Vector3(low, foot, EAVE), Vector3(low, foot, back), Vector3(-low, foot, back)],
		color.darkened(0.3), Vector3.DOWN)
	for side: float in [-1.0, 1.0]:
		m.quad([Vector3(side * low, foot, EAVE), Vector3(side * low, foot, back), Vector3(side * top, high, TOP_BACK),
			Vector3(side * top, high, TOP_FRONT)], color.darkened(0.22), Vector3(side, 0.5, 0))
	# The top's front edge, so that the roof ends clearly against the sky.
	m.quad([Vector3(-top, high - 0.08, TOP_FRONT + 0.06), Vector3(top, high - 0.08, TOP_FRONT + 0.06),
		Vector3(top, high, TOP_FRONT + 0.01), Vector3(-top, high, TOP_FRONT + 0.01)], CREAM, Vector3.BACK)


# A cream bar with scallops under it, cream and the player's color by turns, as on a toy shop.
static func _awning(m: Models.Mesher, long: float, color: Color, foot: float) -> void:
	var z := EAVE + 0.02
	var bar := foot + BAR_UP
	var half := long * 0.5
	m.quad([Vector3(-half, bar, z), Vector3(half, bar, z), Vector3(half, bar + BAR_HIGH, z),
		Vector3(-half, bar + BAR_HIGH, z)], CREAM, Vector3.BACK)
	var count := roundi(long / SCALLOP)
	var step := long / count
	for i in count:
		var middle := Vector3(-half + step * (i + 0.5), bar, z)
		var paint := CREAM if i % 2 == 0 else color.lightened(0.15)
		for k in 4:
			var a := PI + PI * k / 4.0
			var b := PI + PI * (k + 1) / 4.0
			m.flat(middle, middle + Vector3(cos(a), sin(a), 0) * step * 0.5,
				middle + Vector3(cos(b), sin(b), 0) * step * 0.5, paint, Vector3.BACK)


# A pole with a gold knob and a waving cloth in the player's color, flying away from the toy.
static func _flag(m: Models.Mesher, foot: Vector3, color: Color, grown: float) -> void:
	m.cylinder(foot + Vector3(0, POLE * 0.5, 0), Vector3(0.05, 0.05, POLE), CREAM, 6)
	m.ball(foot + Vector3(0, POLE, 0), Vector3.ONE * KNOB, GOLD, Vector2i(8, 5))
	var top := foot + Vector3(0, POLE - 0.1, 0)
	var upper: Array[Vector3] = []
	var lower: Array[Vector3] = []
	for i in 5:
		var t := i / 4.0
		var wave := Vector3(-t * CLOTH_LONG * grown, sin(t * 6.0) * 0.07, sin(t * 7.0) * 0.1)
		upper.append(top + wave - Vector3(0, CLOTH_HIGH * grown * 0.2 * t, 0))
		lower.append(top + wave - Vector3(0, CLOTH_HIGH * grown * (1.0 - 0.4 * t), 0))
	for i in 4:
		m.quad([upper[i], upper[i + 1], lower[i + 1], lower[i]], color.darkened(0.14) if i % 2 == 1 else color,
			Vector3.BACK)
