## Everything that must have been drawn once before the game plays it, for the loading screen (loading_screen.gd): a
## shader is made at its first draw, which stops the picture. A game adds its effects by adding its entries here.
extends RefCounted

const Entry := preload("res://scripts/effect_entry.gd")
const HouseEffects := preload("res://scripts/house/house_effects.gd")
const ShapeEffects := preload("res://scripts/shape/shape_effects.gd")
const RaceEffects := preload("res://scripts/race/race_loading.gd")

## The materials drawn, held for the run: a shader goes with its last material.
static var kept: Array[Material] = []


static func entries() -> Array[Entry]:
	return HouseEffects.entries() + ShapeEffects.entries() + RaceEffects.entries()


## The light and camera the entries' pieces are drawn under.
static func stage() -> Node3D:
	return HouseEffects.stage()


## Holds what `piece` and the nodes under it are drawn with.
static func keep(piece: Node) -> void:
	var all := piece.find_children("*", "GeometryInstance3D", true, false)
	all.append(piece)
	for found: Node in all:
		var drawn := found as GeometryInstance3D
		if drawn == null:
			continue
		if drawn.material_override != null:
			_hold(drawn.material_override)
			continue
		var mesh: Mesh = null
		if drawn is MeshInstance3D:
			mesh = (drawn as MeshInstance3D).mesh
		elif drawn is MultiMeshInstance3D:
			mesh = (drawn as MultiMeshInstance3D).multimesh.mesh
		for i in (0 if mesh == null else mesh.get_surface_count()):
			_hold(mesh.surface_get_material(i))


static func _hold(material: Material) -> void:
	if material != null and not kept.has(material):
		kept.append(material)
