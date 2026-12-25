## A finished model that cannot be used: the ending falls back to the plain one, and says why once, with the puzzle's id.
## A puzzle with no model file stays quiet. The warnings are caught with a logger, which the run itself ignores.
extends "res://tests/reveal_case.gd"

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const ModelJob := preload("res://scripts/shape/shape_model_job.gd")
const Builder := preload("res://tools/models/windmill.gd")


## Keeps the warnings the engine prints while it is added to the logger.
class Warnings extends Logger:
	var texts: PackedStringArray = []

	# The engine fixes this override's 8 values, so they are taken as one list (see tests/run.gd, Catcher).
	func _log_error(...what: Array) -> void:
		var error_type: int = what[6]
		if error_type == ERROR_TYPE_WARNING:
			var rationale: String = what[4]
			texts.append(rationale if rationale != "" else str(what[3]))


## This run's folder for the test's own files, made if need be; it ends with a slash.
func _folder() -> String:
	DirAccess.make_dir_recursive_absolute(RunFolder.path)
	return RunFolder.path + "/"


## Writes a file of the given bytes as the puzzle's model file, and returns the folder it is in.
func _write(id: String, bytes: PackedByteArray) -> String:
	var folder := _folder()
	var file := FileAccess.open(Models.path_of(id, folder), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	return folder


func _listen() -> Warnings:
	var out := Warnings.new()
	OS.add_logger(out)
	return out


## Stops the listening and tells what was heard: the one warning, or how many there were.
func _heard(heard: Warnings) -> String:
	OS.remove_logger(heard)
	if heard.texts.is_empty():
		return "no warning"
	if heard.texts.size() > 1:
		return "%d warnings" % heard.texts.size()
	return heard.texts[0]


func test_a_broken_file_warns_once_with_its_reason() -> void:
	var job := ModelJob.new()
	job.folder = _write("junk", "not a resource".to_utf8_buffer())
	var heard := _listen()
	job.start("junk")
	job.join()
	eq(job.data_for_reveal(), null, "data")
	eq(_heard(heard), "shape model junk: the file has a bad header", "warning")


func test_a_file_of_another_resource_type_warns_once_with_its_reason() -> void:
	var folder := _folder()
	eq(ResourceSaver.save(Resource.new(), Models.path_of("other", folder)), OK, "saved")
	var job := ModelJob.new()
	job.folder = folder
	var heard := _listen()
	job.start("other")
	job.join()
	eq(job.data_for_reveal(), null, "data")
	eq(_heard(heard), "shape model other: the file is not a ModelData", "warning")


func test_a_model_not_loaded_when_the_reveal_asks_warns_once() -> void:
	var gate := Semaphore.new()
	var job := ModelJob.new()
	job.folder = _write("slow", "RSRC".to_utf8_buffer())
	job.loader = func() -> ModelData:
		gate.wait()
		return null
	var heard := _listen()
	job.start("slow")
	eq(job.data_for_reveal(), null, "data while the task is at work")
	gate.post()
	job.join()
	eq(_heard(heard), "shape model slow: not loaded in time for the reveal", "warning")


func test_a_puzzle_with_no_model_file_stays_quiet() -> void:
	var gate := Semaphore.new()
	var waiting := ModelJob.new()
	waiting.folder = _folder()
	waiting.loader = func() -> ModelData:
		gate.wait()
		return null
	var done := ModelJob.new()
	done.folder = _folder()
	var heard := _listen()
	waiting.start("none")
	eq(waiting.data_for_reveal(), null, "data while the task is at work")
	gate.post()
	waiting.join()
	done.start("none")
	done.join()
	eq(done.data_for_reveal(), null, "data once done")
	eq(_heard(heard), "no warning", "warning")


func test_a_model_without_a_part_for_a_piece_warns_and_leaves_the_plain_ending() -> void:
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle), false)
	var short := Builder.build()
	short.parts[short.parts.find("door")] = "chimney"
	var heard := _listen()
	reveal.add_model(short)
	eq(reveal.model, null, "no model")
	eq(_heard(heard), "shape model windmill: it does not fit the puzzle (a piece has no part)", "warning")


func test_a_file_that_warned_at_the_load_does_not_warn_again_at_the_reveal() -> void:
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle), false)
	var job := ModelJob.new()
	job.folder = _write("windmill", "not a resource".to_utf8_buffer())
	var heard := _listen()
	job.start("windmill")
	job.join()
	reveal.add_model(job.data_for_reveal())
	eq(_heard(heard), "shape model windmill: the file has a bad header", "one warning in all")
