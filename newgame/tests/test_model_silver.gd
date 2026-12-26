## The silver parts of the finished models are a silver, not a blue-gray: no corner of the saved data is painted in one
## of the old blue-grays, and the new silver is there, in every size of the model.
extends "res://tests/case.gd"

const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")

## A corner's color is kept in 8 bits a channel.
const CHANNEL := 0.006
## For each model: what read blue-gray, and the silver that stands there now (the steps, the window's frame and bolts,
## the main sail, and the wire the sun hangs on).
const SILVERS: Array = [
	["tower", "#A9B9C8", "#C4C6C8"],
	["rocket", "#D7E4EF", "#E5E6E8"],
	["boat", "#CDE0F2", "#E3E3E4"],
	["house", "#8FA9C0", "#B0B2B4"],
	["lighthouse", "#8FA9C0", "#B0B2B4"],
	["tree", "#8FA9C0", "#B0B2B4"],
	["windmill", "#8FA9C0", "#B0B2B4"],
]


func _corners(colors: PackedColorArray, hex: String) -> int:
	var want := Color(hex)
	var out := 0
	for color in colors:
		if absf(color.r - want.r) < CHANNEL and absf(color.g - want.g) < CHANNEL and absf(color.b - want.b) < CHANNEL:
			out += 1
	return out


func test_silver_parts_are_not_painted_blue_gray() -> void:
	for row: Array in SILVERS:
		var id: String = row[0]
		var data := FinishedModels.load_data(id) as ModelData
		check(data != null, id + " has its data")
		if data == null:
			continue
		var sizes := {"full": data.arrays, "light": data.light_arrays, "tiny": data.tiny_arrays}
		for size: String in sizes:
			var arrays: Array = sizes[size]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			eq(_corners(colors, row[1]), 0, "%s %s: corners still blue-gray" % [id, size])
			# The tiny size may leave a thin part out.
			if size != "tiny":
				check(_corners(colors, row[2]) > 0, "%s %s: no corner in the new silver" % [id, size])
