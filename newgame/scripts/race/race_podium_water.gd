## The one thick stream the podium floats on: a see-through column from the blowhole, round swells running up it, a
## cushion of foam under the raft and a soft curtain of drops close round the stream. All in two draws; one time from
## the caller, no clock.
extends Node3D

const Models := preload("res://scripts/models.gd")
const Shapes := preload("res://scripts/race/race_whale_mesh.gd")

const WIDE := 0.62
const SWELLS := 8
const FOAM := 12
const DROPS := 70
## How far out from the stream the curtain falls, and how far it may come down: never to the whale's face.
const CURTAIN := Vector2(1.2, 2.3)
## The curtain ends this far over the blowhole.
const CURTAIN_END := -0.1
const SEE_THROUGH := 0.72

var paint := StandardMaterial3D.new()
var _column := MeshInstance3D.new()
var _balls := MultiMesh.new()


func _init() -> void:
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tube := Models.Mesher.new()
	var clear := Color(Shapes.WATER_DEEP, SEE_THROUGH)
	tube.cylinder(Vector3(0, 0.5, 0), Vector3(WIDE * 0.85, WIDE, 1.0), clear, 16)
	tube.cylinder(Vector3(0, 0.5, 0), Vector3(WIDE * 0.45, WIDE * 0.55, 1.02), Color(Shapes.DROP_MIDDLE, 0.9), 12)
	_column.name = "Column"
	_column.mesh = tube.mesh(paint)
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_column)
	var ball := Models.Mesher.new()
	ball.ball(Vector3.ZERO, Vector3.ONE * 0.5, Color.WHITE, Vector2i(6, 4))
	_balls.transform_format = MultiMesh.TRANSFORM_3D
	_balls.use_colors = true
	_balls.mesh = ball.mesh(paint)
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
		var size := (1.35 + 0.25 * sin(i * 2.4)) * WIDE * 1.6 * open
		_put(at, from + Vector3(0, u * high, 0), Vector3(size, size * 1.5, size), Color(Shapes.WATER, 0.45))
		at += 1
	var top := from + Vector3(0, high, 0)
	for i in FOAM:
		var round_rad := TAU * i / FOAM + t_s * 0.6
		var size := (0.55 + 0.15 * sin(t_s * 4.0 + i * 1.9)) * open
		var out := Vector3(cos(round_rad) * 0.85, -0.18, sin(round_rad) * 0.6)
		_put(at, top + out, Vector3.ONE * size, Color(Shapes.FOAM, 0.9))
		at += 1
	var fall := maxf(high - CURTAIN_END, 0.0)
	for i in DROPS:
		var u := fposmod(i * 0.618034 + t_s * (0.7 + 0.2 * fposmod(i * 0.37, 1.0)), 1.0)
		var round_rad := i * 2.399963
		var reach := lerpf(CURTAIN.x, CURTAIN.y, sqrt(u) * (0.75 + 0.25 * fposmod(i * 0.53, 1.0)))
		var size := (0.26 + 0.18 * fposmod(i * 0.29, 1.0)) * clampf((1.0 - u) * 5.0, 0.0, 1.0) * open
		var down := Vector3(cos(round_rad) * reach, -0.15 - u * u * fall, sin(round_rad) * reach * 0.7)
		_put(at, top + down, Vector3(size, size * 1.4, size), Color(Shapes.DROP_MIDDLE, 0.8))
		at += 1


func _put(at: int, place: Vector3, size: Vector3, color: Color) -> void:
	_balls.set_instance_transform(at, Transform3D(Basis.from_scale(size), place))
	_balls.set_instance_color(at, color)
