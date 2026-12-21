## Test runner: godot --headless --path newgame --script res://tests/run.gd
## Runs every test_* function of tests/test_*.gd. After "--", --fixtures (or --fixtures=<folder>) runs the planted
## tests in tests/fixtures/ instead. Exit code 0 only when at least one test ran and nothing failed.
extends SceneTree

const LIMIT_SECONDS := 100.0
const Case := preload("res://tests/case.gd")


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


func _initialize() -> void:
	OS.add_logger(_catcher)
	create_timer(LIMIT_SECONDS).timeout.connect(_on_limit)
	_run.call_deferred()


func _on_limit() -> void:
	print("FAIL runner: over %d s" % int(LIMIT_SECONDS))
	print("RESULT: FAIL %d of %d" % [_failed + 1, _passed + _failed + 1])
	quit(1)


func _run() -> void:
	var dir := "res://tests"
	for a in OS.get_cmdline_user_args():
		if a == "--fixtures":
			dir = "res://tests/fixtures"
		elif a.begins_with("--fixtures="):
			dir = "res://tests/fixtures/" + a.get_slice("=", 1)
	var files: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()
	for f in files:
		await _run_file(dir.path_join(f))
	var total := _passed + _failed
	if total == 0:
		print("RESULT: FAIL 0 of 0")
	elif _failed > 0:
		print("RESULT: FAIL %d of %d" % [_failed, total])
	else:
		print("RESULT: PASS %d" % _passed)
	OS.remove_logger(_catcher)
	quit(0 if _failed == 0 and total > 0 else 1)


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
		var case: Case = script.new()
		case.tree = self
		_catcher.errors.clear()
		await case.call(n)
		var faults: Array = case.failures.duplicate()
		faults.append_array(_catcher.errors)
		if case.checks == 0:
			faults.append("no checks ran")
		case.unmount()
		_report("%s %s" % [file, n], faults)


func _report(name: String, faults: Array) -> void:
	if faults.is_empty():
		_passed += 1
		print("PASS ", name)
	else:
		_failed += 1
		print("FAIL ", name, ": ", "; ".join(PackedStringArray(faults)))
