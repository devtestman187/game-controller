## One recorded Dart race (tests/traces/*.json), for the replays of the GDScript rules. The format is described at the
## top of packages/rally_game/test/rally_trace_support.dart.
extends RefCounted

const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const DIRECTORY := "res://tests/traces"
## One input character per step and seat.
const INPUT_CHARS: Dictionary[String, int] = {"L": Steer.Kind.LEFT, "-": Steer.Kind.NONE, "R": Steer.Kind.RIGHT}

var name: String
var _data: Dictionary


## The file names of every recorded race, sorted.
static func names() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(DIRECTORY):
		if file.ends_with(".json"):
			out.append(file)
	out.sort()
	return out


func _init(file: String) -> void:
	name = file
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY.path_join(file)))
	_data = parsed


func setting(key: String) -> Variant:
	var settings: Dictionary = _data["settings"]
	return settings[key]


func track_id() -> String:
	var track: Dictionary = _data["track"]
	return track["id"]


func track_length() -> float:
	var track: Dictionary = _data["track"]
	return track["length"]


## Where each item sits, in track item order.
func item_positions() -> Array[RallyVec]:
	var track: Dictionary = _data["track"]
	var items: Array = track["items"]
	var out: Array[RallyVec] = []
	for item: Array in items:
		var x: float = item[0]
		var y: float = item[1]
		out.append(RallyVec.new(x, y))
	return out


func seats() -> Array:
	return setting("cars")


## The steer passed to step `step` (1 is the first) for that seat.
func steer(seat: String, step: int) -> int:
	var inputs: Dictionary = _data["inputs"]
	var line: String = inputs[seat]
	return INPUT_CHARS.get(line[step - 1], -1)


func steps() -> int:
	var count: float = _data["steps"]
	return int(count)


## Seconds per step.
func dt() -> float:
	return _data["dt"]


## Every [step, seat, name] of the race's events.
func events() -> Array:
	return _data["events"]


## The seed the Dart race drew from.
func recorded_seed() -> int:
	var value: float = _data["seed"]
	return int(value)


## The tick that seat finished on, or -1 when it never finished.
func finish_tick(seat: String) -> int:
	var ticks: Dictionary = _data["finishTicks"]
	var tick: float = ticks.get(seat, -1.0)
	return int(tick)


## The names of one car's events in one step, in order.
func events_of(seat: String, step: int) -> Array[String]:
	var out: Array[String] = []
	for event: Array in events():
		if event[1] == seat and roundi(event[0]) == step:
			out.append(event[2])
	return out


## Every [step, seat, name] the recorder worked out from the states.
func marks() -> Array:
	return _data["marks"]


## The names of one car's marks in one step that are among `kinds`, in order.
func marks_of(seat: String, step: int, kinds: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for mark: Array in marks():
		if mark[1] == seat and roundi(mark[0]) == step and kinds.has(mark[2]):
			out.append(mark[2])
	return out


## Every draw from the race's random generator, in order.
func draws() -> Array:
	return _data["rng"]


## When the rabbit's first crossing began, in seconds.
func rabbit_first_start() -> float:
	return _data["rabbitFirstStart"]


## The step before which that seat's phone drops; past the last step when it never does.
func dropped_at(seat: String) -> int:
	for drop: Array in _data["drops"]:
		if drop[1] == seat:
			return roundi(drop[0])
	return steps() + 1


## The recorded states, each {step, phase, cars, ...}.
func states() -> Array:
	return _data["states"]


## The index of a named column in a car row.
func column(field: String) -> int:
	var fields: Array = _data["carFields"]
	return fields.find(field)
