## The drawn corners under a node of the town, for tests that measure what is seen.
extends RefCounted


## In the world when the node is in the tree, else from the node's parent; the windmill's sails turned as the model's
## shader turns them.
static func of(node: Node, place := Transform3D.IDENTITY) -> PackedVector3Array:
	var out := PackedVector3Array()
	var spatial := node as Node3D
	var here := place
	if spatial != null:
		here = spatial.global_transform if spatial.is_inside_tree() else place * spatial.transform
	if node is MeshInstance3D:
		var part := node as MeshInstance3D
		var paint := part.material_override as ShaderMaterial
		for surface in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in points.size():
				var at := points[i]
				if paint != null:
					var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
					var spins: int = paint.get_shader_parameter("spin_parts")
					if (spins >> int(marks[i].x + 0.5)) & 1 == 1:
						var hub: Vector3 = paint.get_shader_parameter("hub")
						var axle: Vector3 = paint.get_shader_parameter("axle")
						var turn: float = paint.get_shader_parameter("sail_angle")
						at = hub + (at - hub).rotated(axle.normalized(), turn)
				out.append(here * at)
	for child in node.get_children():
		out.append_array(of(child, here))
	return out
