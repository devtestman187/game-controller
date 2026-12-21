## What the parts of the speed scene share: the colors, the one material, how a mesh gets into the tree and where
## points on the road are.
extends RefCounted

const Track := preload("res://scripts/track.gd")
const Models := preload("res://scripts/models.gd")

## The player colors, by car number.
const COLORS: Array[Color] = [Color("#2e86de"), Color("#f08a24"), Color("#8e5cc9"), Color("#1aa59a"),
	Color("#e84393"), Color("#f2c230"), Color("#d63031"), Color("#7cc242")]
const INK := Color("#333333")
const GRASS := Color("#b9dda8")
const ROAD := Color("#e9e2d2")
const PLAZA := Color("#e2cfa6")
const CREAM := Color("#fff1d6")
const WOOD := Color("#9a6a3a")
const LEAVES := Color("#6fae66")
const WHITE := Color("#ffffff")

## One material for every mesh, colored by vertex, so that the renderer can batch them.
var material := StandardMaterial3D.new()


func _init() -> void:
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED


func instance(mesh: Mesh, node_name: String, casts: bool, parent: Node) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = node_name
	out.mesh = mesh
	out.cast_shadow = _shadow(casts)
	parent.add_child(out)
	return out


func multi(mesh: Mesh, node_name: String, places_at: Array[Transform3D], casts: bool,
		parent: Node) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places_at.size()
	for i in places_at.size():
		many.set_instance_transform(i, places_at[i])
	var out := MultiMeshInstance3D.new()
	out.name = node_name
	out.multimesh = many
	out.cast_shadow = _shadow(casts)
	# Cars drive the whole loop, so a moving MultiMesh is never culled by where it started.
	out.custom_aabb = AABB(Vector3(-50, -5, -35), Vector3(100, 20, 70))
	parent.add_child(out)
	return out


## A point of the road: s along it, lateral across, y up.
static func on_road(s: float, lateral: float, y: float) -> Vector3:
	return Track.at(s, lateral).pos + Vector3.UP * y


## A flat piece of road between two distances along it. across is (left lateral, right lateral, y up).
## from and to stay full floats: in a vector they would lose precision and move the edges.
static func strip(m: Models.Mesher, from: float, to: float, across: Vector3, color: Color) -> void:
	m.quad([on_road(from, across.x, across.z), on_road(to, across.x, across.z), on_road(to, across.y, across.z),
		on_road(from, across.y, across.z)], color)


static func _shadow(casts: bool) -> GeometryInstance3D.ShadowCastingSetting:
	return (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
