## The foundation of a place nobody has taken yet, in the lobby: plain, pale and half see-through, with no name, toy
## or flag, so that the row is balanced and a child sees there is room.
extends RefCounted

const Sizes := preload("res://scripts/house/house_sizes.gd")

## Soft gray-white, half see-through; the lit top and the shaded sides show its shape.
const PALE := Color(0.93, 0.94, 0.96, 0.55)


static func node_name(index: int) -> String:
	return "Free%d" % index


## Its paint, see-through.
static func paint() -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = PALE
	out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	out.roughness = 1.0
	out.metallic_specular = 0.0
	return out


## Stands it at `spot` under `parent`, as wide as the foundation of a street of `houses`.
static func put(parent: Node3D, index: int, houses: int, spot: Vector3) -> void:
	var out := parent.get_node_or_null(node_name(index)) as MeshInstance3D
	if out == null:
		out = MeshInstance3D.new()
		out.name = node_name(index)
		out.mesh = BoxMesh.new()
		out.material_override = paint()
		parent.add_child(out)
	(out.mesh as BoxMesh).size = Vector3(Sizes.width(houses) + Sizes.BASE_MORE, Sizes.BASE_HIGH, Sizes.DEEP)
	out.position = spot + Vector3(0, Sizes.BASE_HIGH * 0.5, 0)
	out.set_meta(&"houses", houses)


static func stands(parent: Node3D, index: int, houses: int, spot: Vector3) -> bool:
	var out := parent.get_node_or_null(node_name(index)) as MeshInstance3D
	return out != null and out.get_meta(&"houses") == houses and is_equal_approx(out.position.x, spot.x)


static func drop(parent: Node3D, index: int) -> void:
	var out := parent.get_node_or_null(node_name(index))
	if out != null:
		parent.remove_child(out)
		out.free()
