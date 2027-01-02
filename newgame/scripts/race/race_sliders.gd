## The race's settings as rows, and their choices read from and written to the race's file.
extends RefCounted

const SliderRow := preload("res://scripts/race/race_slider.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")

## How far one press moves each slider.
const CAR_SPEED_STEP := 0.25
const BUMP_STEP := 0.25
const CAR_SIZE_STEP := 0.1
const JUMP_STEP_TILES := 0.25
const STRENGTH_STEP := 0.25
const TILT_STEP_DEG := 5.0
## Float slack, so that a value written at the very end of a range is inside it.
const RANGE_SLACK := 1e-6


## Every setting, saved and on the panel, in order: the left column of five, then the right of five.
static func every() -> Array[SliderRow]:
	var speeds := _steps(Options.CAR_SPEED_MIN, Options.CAR_SPEED_MAX, CAR_SPEED_STEP)
	var bumps := _steps(Options.BUMP_STRENGTH_MIN, Options.BUMP_STRENGTH_MAX, BUMP_STEP)
	var sizes := _steps(Options.CAR_SIZE_MIN, Options.CAR_SIZE_MAX, CAR_SIZE_STEP)
	var jumps := _steps(Rules.JUMP_TILES_MIN, Rules.JUMP_TILES_MAX, JUMP_STEP_TILES)
	var strengths := _steps(0.0, 1.0, STRENGTH_STEP)
	var helps := PackedFloat64Array([SteeringHelp.Help.OFF, SteeringHelp.Help.LIGHT, SteeringHelp.Help.STRONG])
	return [
		SliderRow.new("car_speed", "Car speed", speeds, _texts(speeds, _plain)),
		SliderRow.new("bump_strength", "Bump strength", bumps, _texts(bumps, _plain)),
		SliderRow.new("car_size", "Car size", sizes, _texts(sizes, _percent)),
		SliderRow.new("jump_tiles", "Jump length", jumps, _texts(jumps, _tiles)),
		SliderRow.new("driver_strength", "Other drivers", strengths, _texts(strengths, _percent)),
		SliderRow.new("help", "Steering help", helps, PackedStringArray(["Off", "Light", "Strong"])),
		_laps_row(),
		_camera_row(),
		_tilt_row(),
		_drift_row(),
	]


## The saved choices. A missing or bad file, and any value that is not a number in its range, mean the default, each
## on its own.
static func load_from(file: RaceFile) -> Options:
	var options := Options.new()
	var json := JSON.new()
	if json.parse(file.read()) != OK or not json.data is Dictionary:
		return options
	var found: Dictionary = json.data
	for row in every():
		# JSON numbers are floats.
		if not found.get(row.key) is float:
			continue
		var value: float = found[row.key]
		if not _counts(row, value):
			continue
		options.set(row.key, value)
		row.put(options, row.index_in(options))
	return options


static func save(options: Options, file: RaceFile) -> void:
	var out: Dictionary[String, float] = {}
	for row in every():
		out[row.key] = row.values[row.index_in(options)]
	file.write(JSON.stringify(out))


static func _counts(row: SliderRow, value: float) -> bool:
	if not row.picks_only:
		return value >= row.values[0] - RANGE_SLACK and value <= row.values[row.values.size() - 1] + RANGE_SLACK
	for step in row.values:
		if absf(value - step) < RANGE_SLACK:
			return true
	return false


# The Host page's "Laps" button saves the same value.
static func _laps_row() -> SliderRow:
	var laps := PackedFloat64Array(Options.LAP_CHOICES)
	var row := SliderRow.new("laps", "Laps", laps, _texts(laps, _plain))
	row.picks_only = true
	return row


static func _camera_row() -> SliderRow:
	var views := PackedFloat64Array([CameraAbove.View.NEAR, CameraAbove.View.FAR, CameraAbove.View.BEHIND])
	var row := SliderRow.new("camera_view", "Camera", views, PackedStringArray(["Near", "Far", "Behind"]))
	row.picks_only = true
	return row


static func _drift_row() -> SliderRow:
	var row := SliderRow.new("drift", "Drift", PackedFloat64Array([0, 1]), PackedStringArray(["Old", "New"]))
	row.picks_only = true
	return row


static func _tilt_row() -> SliderRow:
	var tilts := _steps(CameraAbove.TILT_LEAST_DEG, CameraAbove.TILT_MOST_DEG, TILT_STEP_DEG)
	return SliderRow.new("camera_tilt_deg", "Camera tilt", tilts, _texts(tilts, _degrees))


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


static func _degrees(value: float) -> String:
	return "%d°" % roundi(value)


static func _tiles(value: float) -> String:
	return _plain(value) + (" tile" if value <= 1.0 else " tiles")
