## This process's own folder for the files its tests write: two runs in one project at once must not read or delete
## each other's saved party, choices or settings. The runner removes it at the end.
## It loads no other script, so it works even when one that every test needs has a mistake in it.
extends RefCounted

const RUNS := "res://build/probe/run_"

static var path: String = RUNS + str(OS.get_process_id())


## Only a run's own folder, or one inside it, may be emptied. An empty name would mean the folder the engine was
## started in: the whole project.
static func may_remove(folder: String) -> bool:
	var rest := folder.trim_prefix(RUNS)
	return folder.begins_with(RUNS) and rest.get_slice("/", 0).is_valid_int() and not folder.contains("..")


static func remove(folder: String) -> void:
	if not may_remove(folder):
		push_error("not a test run's folder, so nothing is removed: '%s'" % folder)
		return
	if not DirAccess.dir_exists_absolute(folder):
		return
	for inner in DirAccess.get_directories_at(folder):
		remove(folder.path_join(inner))
	for file_name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file_name))
	DirAccess.remove_absolute(folder)
