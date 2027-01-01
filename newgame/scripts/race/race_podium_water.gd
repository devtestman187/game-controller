## The one thick stream the podium floats on: a see-through column from the blowhole, round swells running up it, a
## cushion of foam under the raft, the same on both sides, and a soft curtain of drops close round the stream. All in two
## draws; one time from the caller, no clock.
extends Node3D

const Models := preload("res://scripts/models.gd")
const Shapes := preload("res://scripts/race/race_whale_mesh.gd")
const Column := preload("res://scripts/race/race_podium_column.gdshader")
const Puff := preload("res://scripts/race/race_podium_drop.gdshader")

const WIDE := 0.62
const SWELLS := 8
## Puffs of foam, in mirrored pairs.
const FOAM := 14
const DROPS := 70
## How far out from the stream the curtain falls, and how far it may come down: never to the whale's face.
const CURTAIN := Vector2(1.2, 2.3)
## The curtain ends this far over the blowhole.
const CURTAIN_END := -0.1
## The curtain starts this far under the stream's top, and is this much flatter toward the camera than across.
const CURTAIN_UNDER := 0.2
const CURTAIN_DEEP := 0.7
const SEE_THROUGH := 0.72
const SWELL_ALPHA := 0.5
const FOAM_ALPHA := 0.95
const DROP_ALPHA := 0.85
## A stream shorter than this is not drawn; the balls have their full size from OPEN_UNITS on.
const LEAST_UNITS := 0.02
const OPEN_UNITS := 0.6
## How often a swell runs up the stream in a second, and a swell's and a drop's height against its width.
const SWELL_RUNS_PER_S := 0.9
const SWELL_LONG := 1.5
const DROP_LONG := 1.35
## A puff's shape, a little wider than high: a cushion. And the ring of puffs: how far out, under the top and deep.
const PUFF_SHAPE := Vector3(1.15, 0.8, 1.0)
const FOAM_OUT := 0.9
const FOAM_UNDER := 0.18
const FOAM_DEEP := 0.6
## A ball in the MultiMesh's buffer: three rows of four numbers for its place, and one for its color.
const PLACE_ROWS := 3
const BALL_ROWS := 4

var _column := MeshInstance3D.new()
var _balls := MultiMesh.new()
## The buffer, a row of four numbers at a time, written whole once a picture; the colors only here at the start.
var _rows := PackedVector4Array()


func _init() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = Column
	var tube := Models.Mesher.new()
	var clear := Color(Shapes.WATER_DEEP, SEE_THROUGH)
	tube.cylinder(Vector3(0, 0.5, 0), Vector3(WIDE * 0.85, WIDE, 1.0), clear, 16)
	tube.cylinder(Vector3(0, 0.5, 0), Vector3(WIDE * 0.45, WIDE * 0.55, 1.02), Color(Shapes.DROP_MIDDLE, 0.9), 12)
	_column.name = "Column"
	_column.mesh = tube.mesh(paint)
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_column)
	# A drop is a flat card that faces the camera and is drawn soft and round: two triangles, no edges.
	var card := QuadMesh.new()
	var soft := ShaderMaterial.new()
	soft.shader = Puff
	soft.render_priority = 1
	card.material = soft
	_balls.transform_format = MultiMesh.TRANSFORM_3D
	_balls.use_colors = true
	_balls.mesh = card
	_balls.instance_count = SWELLS + FOAM + DROPS
	_rows.resize(_balls.instance_count * BALL_ROWS)
	_paint(0, SWELLS, Color(Shapes.WATER, SWELL_ALPHA))
	_paint(SWELLS, SWELLS + FOAM, Color(Shapes.FOAM, FOAM_ALPHA))
	_paint(SWELLS + FOAM, _balls.instance_count, Color(Shapes.DROP_MIDDLE, DROP_ALPHA))
	var many := MultiMeshInstance3D.new()
	many.name = "Balls"
	many.multimesh = _balls
	many.custom_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 20, 16))
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(many)


# Colors the balls from `from` up to, not with, `to`.
func _paint(from: int, to: int, color: Color) -> void:
	for i in range(from, to):
		_rows[i * BALL_ROWS + PLACE_ROWS] = Vector4(color.r, color.g, color.b, color.a)


## `from` is the blowhole, `high` the stream's length up to the raft's underside, t_s the ending's time.
func pose(from: Vector3, high: float, t_s: float) -> void:
	visible = high > LEAST_UNITS
	if not visible:
		return
	var open := clampf(high / OPEN_UNITS, 0.0, 1.0)
	_column.position = from
	_column.scale = Vector3(1, high, 1)
	for i in SWELLS:
		var u := fposmod(i / float(SWELLS) + t_s * SWELL_RUNS_PER_S, 1.0)
		var size := (1.35 + 0.25 * sin(i * 2.4)) * WIDE * 1.8 * open
		_put(i, from + Vector3(0, u * high, 0), Vector3(size, size * SWELL_LONG, size))
	var top := from + Vector3(0, high, 0)
	for i in FOAM:
		var one := puff(i, t_s)
		_put(SWELLS + i, top + Vector3(one.x, one.y, one.z), PUFF_SHAPE * one.w * open)
	_pose_curtain(top, maxf(high - CURTAIN_END, 0.0), open, t_s)
	_balls.buffer = _rows.to_byte_array().to_float32_array()


# In mirrored pairs, as the foam, so that the curtain is the same on both sides. The odd shares spread the drops: no two
# start, fall or stand alike.
func _pose_curtain(top: Vector3, fall: float, open: float, t_s: float) -> void:
	var at := SWELLS + FOAM
	for i in DROPS / 2:
		var u := fposmod(i * 0.618034 + t_s * (0.7 + 0.2 * fposmod(i * 0.37, 1.0)), 1.0)
		# From the back round one side to the front.
		var round_rad := PI * (fposmod(i * 0.754877, 1.0) - 0.5)
		var reach := lerpf(CURTAIN.x, CURTAIN.y, sqrt(u) * (0.75 + 0.25 * fposmod(i * 0.53, 1.0)))
		var size := (0.24 + 0.14 * fposmod(i * 0.29, 1.0)) * clampf(minf(u * 4.0, (1.0 - u) * 4.0), 0.0, 1.0) * open
		var shape := Vector3(size, size * DROP_LONG, size)
		var down := Vector3(-cos(round_rad) * reach, -CURTAIN_UNDER - u * u * fall,
			sin(round_rad) * reach * CURTAIN_DEEP)
		_put(at, top + down, shape)
		down.x = -down.x
		_put(at + 1, top + down, shape)
		at += 2


## Puff `at` of the foam under the raft: its place from the stream's top (x, y, z) and its size (w). An odd one is the
## mirror of the one before it.
static func puff(at: int, t_s: float) -> Vector4:
	var pair := at / 2
	var side := -1.0 if at % 2 == 0 else 1.0
	# From the back round one side to the front.
	var round_rad := PI * ((pair + 0.5) / (FOAM / 2) - 0.5)
	return Vector4(side * cos(round_rad) * FOAM_OUT, -FOAM_UNDER, sin(round_rad) * FOAM_DEEP,
		0.74 + 0.08 * sin(t_s * 4.0 + pair * 1.9))


func _put(at: int, place: Vector3, size: Vector3) -> void:
	var row := at * BALL_ROWS
	_rows[row] = Vector4(size.x, 0.0, 0.0, place.x)
	_rows[row + 1] = Vector4(0.0, size.y, 0.0, place.y)
	_rows[row + 2] = Vector4(0.0, 0.0, size.z, place.z)
