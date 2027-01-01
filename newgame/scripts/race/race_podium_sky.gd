## The ending's sky: fireworks of the Shape Race in the players' colors, over the horizon, and confetti falling in front.
## A child of the ending's camera. One time from the caller.
extends Node3D

const Models := preload("res://scripts/models.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const ToyPaint := preload("res://scripts/toy_paint.gd")

## The bursts stand this far ahead of the camera, in the fireworks' own stage of 31 units from middle to top.
const AHEAD := 52.0
const STAGE_HALF := 31.0
## Places (x, y, when, reach): high enough to stay over the horizon, low enough not to be cut.
const PLACES: Array[Vector4] = [Vector4(-37, 19, 2.1, 9), Vector4(37, 20, 2.72, 9), Vector4(-16, 23, 3.34, 7.5)]
const CONFETTI := 150
const CONFETTI_AHEAD := 12.0
const CONFETTI_FROM_S := 1.6
## Paint that names no player; the blue is the toys' own.
const CONFETTI_INKS: Array[Color] = [ToyPaint.COLORS[0], Color("#b35cf0"), Color("#ff69bd"), Color("#ffd23f"),
	Color.WHITE]

var _works := Fireworks.new()
var _confetti := MultiMesh.new()
## For each piece: across (-1..1), start, speed, turn.
var _bits: Array[Vector4] = []
var _fov := 30.0


func _init(fov: float, inks: Array[Color]) -> void:
	_fov = fov
	# One volley: its sparks are the ending's most triangles.
	_works.position = Vector3(0, 0, -AHEAD)
	_works.scale = Vector3.ONE * (AHEAD * tan(deg_to_rad(fov * 0.5)) / STAGE_HALF)
	_works.set_places(PackedVector4Array(PLACES))
	recolor(inks)
	add_child(_works)


## The fireworks in these colors, in turn.
func recolor(inks: Array[Color]) -> void:
	var material := _works.material_override as ShaderMaterial
	var first := PackedVector3Array()
	var second := PackedVector3Array()
	var ember := PackedVector3Array()
	for i in Fireworks.PLACES.size():
		var ink := inks[i % inks.size()]
		var bright := ink.lightened(0.32)
		var dim := ink.darkened(0.25)
		first.append(Vector3(bright.r, bright.g, bright.b))
		second.append(Vector3(1.0, 0.75, 0.35))
		ember.append(Vector3(dim.r, dim.g, dim.b))
	material.set_shader_parameter("paint_a", first)
	material.set_shader_parameter("paint_b", second)
	material.set_shader_parameter("ember", ember)


## Its own step, after the fireworks: both at once are too much for one picture. Before the first pose().
func build_confetti() -> void:
	var m := Models.Mesher.new()
	m.quad(PackedVector3Array([Vector3(-0.5, -0.32, 0), Vector3(0.5, -0.32, 0), Vector3(0.5, 0.32, 0),
		Vector3(-0.5, 0.32, 0)]), Color.WHITE, Vector3.BACK)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_confetti.transform_format = MultiMesh.TRANSFORM_3D
	_confetti.use_colors = true
	_confetti.mesh = m.mesh(paint)
	_confetti.instance_count = CONFETTI
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for i in CONFETTI:
		_confetti.set_instance_color(i, CONFETTI_INKS[i % CONFETTI_INKS.size()])
		var across := random.randf_range(-1.0, 1.0)
		# Fewer pieces over the middle, where the faces and numbers are.
		if i % 6 != 0:
			across = signf(across) * lerpf(0.45, 1.0, absf(across))
		_bits.append(Vector4(across, random.randf(), random.randf_range(0.7, 1.4), random.randf_range(0.0, TAU)))
	var many := MultiMeshInstance3D.new()
	many.multimesh = _confetti
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(many)


## `aspect` is the screen's width over its height.
func pose(t_s: float, aspect: float) -> void:
	_works.set_time(t_s)
	var half := CONFETTI_AHEAD * tan(deg_to_rad(_fov * 0.5))
	for i in CONFETTI:
		var b := _bits[i]
		var fall := (t_s - CONFETTI_FROM_S) * 0.24 * b.z - b.y * 0.9
		var shown := t_s > CONFETTI_FROM_S and fall > 0.0
		var y := half * (1.08 - 2.16 * fposmod(fall, 1.0))
		var x := b.x * half * aspect + 0.2 * sin(t_s * 2.3 + b.w)
		var turn := Basis(Vector3(sin(b.w), cos(b.w), 0.3).normalized(), t_s * 4.0 * b.z + b.w)
		var size := 0.11 if shown else 0.0
		_confetti.set_instance_transform(i,
			Transform3D(turn.scaled_local(Vector3.ONE * size), Vector3(x, y, -CONFETTI_AHEAD)))
