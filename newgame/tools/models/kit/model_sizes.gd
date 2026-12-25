## A model's data with all its sizes, from the one builder a model has.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const PrizeCut := preload("res://tools/models/kit/prize_cut.gd")


static func build(builder: GDScript) -> ModelData:
	var out: ModelData = builder.call("build")
	Mesher.small = true
	var little: ModelData = builder.call("build")
	Mesher.tiny = true
	var least: ModelData = builder.call("build")
	Mesher.tiny = false
	Mesher.small = false
	out.light_arrays = little.arrays
	out.light_triangles = little.triangles
	out.tiny_arrays = PrizeCut.new(least).cut(ModelData.MAX_TINY_TRIANGLES)
	var corners: PackedInt32Array = out.tiny_arrays[Mesh.ARRAY_INDEX]
	out.tiny_triangles = int(corners.size() / 3.0)
	return out
