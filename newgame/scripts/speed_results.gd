## The last results, newest first: the speed runs', and the searches' for a host.
extends RefCounted

const ResultsFile := preload("res://scripts/results_file.gd")
const SpeedResult := preload("res://scripts/speed_result.gd")
## Of each kind, speed runs and searches, so that neither pushes the other out. Enough to compare the two speed tests
## with a toggle on and off, and few enough to step through.
const KEPT := 4

var _file: ResultsFile


func _init(file: ResultsFile = null) -> void:
	_file = file if file != null else ResultsFile.new()


## A broken file gives none, and an entry with a value of the wrong kind is left out.
func list() -> Array[SpeedResult]:
	var out: Array[SpeedResult] = []
	var json := JSON.new()
	if json.parse(_file.read()) != OK or not json.data is Array:
		return out
	var entries: Array = json.data
	for data: Variant in entries:
		var found := _result(data)
		if found != null:
			out.append(found)
	return _newest(out)


func add(result: SpeedResult) -> void:
	var all := list()
	all.push_front(result)
	var data: Array[Dictionary] = []
	for r in _newest(all):
		data.append({"title": r.title, "smoother_motion": r.smoother_motion,
			"super_resolution": r.super_resolution, "search": r.search, "at": r.at, "rows": r.rows})
	_file.write(JSON.stringify(data))


## The first KEPT of each kind, in their order.
static func _newest(all: Array[SpeedResult]) -> Array[SpeedResult]:
	var out: Array[SpeedResult] = []
	var count: Dictionary[bool, int] = {}
	for r in all:
		count[r.search] = count.get(r.search, 0) + 1
		if count[r.search] <= KEPT:
			out.append(r)
	return out


## null when the data is not a whole result. A file from before searches were kept has no "search".
static func _result(data: Variant) -> SpeedResult:
	if not data is Dictionary:
		return null
	var found: Dictionary = data
	if not (found.get("title") is String and found.get("at") is String and found.get("smoother_motion") is bool
			and found.get("super_resolution") is bool and found.get("search", false) is bool
			and found.get("rows") is Array):
		return null
	var result := SpeedResult.new()
	result.title = found.title
	result.at = found.at
	result.smoother_motion = found.smoother_motion
	result.super_resolution = found.super_resolution
	result.search = found.get("search", false)
	var rows: Array = found.rows
	for row: Variant in rows:
		if not row is String:
			return null
		var text: String = row
		result.rows.append(text)
	return result
