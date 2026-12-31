## The shapes of a drift and of a boost, all unlit toy colors: a dark piece of skid mark, a light round puff of smoke, a
## blue diamond spark for level 1, an orange four-point star for level 2 (another shape, so color is not the only sign)
## and a short two-color flame. The puff and the sparks are flat and turn to the camera. Each has few triangles.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")

const MARK := Color("#2c2a33")
## A cool gray: white is lost on the pale road.
const SMOKE := Color("#c3ccd9")
const BLUE := Color("#1f7cff")
const ORANGE := Color("#ff8a12")
const FLAME_OUTER := Color("#ff7a12")
const FLAME_INNER := Color("#ffe34d")


static func kept_mark() -> ArrayMesh:
	return Kept.mesh(&"skid_mark", mark)


static func kept_smoke() -> ArrayMesh:
	return Kept.mesh(&"drift_smoke", smoke)


static func kept_blue() -> ArrayMesh:
	return Kept.mesh(&"blue_spark", blue)


static func kept_orange() -> ArrayMesh:
	return Kept.mesh(&"orange_spark", orange)


static func kept_flame() -> ArrayMesh:
	return Kept.mesh(&"boost_flame", flame)


## 1 wide along x and 1 long along z, flat.
static func mark() -> ArrayMesh:
	var m := Models.Mesher.new()
	var a := Vector3(-0.5, 0.0, -0.5)
	var b := Vector3(0.5, 0.0, -0.5)
	var c := Vector3(0.5, 0.0, 0.5)
	var d := Vector3(-0.5, 0.0, 0.5)
	m.flat(a, b, c, MARK, Vector3.UP)
	m.flat(a, c, d, MARK, Vector3.UP)
	return m.mesh(_unlit(true))


## A disc of six sides, 1 in radius.
static func smoke() -> ArrayMesh:
	var m := Models.Mesher.new()
	for i in 6:
		var from := Vector3(cos(TAU * i / 6.0), sin(TAU * i / 6.0), 0.0)
		var to := Vector3(cos(TAU * (i + 1) / 6.0), sin(TAU * (i + 1) / 6.0), 0.0)
		m.flat(Vector3.ZERO, from, to, SMOKE, Vector3.BACK)
	return m.mesh(_turned_to_camera(true))


## A diamond 1 high each way.
static func blue() -> ArrayMesh:
	var m := Models.Mesher.new()
	_diamond(m, Vector2(0.75, 1.0), BLUE)
	return m.mesh(_turned_to_camera(false))


## A star of four points, 1.5 out: two thin diamonds crossed.
static func orange() -> ArrayMesh:
	var m := Models.Mesher.new()
	_diamond(m, Vector2(0.4, 1.5), ORANGE)
	_diamond(m, Vector2(1.5, 0.4), ORANGE)
	return m.mesh(_turned_to_camera(false))


## Points back along +z from its foot at the origin, 1.9 long: the yellow core lies on top, where the camera looks.
static func flame() -> ArrayMesh:
	var m := Models.Mesher.new()
	var back := Basis(Vector3.RIGHT, PI / 2.0)
	m.cylinder(Vector3(0, 0, 0.95), Vector3(0.65, 0.0, 1.9), FLAME_OUTER, 4, back)
	m.cylinder(Vector3(0, 0.34, 0.6), Vector3(0.42, 0.0, 1.2), FLAME_INNER, 4, back)
	return m.mesh(_unlit(false))


static func _diamond(m: Models.Mesher, half: Vector2, color: Color) -> void:
	var right := Vector3(half.x, 0.0, 0.0)
	var up := Vector3(0.0, half.y, 0.0)
	m.flat(-right, right, up, color, Vector3.BACK)
	m.flat(-right, right, -up, color, Vector3.BACK)


static func _turned_to_camera(fades: bool) -> StandardMaterial3D:
	var out := _unlit(fades)
	out.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	out.billboard_keep_scale = true
	return out


static func _unlit(fades: bool) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.vertex_color_use_as_albedo = true
	out.vertex_color_is_srgb = true
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	if fades:
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return out
