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
const BIT_UNITS := 0.11
## How many times a piece of speed 1 crosses the picture in a second, and how many falls the last one waits.
const FALLS_PER_S := 0.24
const LATEST_START := 0.9
const SWAY_UNITS := 0.2
const SWAY_RAD_PER_S := 2.3
const TURN_RAD_PER_S := 4.0
## A piece in the MultiMesh's buffer: three rows of four numbers for its place, and one for its color.
const PLACE_ROWS := 3
const BIT_ROWS := 4
## Paint that names no player; the blue is the toys' own.
const CONFETTI_INKS: Array[Color] = [ToyPaint.COLORS[0], Color("#b35cf0"), Color("#ff69bd"), Color("#ffd23f"),
	Color.WHITE]

var _works := Fireworks.new()
var _confetti := MultiMesh.new()
## For each piece: across (-1..1), start, speed, turn.
var _bits: Array[Vector4] = []
## What each piece turns about.
var _axes := PackedVector3Array()
var _falling: MultiMeshInstance3D
## The confetti's buffer, a row of four numbers at a time, written whole once a picture; the colors only at the start.
var _rows := PackedVector4Array()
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
	_rows.resize(CONFETTI * BIT_ROWS)
	for i in CONFETTI:
		var ink := CONFETTI_INKS[i % CONFETTI_INKS.size()]
		_rows[i * BIT_ROWS + PLACE_ROWS] = Vector4(ink.r, ink.g, ink.b, ink.a)
		var across := random.randf_range(-1.0, 1.0)
		# Fewer pieces over the middle, where the faces and numbers are.
		if i % 6 != 0:
			across = signf(across) * lerpf(0.45, 1.0, absf(across))
		_bits.append(Vector4(across, random.randf(), random.randf_range(0.7, 1.4), random.randf_range(0.0, TAU)))
		_axes.append(Vector3(sin(_bits[i].w), cos(_bits[i].w), 0.3).normalized())
	_falling = MultiMeshInstance3D.new()
	_falling.multimesh = _confetti
	_falling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_falling)


## `aspect` is the screen's width over its height.
func pose(t_s: float, aspect: float) -> void:
	_works.set_time(t_s)
	_falling.visible = t_s > CONFETTI_FROM_S
	if not _falling.visible:
		return
	var half := CONFETTI_AHEAD * tan(deg_to_rad(_fov * 0.5))
	for i in CONFETTI:
		var b := _bits[i]
		var fall := (t_s - CONFETTI_FROM_S) * FALLS_PER_S * b.z - b.y * LATEST_START
		var row := i * BIT_ROWS
		if fall <= 0.0:
			# Still to come: no size.
			for axis in PLACE_ROWS:
				_rows[row + axis] = Vector4.ZERO
			continue
		# From a little over the picture to a little under it.
		var y := half * (1.08 - 2.16 * fposmod(fall, 1.0))
		var x := b.x * half * aspect + SWAY_UNITS * sin(t_s * SWAY_RAD_PER_S + b.w)
		var turn := Basis(_axes[i], t_s * TURN_RAD_PER_S * b.z + b.w)
		var turned := turn.scaled_local(Vector3.ONE * BIT_UNITS).transposed()
		_rows[row] = Vector4(turned.x.x, turned.x.y, turned.x.z, x)
		_rows[row + 1] = Vector4(turned.y.x, turned.y.y, turned.y.z, y)
		_rows[row + 2] = Vector4(turned.z.x, turned.z.y, turned.z.z, -CONFETTI_AHEAD)
	_confetti.buffer = _rows.to_byte_array().to_float32_array()
