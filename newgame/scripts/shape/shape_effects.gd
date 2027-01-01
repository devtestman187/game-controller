## Shape Race's part of the loading screen's list (effects_ahead.gd).
extends RefCounted

const Entry := preload("res://scripts/effect_entry.gd")
const Crosses := preload("res://scripts/shape/shape_crosses.gd")
const ToyModel := preload("res://scripts/shape/models/toy_model.gd")


static func entries() -> Array[Entry]:
	return [Entry.new("carved toys", ToyModel.warm_up_node), Entry.new("wrong pieces", Crosses.warm_up_node)]
