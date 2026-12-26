## Many meshes joined into one, so one draw: whole arrays are moved at once, which is fast enough to be done in small
## steps. The meshes have one surface with places, normals and colors and no index.
extends RefCounted

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


func add(part: ArrayMesh, at := Transform3D.IDENTITY) -> void:
	var arrays := part.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	_points.append_array(at * points)
	# A normal turns by the inverse transpose; its length is not stored.
	_normals.append_array(Transform3D(at.basis.inverse().transposed()) * normals)
	_colors.append_array(colors)


func mesh(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out
