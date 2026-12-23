## A finished model's corners as plain arrays, the first half of building it, and the mesh made from them, the second.
extends RefCounted

## In the layout of ArrayMesh.add_surface_from_arrays.
var arrays: Array = []
var triangles := 0
var _mesh: ArrayMesh


func _init() -> void:
	arrays.resize(Mesh.ARRAY_MAX)


## Main thread only. Made at the first call and shared by every model made from these arrays.
func mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = ArrayMesh.new()
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _mesh
