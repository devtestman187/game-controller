## Test runner: godot --headless --path newgame --script res://tests/run.gd
## Runs every test_* function of tests/test_*.gd. After "--", --fixtures (or --fixtures=<folder>) runs the planted
## tests in tests/fixtures/ instead. --only=<prefixes> runs only the files whose name starts with one of the
## prefixes (comma-separated; a whole file name is one too); --skip=<prefixes> leaves those files out; both together
## apply --only first. A filter prints one FILTER line. After each file's tests one line "TIME <file> <whole ms>" says
## how long the file took. --limit-ms=<ms> replaces the run's time limit. --seed=<n> gives every party host another
## draw than the usual 1 and prints one SEED line, so that a party that fails with it can be run again.
## A test that says it could not look (Case.skip) is counted in one line "SKIPPED <n>", never as a pass.
## Exit code 0 only when at least one test ran and nothing failed.
extends SceneTree

## Real time, so that a test that holds the pictures up counts in full. Under the 120 s a run may take;
## tools/newgame-tests.sh makes its groups about half as long.
const LIMIT_MS := 115_000
const Case := preload("res://tests/case.gd")
const FileFilter := preload("res://tests/file_filter.gd")
const RunFolder := preload("res://tests/run_folder.gd")


## Collects engine and script errors, so a test that stops on an error cannot pass.
class Catcher extends Logger:
	var errors: PackedStringArray = []

	# The engine fixes this override's 8 values, over the limit of 5 parameters, so they are taken as one list:
	# function, file, line, code, rationale, editor_notify, error_type, script_backtraces.
	func _log_error(...what: Array) -> void:
		var error_type: int = what[6]
		if error_type != ERROR_TYPE_WARNING:
			var rationale: String = what[4]
			errors.append("%s:%d %s" % [what[1], what[2], rationale if rationale != "" else str(what[3])])


var _catcher := Catcher.new()
var _passed := 0
var _failed := 0
var _skipped := 0
var _limit_ms := LIMIT_MS
## What every party host draws with.
var _seed := 1
var _began_ms := Time.get_ticks_msec()
## The test that runs now, or the last one.
var _running := "no test"
var _stopped := false
var _root_size := Vector2i.ZERO


func _initialize() -> void:
	OS.add_logger(_catcher)
	_root_size = root.size
	node_added.connect(_on_node_added)
	process_frame.connect(_stop_when_late)
	_run.call_deferred()


## A party host draws its chance anew on every start, as players want it. In a run with the same seed the same party is
## the same every time, and so is the length of its races.
func _on_node_added(node: Node) -> void:
	if node is Case.NetHostPage:
		(node as Case.NetHostPage).rng.seed = _seed


## Asked in every picture, for a test that waits for ever, and after every test, for one that gave no picture.
func _stop_when_late() -> void:
	if _stopped or Time.get_ticks_msec() - _began_ms <= _limit_ms:
		return
	_stopped = true
	_failed += 1
	print("FAIL runner: over %d ms, in %s" % [_limit_ms, _running])
	_finish()


func _run() -> void:
	var dir := "res://tests"
	var only := ""
	var skip := ""
	for a in OS.get_cmdline_user_args():
		if a == "--fixtures":
			dir = "res://tests/fixtures"
		elif a.begins_with("--fixtures="):
			dir = "res://tests/fixtures/" + a.get_slice("=", 1)
		elif a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--skip="):
			skip = a.substr(7)
		elif a.begins_with("--limit-ms="):
			_limit_ms = a.get_slice("=", 1).to_int()
		elif a.begins_with("--seed="):
			_seed = a.get_slice("=", 1).to_int()
			print("SEED %d" % _seed)
	var parts: Array[String] = []
	if only != "":
		parts.append("only=" + only)
	if skip != "":
		parts.append("skip=" + skip)
	if not parts.is_empty():
		print("FILTER " + " ".join(parts))
	for f in FileFilter.test_files(DirAccess.get_files_at(dir), only, skip):
		await _time_file(dir.path_join(f))
		if _stopped:
			return
	_finish()


func _finish() -> void:
	var total := _passed + _failed
	if _skipped > 0:
		print("SKIPPED %d" % _skipped)
	if total == 0:
		print("RESULT: FAIL 0 of 0")
	elif _failed > 0:
		print("RESULT: FAIL %d of %d" % [_failed, total])
	else:
		print("RESULT: PASS %d" % _passed)
	OS.remove_logger(_catcher)
	RunFolder.remove(RunFolder.path)
	quit(0 if _failed == 0 and total > 0 else 1)


func _time_file(path: String) -> void:
	var started_ms := Time.get_ticks_msec()
	await _run_file(path)
	print("TIME %s %d" % [path.get_file(), Time.get_ticks_msec() - started_ms])


func _run_file(path: String) -> void:
	var file := path.get_file()
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_report(file, ["script failed to load"])
		return
	var names: Array[String] = []
	for m: Dictionary in script.get_script_method_list():
		if str(m.name).begins_with("test_"):
			names.append(m.name)
	if names.is_empty():
		_report(file, ["no tests in file"])
		return
	for n in names:
		_running = "%s %s" % [file, n]
		await _run_test(script, n)
		_stop_when_late()
		if _stopped:
			return


func _run_test(script: GDScript, test: String) -> void:
	var case: Case = script.new()
	case.tree = self
	_catcher.errors.clear()
	await case.call(test)
	case.unmount()
	_put_back()
	# What the test mounted is freed at the end of this picture, and an error in that is this test's own.
	process_frame.disconnect(_stop_when_late)
	await process_frame
	process_frame.connect(_stop_when_late)
	var faults: Array = case.failures.duplicate()
	faults.append_array(_catcher.errors)
	if case.checks == 0 and case.not_looked.is_empty():
		faults.append("no checks ran")
	if faults.is_empty() and not case.not_looked.is_empty():
		_skipped += 1
		print("SKIP %s: %s" % [_running, "; ".join(case.not_looked)])
	else:
		_report(_running, faults)


## What a test changed of the engine's own state is not the next one's.
func _put_back() -> void:
	root.size = _root_size
	Engine.time_scale = 1.0
	InputMap.load_from_project_settings()


func _report(name: String, faults: Array) -> void:
	if faults.is_empty():
		_passed += 1
		print("PASS ", name)
	else:
		_failed += 1
		print("FAIL ", name, ": ", "; ".join(PackedStringArray(faults)))
