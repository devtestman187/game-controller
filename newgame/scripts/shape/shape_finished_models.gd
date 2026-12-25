## The finished models, found by file name: a puzzle's model is data/shape/models/<puzzle id>.res, so that the puzzle
## file format stays as it is and no list has to be kept. A puzzle without one gets a plain version made from its own
## pieces.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")

const FOLDER := "res://data/shape/models/"
## A binary resource file starts with one of these, plain or compressed.
const SAVED_AS: Array[String] = ["RSRC", "RSCC"]


static func path_of(id: String, folder := FOLDER) -> String:
	return folder + id + ".res"


## The model's data, or null when there is no file or it is not a model's data. Safe on a worker thread.
static func load_data(id: String, folder := FOLDER) -> ModelData:
	var path := path_of(id, folder)
	# A file that is no saved resource at all would be an engine error to load.
	if not ResourceLoader.exists(path) or not SAVED_AS.has(FileAccess.get_file_as_bytes(path).slice(0, 4)
			.get_string_from_ascii()):
		return null
	return ResourceLoader.load(path) as ModelData


## The ids with no model of their own, in the order given.
static func missing(ids: Array[String], folder := FOLDER) -> Array[String]:
	return ids.filter(func(id: String) -> bool: return not ResourceLoader.exists(path_of(id, folder)))
