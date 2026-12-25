## The runner empties only its own folder: with an empty name it once emptied the whole project.
extends "res://tests/case.gd"


func test_only_a_runs_own_folder_may_be_removed() -> void:
	var wanted: Dictionary[String, bool] = {
		RunFolder.path: true, RunFolder.path.path_join("inner"): true, "res://build/probe/run_12": true,
		"": false, ".": false, "/": false, "res://": false, "res://tests": false, "res://build/probe": false,
		"res://build/probe/": false, "res://build/probe/run_": false, "res://build/probe/run_x": false,
		"res://build/probe/run_12/../..": false, "user://": false, "build/probe/run_12": false,
	}
	for folder: String in wanted:
		eq(RunFolder.may_remove(folder), wanted[folder], "may '%s' be removed" % folder)


func test_removing_a_folder_takes_all_that_is_in_it() -> void:
	var folder := RunFolder.path.path_join("emptied")
	DirAccess.make_dir_recursive_absolute(folder.path_join("deep"))
	FileAccess.open(folder.path_join("deep/a.txt"), FileAccess.WRITE).close()
	RunFolder.remove(folder)
	check(not DirAccess.dir_exists_absolute(folder), "the folder is gone")
	check(DirAccess.dir_exists_absolute(RunFolder.path), "the run's own folder stays")
