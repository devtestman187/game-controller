## The five sliders, and their choices read from and written to the race's file.
extends RefCounted

const SliderRow := preload("res://scripts/race/race_slider.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")

## How far one press moves each slider.
const CAR_SPEED_STEP := 0.25
const CAR_SIZE_STEP := 0.1
const JUMP_STEP_TILES := 0.25
const STRENGTH_STEP := 0.25
## Float slack, so that a value written at the very end of a range is inside it.
const RANGE_SLACK := 1e-6
## The laps' name in the saved file.
const LAPS_KEY := "laps"


## The rows in the order they show. The words are placeholders: the owner picks them.
static func all() -> Array[SliderRow]:
	var speeds := _steps(Options.CAR_SPEED_MIN, Options.CAR_SPEED_MAX, CAR_SPEED_STEP)
	var sizes := _steps(Options.CAR_SIZE_MIN, Options.CAR_SIZE_MAX, CAR_SIZE_STEP)
	var jumps := _steps(Rules.JUMP_TILES_MIN, Rules.JUMP_TILES_MAX, JUMP_STEP_TILES)
	var strengths := _steps(0.0, 1.0, STRENGTH_STEP)
	var helps := PackedFloat64Array([SteeringHelp.Help.OFF, SteeringHelp.Help.LIGHT, SteeringHelp.Help.STRONG])
	return [
		SliderRow.new("car_speed", "Car speed", speeds, _texts(speeds, _plain)),
		SliderRow.new("car_size", "Car size", sizes, _texts(sizes, _percent)),
		SliderRow.new("jump_tiles", "Jump length", jumps, _texts(jumps, _tiles)),
		SliderRow.new("driver_strength", "Other drivers", strengths, _texts(strengths, _percent)),
		SliderRow.new("help", "Steering help", helps, PackedStringArray(["Off", "Light", "Strong"])),
	]


## The saved choices. A missing or bad file, and any value that is not a number in its range, mean the default.
static func load_from(file: RaceFile) -> Options:
	var options := Options.new()
	var json := JSON.new()
	if json.parse(file.read()) != OK or not json.data is Dictionary:
		return options
	var found: Dictionary = json.data
	for row in all():
		# JSON numbers are floats.
		if not found.get(row.key) is float:
			continue
		var value: float = found[row.key]
		if value < row.values[0] - RANGE_SLACK or value > row.values[row.values.size() - 1] + RANGE_SLACK:
			continue
		options.set(row.key, value)
		row.put(options, row.index_in(options))
	_load_laps(found, options)
	return options


static func save(options: Options, file: RaceFile) -> void:
	var out: Dictionary[String, float] = {}
	for row in all():
		out[row.key] = row.values[row.index_in(options)]
	out[LAPS_KEY] = options.laps
	file.write(JSON.stringify(out))


# The laps have no slider: the Host page sets them. Only one of its choices counts.
static func _load_laps(found: Dictionary, options: Options) -> void:
	# JSON numbers are floats.
	if not found.get(LAPS_KEY) is float:
		return
	var value: float = found[LAPS_KEY]
	for laps in Options.LAP_CHOICES:
		if absf(value - laps) < RANGE_SLACK:
			options.laps = laps


static func _steps(from: float, to: float, by: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for i in roundi((to - from) / by) + 1:
		# Rounded to hundredths, so that 0.7 is the number 0.7 and not a sum just beside it.
		out.append(roundf((from + by * i) * 100.0) / 100.0)
	return out


static func _texts(values: PackedFloat64Array, words: Callable) -> PackedStringArray:
	var out := PackedStringArray()
	for value in values:
		out.append(words.call(value))
	return out


# No zeros at the end: 1, 1.25, 1.5.
static func _plain(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")


static func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


static func _tiles(value: float) -> String:
	return _plain(value) + (" tile" if value <= 1.0 else " tiles")
