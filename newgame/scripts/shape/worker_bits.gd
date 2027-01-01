## The toy's loose parts, all one ball drawn many times: two arms, two gloves, two feet, then the drops, puffs and
## stars. Positions are field units as worlds: x to the right, z down the screen, y toward the camera.
extends MultiMeshInstance3D

const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Moments := preload("res://scripts/shape/worker_moments.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## The two arms, gloves and feet, and what is left for effects: with them a toy is under 2,500 triangles.
const LIMBS := 6
const COUNT := 11
const ARM_THICK := 0.62
const GLOVE := 1.15
const FOOT := Vector3(0.95, 0.75, 1.2)
const DROP := Color("#3fb8ff")
const DUST := Color("#cfae80")
const STAR := Color("#ffc21a")
## The puff's clumps, from the piece's middle, and how far out they start.
const CLUMPS: Array[Vector2] = [Vector2(-1, 0.6), Vector2(1, 0.6), Vector2(0, 1.1)]
const PUFF_REACH := 6.0
## A toy walks over the whole board: what moves with it is never left out for where it started.
const ANYWHERE := AABB(Vector3(-40, -10, -40), Vector3(260, 60, 180))

## Where each ball is, as the graphics card was last told.
var places: Array[Transform3D] = []
var _used := LIMBS


func _init() -> void:
	places.resize(COUNT)
	places.fill(Transform3D.IDENTITY)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = Meshes.ball()
	many.instance_count = COUNT
	many.visible_instance_count = LIMBS
	many.custom_aabb = ANYWHERE
	multimesh = many
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The colors of the arms and the feet; the gloves are white.
func paint(arms: Color, feet: Color, gloves: Color) -> void:
	for side in 2:
		multimesh.set_instance_color(side, arms)
		multimesh.set_instance_color(2 + side, gloves)
		multimesh.set_instance_color(4 + side, feet)


## Side 0 is the one on the screen's left.
func arm(side: int, shoulder: Vector3, glove: Vector3) -> void:
	var way := glove - shoulder
	var turn := Basis(Quaternion(Vector3.UP, way.normalized())) if way.length() > 0.01 else Basis.IDENTITY
	_place(side, Transform3D(turn * Basis.from_scale(Vector3(ARM_THICK, way.length() / 2.0 + 0.2, ARM_THICK)),
		shoulder + way / 2.0))
	_place(2 + side, Transform3D(Basis.from_scale(Vector3.ONE * GLOVE), glove))


func foot(side: int, at: Vector3, turn: Basis) -> void:
	_place(4 + side, Transform3D(turn * Basis.from_scale(FOOT), at))


## top is over the toy's head; the puff lies round the piece that was set down.
func effects(moments: Moments, top: Vector3) -> void:
	_used = LIMBS
	if moments.puff < 1.0:
		_puff(moments.puff, Vector3(moments.puff_at.x, top.y, moments.puff_at.y))
	if moments.spark < 1.0:
		_stars(moments.spark, top)
	if moments.sweat:
		_drops(moments.time, top)
	multimesh.visible_instance_count = _used


func _drops(time: float, top: Vector3) -> void:
	for i in 3:
		var u := fposmod(time * 1.6 + i * 0.37, 1.0)
		var x: float = [-1.0, 1.0, 1.0][i]
		var at := top + Vector3(x * (4.2 + u * 2.4), 1.0, 0.8 - i * 0.8 - sin(u * PI) * 1.5 + u * 2.8)
		var size := 1.0 - 0.4 * u
		_add(Transform3D(Basis(Vector3.UP, x * 0.6) * Basis.from_scale(Vector3(0.75, 0.75, 1.2) * size), at), DROP)


func _puff(gone: float, middle: Vector3) -> void:
	for clump in CLUMPS:
		var out := clump * (PUFF_REACH + 3.0 * gone)
		var size := maxf(0.05, 1.9 * (1.0 - gone * gone))
		_add(Transform3D(Basis.from_scale(Vector3.ONE * size), middle + Vector3(out.x, 0, out.y)), DUST)


## Short rays flying out over the head.
func _stars(gone: float, top: Vector3) -> void:
	for i in COUNT - _used:
		var a := PI + PI * (i + 0.5) / (COUNT - LIMBS)
		var way := Vector3(cos(a), 0, sin(a))
		var size := maxf(0.05, sin(gone * PI))
		var turn := Basis(Quaternion(Vector3.RIGHT, way))
		_add(Transform3D(turn * Basis.from_scale(Vector3(1.25, 0.3, 0.3) * size),
			top + way * (3.4 + 3.0 * gone) + Vector3(0, 0, 1.0)), STAR)


func _add(at: Transform3D, color: Color) -> void:
	if _used >= COUNT:
		return
	multimesh.set_instance_color(_used, color)
	_place(_used, at)
	_used += 1


func _place(index: int, at: Transform3D) -> void:
	places[index] = at
	multimesh.set_instance_transform(index, at)
