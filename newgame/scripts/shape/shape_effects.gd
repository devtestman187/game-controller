## Shape Race's part of the loading screen's list (effects_ahead.gd).
extends RefCounted

const Entry := preload("res://scripts/effect_entry.gd")
const ToyModel := preload("res://scripts/shape/models/toy_model.gd")
const WrongLook := preload("res://scripts/shape/shape_wrong_look.gd")


static func entries() -> Array[Entry]:
	return [Entry.new("carved toys", ToyModel.warm_up_node), Entry.new("a wrong piece", WrongLook.warm_up_node)]
