## What the town's toys and rewards do with a mesh: join parts into one draw, gray it, and put it in a node that casts
## nothing.
extends RefCounted

## How far a gray toy is lifted toward white, so that it reads as faded and not as dark.
const GRAY_LIFT := 0.2


static func node(parent: Node3D, node_name: String, mesh: Mesh) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = node_name
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	return out


## One surface of all the meshes, each moved to its place.
static func joined(meshes: Array[Mesh], places: Array[Transform3D], material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in meshes.size():
		tool.append_from(meshes[i], 0, places[i])
	tool.set_material(material)
	return tool.commit()


## A color's own shade of gray, solid, as a toy whose player is away wears it.
static func gray_of(color: Color) -> Color:
	var light := color.get_luminance()
	return Color(light, light, light).lerp(Color.WHITE, GRAY_LIFT)


## The same shape with every color turned to its own shade of gray.
static func gray(mesh: ArrayMesh, material: Material) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in colors.size():
		colors[i] = gray_of(colors[i])
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out
