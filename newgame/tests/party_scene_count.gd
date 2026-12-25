## What stands in the whole tree right now: nodes, and the different meshes, materials and textures they draw with.
## Read from the nodes themselves, as headless has a dummy renderer whose own memory figures stay 0.
## What grows by design is counted apart, by its exact name, so that a second one (which Godot renames) is not:
## a lot's rewards ("Reward*" on a "Lot*"), its "+N" sign ("More*" in "Signs") and the champions' paved square
## ("Square" in "Built", made at a party's first end and then only hidden: town_pieces).
extends RefCounted

var nodes := 0
var meshes: Dictionary[int, bool] = {}
var materials: Dictionary[int, bool] = {}
var textures: Dictionary[int, bool] = {}
## Rewards standing on each lot, by the lot holder's instance id.
var rewards: Dictionary[int, int] = {}
var reward_meshes: Dictionary[int, bool] = {}
var more_signs := 0
var more_nodes := 0


func take(root: Node) -> void:
	_walk(root, false)


func _walk(node: Node, on_reward: bool) -> void:
	var under := String(node.get_parent().name) if node.get_parent() != null else ""
	var called := String(node.name)
	if called == "Square" and under == "Built":
		return
	if called.begins_with("More") and under == "Signs":
		more_signs += 1
		more_nodes += 1 + node.find_children("*", "", true, false).size()
		return
	if not on_reward and under.begins_with("Lot") and called.begins_with("Reward"):
		on_reward = true
		var lot := node.get_parent().get_instance_id()
		rewards[lot] = rewards.get(lot, 0) + 1
	if not on_reward:
		nodes += 1
	_take_from(node, on_reward)
	for child in node.get_children(true):
		_walk(child, on_reward)


func _take_from(node: Node, on_reward: bool) -> void:
	var into := reward_meshes if on_reward else meshes
	var drawn: Mesh = null
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		drawn = instance.mesh
		for i in instance.get_surface_override_material_count():
			_take_material(instance.get_surface_override_material(i))
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		drawn = (node as MultiMeshInstance3D).multimesh.mesh
	if drawn != null:
		into[drawn.get_instance_id()] = true
		for i in drawn.get_surface_count():
			_take_material(drawn.surface_get_material(i))
	if node is GeometryInstance3D:
		_take_material((node as GeometryInstance3D).material_override)
		_take_material((node as GeometryInstance3D).material_overlay)
	if node is CanvasItem:
		_take_material((node as CanvasItem).material)
	_take_textures(node)


func _take_material(material: Material) -> void:
	if material == null or materials.has(material.get_instance_id()):
		return
	materials[material.get_instance_id()] = true
	_take_textures(material)


## Every texture one of the object's own properties holds.
func _take_textures(of_what: Object) -> void:
	for property in of_what.get_property_list():
		if property["type"] != TYPE_OBJECT:
			continue
		var value: Variant = of_what.get(str(property["name"]))
		if value is Texture:
			var texture: Texture = value
			textures[texture.get_instance_id()] = true
