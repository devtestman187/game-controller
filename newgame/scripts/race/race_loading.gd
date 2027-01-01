## Rally's part of the loading screen's list (effects_ahead.gd).
extends RefCounted

const Entry := preload("res://scripts/effect_entry.gd")
const Grounds := preload("res://scripts/race/race_grounds.gd")
const Vehicles := preload("res://scripts/vehicles/vehicle_meshes.gd")


static func entries() -> Array[Entry]:
	return [Entry.new("car discs", Grounds.warm_up_node), Entry.new("lit vehicle parts", Vehicles.lit_sample)]
