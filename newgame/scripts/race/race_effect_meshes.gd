## The three shapes round a driver: a rimmed star and a rimmed arrow, flat in the XY plane and facing +Z, and a puff.
## The star and the arrow are unlit, so that gold and green read the same from every side of the loop.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")

const GOLD := Color("#ffd23f")
const GREEN := Color("#2f9e44")
## The star's dark rim as a share of its whole radius, which is 1: gold alone is lost on the pale road.
const STAR_FILL := 0.77
## A star's inner corners, as a share of the radius of its five points.
const STAR_WAIST := 0.48
## The arrow's white rim, in the arrow's units (the plain arrow is 1.9 high).
const ARROW_RIM := 0.16
## How far a shape's color lies in front of its rim.
const LAYER_LIFT := 0.08
## A puff is a little cloud of balls, as (x, y, radius): one ball alone reads as one more white hand.
const PUFF_BALLS: Array[Vector3] = [Vector3(0.0, 0.05, 0.7), Vector3(-0.62, -0.12, 0.5), Vector3(0.62, -0.08, 0.54),
	Vector3(0.2, 0.28, 0.42)]
const PUFF_DETAIL := Vector2i(10, 6)
## A ball's height and depth as shares of its width: a puff is flat, a hand is round.
const PUFF_FLAT := Vector3(1.0, 0.6, 0.5)
## Cool light gray-blue, not the gloves' white, with the same balls a step darker showing under it.
const PUFF_LIGHT := Color("#c4d6ea")
const PUFF_SHADE := Color("#93a9c8")
const PUFF_UNDER := Vector3(0.0, -0.2, -0.3)


## The three, made once and kept (race_kept_meshes.gd).
static func kept_arrow() -> ArrayMesh:
	return Kept.mesh(&"arrow", arrow)


static func kept_star() -> ArrayMesh:
	return Kept.mesh(&"star", star)


static func kept_puff() -> ArrayMesh:
	return Kept.mesh(&"puff", puff)


static func star() -> ArrayMesh:
	var m := Models.Mesher.new()
	_star_layer(m, 1.0, 0.0, Kit.INK)
	_star_layer(m, STAR_FILL, LAYER_LIFT, GOLD)
	return m.mesh(_unlit())


static func arrow() -> ArrayMesh:
	var m := Models.Mesher.new()
	_arrow_layer(m, ARROW_RIM, 0.0, Kit.WHITE)
	_arrow_layer(m, 0.0, LAYER_LIFT, GREEN)
	return m.mesh(_unlit())


## A flat cloud about 1 in radius, unlit, so that it keeps its color in sun and shade.
static func puff() -> ArrayMesh:
	var m := Models.Mesher.new()
	for ball in PUFF_BALLS:
		var at := Vector3(ball.x, ball.y, 0.0)
		m.ball(at + PUFF_UNDER, PUFF_FLAT * ball.z, PUFF_SHADE, PUFF_DETAIL)
		m.ball(at, PUFF_FLAT * ball.z, PUFF_LIGHT, PUFF_DETAIL)
	return m.mesh(_unlit())


static func _unlit() -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.vertex_color_use_as_albedo = true
	out.vertex_color_is_srgb = true
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	return out


static func _star_layer(m: Models.Mesher, size: float, lift: float, color: Color) -> void:
	var middle := Vector3(0, 0, lift)
	for i in 10:
		var from := TAU * i / 10.0
		var to := TAU * (i + 1) / 10.0
		var far := size if i % 2 == 0 else size * STAR_WAIST
		var next := size * STAR_WAIST if i % 2 == 0 else size
		m.flat(middle, middle + Vector3(sin(from), cos(from), 0) * far, middle + Vector3(sin(to), cos(to), 0) * next,
			color, Vector3.BACK)


# A fat arrow up: a head of three corners over a square shaft, both wider by `rim`.
static func _arrow_layer(m: Models.Mesher, rim: float, lift: float, color: Color) -> void:
	var tip := Vector3(0, 0.9 + rim * 1.4, lift)
	var wide := 0.8 + rim * 1.5
	m.flat(tip, Vector3(-wide, -rim, lift), Vector3(wide, -rim, lift), color, Vector3.BACK)
	var half := 0.3 + rim
	var top := 0.025 + rim
	var bottom := -0.825 - rim
	m.flat(Vector3(-half, top, lift), Vector3(half, top, lift), Vector3(half, bottom, lift), color, Vector3.BACK)
	m.flat(Vector3(-half, top, lift), Vector3(half, bottom, lift), Vector3(-half, bottom, lift), color, Vector3.BACK)
