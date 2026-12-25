## How tall a standing thing is, and how much picture is left over it: numbers only.
extends RefCounted

## Of the half height, kept free at the top so that it never touches the edge.
const EDGE_SHARE := 0.02


## For `node` in the tree where it comes to rest, seen from `eye` with the upright angle `fov_deg`: how far it can be
## lifted before its top leaves the picture (x, never below 0), and how high it reaches over its own foot (y).
static func over(node: Node3D, eye: Transform3D, fov_deg: float) -> Vector2:
	var top := tan(deg_to_rad(fov_deg) * 0.5) * (1.0 - EDGE_SHARE)
	var up := eye.basis.inverse() * Vector3.UP
	var room := INF
	var high := 0.0
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := part.mesh.get_aabb()
		for i in 8:
			var point := part.global_transform * box.get_endpoint(i)
			var seen := eye.affine_inverse() * point
			room = minf(room, (-seen.z * top - seen.y) / (up.y + top * up.z))
			high = maxf(high, point.y - node.global_position.y)
	return Vector2(maxf(room, 0.0), high)
