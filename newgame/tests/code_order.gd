## The coding rule about the direction of imports: which folders of scripts/ may use which, and that the game uses no
## trial. Every check takes texts without comments (code_text.gd), by path, and gives "<path> -> <path>".
extends RefCounted

const Reach := preload("res://tests/code_reach.gd")
const SCRIPTS := "res://scripts/"
## The folders that stand in an order, a folder before the one that holds it. A script uses its own folder and those
## with a lower number; race and shape stand side by side. The other folders are for all.
const ORDER: Dictionary[String, int] = {"party/screens/": 4, "party/": 3, "join/": 2, "race/": 1, "shape/": 1, "rally/": 0}
## Trials by name, next to everything with "trial" in its path or "speed_" before its name.
const TRIALS: Array[String] = ["speed.gd", "race/race_scene.gd", "join/host_rally.gd"]
## The game's own material kit, whatever its name says.
const NO_TRIAL := "speed_kit.gd"


## Scripts that use a folder they may not.
static func against_the_order(code: Dictionary[String, String]) -> Array[String]:
	return _uses(code, func(from: String, to: String) -> bool:
		var own := _folder(from)
		var used := _folder(to)
		return own != "" and used != "" and own != used and ORDER[used] >= ORDER[own])


## Scripts of the game that use a trial's or a speed test's.
static func using_trials(code: Dictionary[String, String]) -> Array[String]:
	return _uses(code, func(from: String, to: String) -> bool: return _is_trial(to) and not _is_trial(from))


## Every script and each one it names of which `wrong`, asked with both, is true.
static func _uses(code: Dictionary[String, String], wrong: Callable) -> Array[String]:
	var out: Array[String] = []
	for path in code:
		for used in Reach.paths_in(code[path]):
			var line := "%s -> %s" % [path, used]
			if used.begins_with(SCRIPTS) and wrong.call(path, used) and not out.has(line):
				out.append(line)
	return out


static func _folder(path: String) -> String:
	for folder in ORDER:
		if path.begins_with(SCRIPTS + folder):
			return folder
	return ""


static func _is_trial(path: String) -> bool:
	var short := path.trim_prefix(SCRIPTS)
	return TRIALS.has(short) or short.contains("trial") or (short.begins_with("speed_") and short != NO_TRIAL)
