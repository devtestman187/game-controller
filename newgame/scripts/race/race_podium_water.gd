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
const SEE_THROUGH := 0.72

var _column := MeshInstance3D.new()
var _balls := MultiMesh.new()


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
	var many := MultiMeshInstance3D.new()
	many.name = "Balls"
	many.multimesh = _balls
	many.custom_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 20, 16))
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(many)


## `from` is the blowhole, `high` the stream's length up to the raft's underside, t_s the ending's time.
func pose(from: Vector3, high: float, t_s: float) -> void:
	var open := clampf(high / 0.6, 0.0, 1.0)
	visible = high > 0.02
	_column.position = from
	_column.scale = Vector3(1, maxf(high, 0.01), 1)
	var at := 0
	for i in SWELLS:
		var u := fposmod(i / float(SWELLS) + t_s * 0.9, 1.0)
		var size := (1.35 + 0.25 * sin(i * 2.4)) * WIDE * 1.8 * open
		_put(at, from + Vector3(0, u * high, 0), Vector3(size, size * 1.5, size), Color(Shapes.WATER, 0.5))
		at += 1
	var top := from + Vector3(0, high, 0)
	for one: Vector4 in foam(t_s):
		# A little wider than high: a cushion.
		_put(at, top + Vector3(one.x, one.y, one.z), Vector3(1.15, 0.8, 1.0) * one.w * open, Color(Shapes.FOAM, 0.95))
		at += 1
	var fall := maxf(high - CURTAIN_END, 0.0)
	# In mirrored pairs, as the foam, so that the curtain is the same on both sides.
	for i in DROPS / 2:
		var u := fposmod(i * 0.618034 + t_s * (0.7 + 0.2 * fposmod(i * 0.37, 1.0)), 1.0)
		# From the back round one side to the front.
		var round_rad := PI * (fposmod(i * 0.754877, 1.0) - 0.5)
		var reach := lerpf(CURTAIN.x, CURTAIN.y, sqrt(u) * (0.75 + 0.25 * fposmod(i * 0.53, 1.0)))
		var size := (0.24 + 0.14 * fposmod(i * 0.29, 1.0)) * clampf(minf(u * 4.0, (1.0 - u) * 4.0), 0.0, 1.0) * open
		for side: float in [-1.0, 1.0]:
			var down := Vector3(side * cos(round_rad) * reach, -0.2 - u * u * fall, sin(round_rad) * reach * 0.7)
			_put(at, top + down, Vector3(size, size * 1.35, size), Color(Shapes.DROP_MIDDLE, 0.85))
			at += 1


## The foam under the raft: each puff's place from the stream's top (x, y, z) and its size (w).
static func foam(t_s: float) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in FOAM / 2:
		# From the back round one side to the front; the other side is its mirror.
		var round_rad := PI * ((i + 0.5) / (FOAM / 2) - 0.5)
		var size := 0.74 + 0.08 * sin(t_s * 4.0 + i * 1.9)
		for side: float in [-1.0, 1.0]:
			out.append(Vector4(side * cos(round_rad) * 0.9, -0.18, sin(round_rad) * 0.6, size))
	return out


func _put(at: int, place: Vector3, size: Vector3, color: Color) -> void:
	_balls.set_instance_transform(at, Transform3D(Basis.from_scale(size), place))
	_balls.set_instance_color(at, color)
