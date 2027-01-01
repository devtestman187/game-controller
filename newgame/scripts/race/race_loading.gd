## Rally's part of the loading screen's list (effects_ahead.gd).
extends RefCounted

const Entry := preload("res://scripts/effect_entry.gd")
const Grounds := preload("res://scripts/race/race_grounds.gd")
const Models := preload("res://scripts/models.gd")
const PodiumLook := preload("res://scripts/race/race_podium_look.gd")
const PodiumWater := preload("res://scripts/race/race_podium_water.gd")
const Sparks := preload("res://scripts/race/race_sparks.gd")
const Vehicles := preload("res://scripts/vehicles/vehicle_meshes.gd")


static func entries() -> Array[Entry]:
	return [
		Entry.new("car discs", Grounds.warm_up_node),
		Entry.new("race sparks", Sparks.warm_up_node),
		Entry.new("lit vehicle parts", Vehicles.lit_sample),
		Entry.new("ending's show light", func() -> Node3D: return _painted_box(PodiumLook.show_paint(1.0))),
		Entry.new("ending's town", func() -> Node3D: return _painted_box(PodiumLook.town_paint())),
		Entry.new("ending's water", PodiumWater.new),
	]


# A box with colored corners, as what wears these paints.
static func _painted_box(paint: Material) -> Node3D:
	var made := Models.Mesher.new()
	made.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
	var out := MeshInstance3D.new()
	out.mesh = made.mesh(paint)
	return out
