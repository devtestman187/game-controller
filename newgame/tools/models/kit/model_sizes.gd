## A model's data with both its sizes, from the one builder a model has.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")


static func build(builder: GDScript) -> ModelData:
	var out: ModelData = builder.call("build")
	Mesher.small = true
	var little: ModelData = builder.call("build")
	Mesher.small = false
	out.light_arrays = little.arrays
	out.light_triangles = little.triangles
	return out
