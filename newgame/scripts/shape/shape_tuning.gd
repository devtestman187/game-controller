## The values the sliders set, for one round: they start at today's numbers in shape_constants. The puzzle checker
## never reads them; it keeps the fixed limits, so no slider changes which puzzle is valid.
extends RefCounted

const Constants := preload("res://scripts/shape/shape_constants.gd")
const Knob := preload("res://scripts/shape/shape_knob.gd")
const Same := preload("res://scripts/shape/shape_tuning.gd")

## Each slider's ends and step, as the numbers shown (low, high, step), and why the ends are there.
## Stick: half to twice today's 48, so crossing the 160 units takes 6.7 s down to 1.7 s.
const STICK_ENDS_PER_S := Vector3(24, 96, 4)
## Grab: from half today's reach (the pointer must be nearly on the piece) to where a grab starts to pick neighbors.
const GRAB_ENDS_PCT := Vector3(50, 250, 25)
## Distance: a tenth of the piece's width is still possible with a stick; past half of it the drop is luck.
const DISTANCE_ENDS_PCT := Vector3(10, 50, 5)
## Angle: below 5 degrees a turn button can step past; past 45 a square fits at any angle.
const ANGLE_ENDS_DEG := Vector3(5, 45, 5)
## Clock: long enough that the last 15 s warning is not most of it, up to ten minutes for a first try.
const CLOCK_ENDS_S := Vector3(30, 600, 30)
## Stick size: the ring is see-through and takes no room, so it may grow to 250%, past the 92 pt radius of today's
## app on a big phone (100% is 41 pt there).
const SIZE_ENDS_PCT := Vector3(100, 250, 10)
## A new player's size, as a share of 100%: 82 pt there, near what today's app gives.
const DEFAULT_SIZE := 2.0
const PERCENT := 0.01
const FLOATING_KEY := "floating_stick"

var stick_size: float = DEFAULT_SIZE
## The one value that is a switch, not a slider.
var floating_stick: bool = true

var stick_speed_per_s: float = Constants.POINTER_SPEED_PER_S
var grab_range: float = Constants.PICKUP_RANGE
var fit_distance: float = Constants.POSITION_TOLERANCE
var fit_angle_deg: float = Constants.ANGLE_TOLERANCE_DEG
var clock_s: float = Constants.TIME_LIMIT_S


## In the order of the page. Player words; placeholders.
static func knobs() -> Array[Knob]:
	var stick := Knob.new("stick_speed_per_s", "Stick speed", STICK_ENDS_PER_S)
	var grab := Knob.new("grab_range", "Grab reach", GRAB_ENDS_PCT)
	var distance := Knob.new("fit_distance", "Fit distance", DISTANCE_ENDS_PCT)
	var angle := Knob.new("fit_angle_deg", "Fit angle", ANGLE_ENDS_DEG)
	var clock := Knob.new("clock_s", "Time", CLOCK_ENDS_S)
	var size := Knob.new("stick_size", "Stick size", SIZE_ENDS_PCT)
	for share: Knob in [grab, distance, size]:
		share.unit = PERCENT
		share.suffix = "%"
	angle.suffix = "°"
	clock.suffix = " s"
	return [stick, grab, distance, angle, clock, size]


## A file that is missing or broken gives the defaults, and so does an entry that is not a number.
static func from_text(text: String) -> Same:
	var out := Same.new()
	var json := JSON.new()
	if text == "" or json.parse(text) != OK or not json.data is Dictionary:
		return out
	var saved: Dictionary = json.data
	for knob in knobs():
		var value: Variant = saved.get(knob.key)
		if value is float or value is int:
			var number: float = value
			out.put_shown(knob, number / knob.unit)
	var floats: Variant = saved.get(FLOATING_KEY)
	if floats is bool:
		out.floating_stick = floats
	return out


## The value as the plain number shown.
func shown(knob: Knob) -> float:
	var value: float = get(knob.key)
	return value / knob.unit


## Held at the ends and on a step, so that what a slider shows is what a round uses.
func put_shown(knob: Knob, number: float) -> void:
	var stepped := knob.low + snappedf(number - knob.low, knob.step)
	set(knob.key, clampf(stepped, knob.low, knob.high) * knob.unit)


func to_text() -> String:
	var values: Dictionary[String, Variant] = {}
	for knob in knobs():
		var value: float = get(knob.key)
		values[knob.key] = value
	values[FLOATING_KEY] = floating_stick
	return JSON.stringify(values, "", false)


## What a puzzle's start writes to the log.
func log_line(puzzle_id: String) -> String:
	var line := "SHAPE-START puzzle=" + puzzle_id
	for knob in knobs():
		var value: float = get(knob.key)
		line += " %s=%s" % [knob.key, String.num(value, 2).trim_suffix(".0")]
	return line + " %s=%s" % [FLOATING_KEY, floating_stick]
