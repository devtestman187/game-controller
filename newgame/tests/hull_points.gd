## The corners of a mesh that decide whether all of it is inside something that bulges outward everywhere (a ball, the
## camera's view): those on its convex hull. Every other corner lies between them, so looking at these alone finds the
## same faults.
extends RefCounted


## Corners of the mesh itself, each once: the hull's own are rounded, so the nearest real one stands for each.
static func of(mesh: ArrayMesh) -> PackedVector3Array:
	var corners: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var out: Dictionary[Vector3, bool] = {}
	for at in mesh.create_convex_shape(true, false).points:
		var nearest := corners[0]
		for corner in corners:
			if corner.distance_squared_to(at) < nearest.distance_squared_to(at):
				nearest = corner
		out[nearest] = true
	return PackedVector3Array(out.keys())
