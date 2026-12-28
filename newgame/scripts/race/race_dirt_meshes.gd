## The shapes of the dirt: a chunky brown clod, a soft brown puff of dust and a flat piece of wheel mark. All unlit and
## brown, so that none reads as the white puffs of a knock in either renderer.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")

const CLOD_DARK := Color("#6b4526")
const CLOD_LIGHT := Color("#94663a")
## Darker than the worn earth, or a puff over it is not seen.
const DUST := Color("#9a6c3c")
const MARK := Color("#6e4a28")


## The three, made once and kept (race_kept_meshes.gd).
static func kept_clod() -> ArrayMesh:
	return Kept.mesh(&"clod", clod)


static func kept_dust() -> ArrayMesh:
	return Kept.mesh(&"dust", dust)


static func kept_mark() -> ArrayMesh:
	return Kept.mesh(&"mark", mark)


## About 1 in radius, of two lumps in two browns.
static func clod() -> ArrayMesh:
	var m := Models.Mesher.new()
	m.ball(Vector3.ZERO, Vector3(1.0, 0.8, 0.9), CLOD_DARK, Vector2i(5, 3))
	m.ball(Vector3(0.3, 0.45, 0.2), Vector3.ONE * 0.6, CLOD_LIGHT, Vector2i(5, 3))
	return m.mesh(_unlit(false))


static func dust() -> ArrayMesh:
	var m := Models.Mesher.new()
	m.ball(Vector3.ZERO, Vector3(1.0, 0.8, 1.0), DUST, Vector2i(8, 5))
	return m.mesh(_unlit(true))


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


# The place's color carries how far it has faded.
static func _unlit(fades: bool) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.vertex_color_use_as_albedo = true
	out.vertex_color_is_srgb = true
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	if fades:
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return out
