## What the big screen's ranking says about each car, with no nodes and no clock: the time behind first, or first
## place's last lap, and for a while after a car crosses the line that lap and how it compares with the one before.
extends RefCounted

const CarTimes := preload("res://scripts/rally/rally_car_times.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")

## How long a row shows the lap just run: long enough for a child to find their own row.
const FLASH_S := 3.0
const TENTHS_IN_MINUTE := 600

## How the split compares with the lap before.
enum Tone { EQUAL, SLOWER, FASTER }


## One row's words.
class Row:
	var text := ""
	var split := ""
	var tone := Tone.EQUAL


# By car: when its running lap began, as last seen, and how long its flash still has.
var _began_s: Dictionary[String, float] = {}
var _left_s: Dictionary[String, float] = {}


static func lap_text(seconds: float) -> String:
	var tenths := roundi(seconds * 10.0)
	var rest := tenths % TENTHS_IN_MINUTE
	return "%d:%02d.%d" % [floori(float(tenths) / TENTHS_IN_MINUTE), floori(rest / 10.0), rest % 10]


static func gap_text(seconds: float) -> String:
	return "+" + _seconds_text(roundi(seconds * 10.0))


static func split_text(seconds: float) -> String:
	var tenths := roundi(seconds * 10.0)
	return ("-" if tenths < 0 else "+") + _seconds_text(absi(tenths))


## From the tenths that are shown: a difference too small to show is no difference.
static func tone_of(seconds: float) -> Tone:
	var tenths := roundi(seconds * 10.0)
	if tenths == 0:
		return Tone.EQUAL
	return Tone.SLOWER if tenths > 0 else Tone.FASTER


static func _seconds_text(tenths: int) -> String:
	return "%d.%d" % [floori(tenths / 10.0), tenths % 10]


## A new race.
func start() -> void:
	_began_s.clear()
	_left_s.clear()


## Takes in one picture's step. True when some car's flash starts or ends, so its row has other words now.
func tick(cars: Dictionary[String, CarTimes], delta_s: float) -> bool:
	var changed := false
	for id in cars:
		if _left_s.has(id):
			_left_s[id] -= delta_s
			if _left_s[id] <= RaceHud.TIMER_SLACK_S:
				_left_s.erase(id)
				changed = true
		var began := cars[id].lap_began_s
		if _began_s.has(id) and _began_s[id] != began:
			_left_s[id] = FLASH_S
			changed = true
		_began_s[id] = began
	return changed


## The words of the car `id` in row `place` (0 is first).
func row(id: String, place: int, car: CarTimes) -> Row:
	var out := Row.new()
	if _left_s.has(id):
		out.text = lap_text(car.last_s)
		if car.has_split:
			out.split = split_text(car.split_s)
			out.tone = tone_of(car.split_s)
	elif place == 0:
		if car.last_s != CarTimes.NO_TIME:
			out.text = lap_text(car.last_s)
	elif car.gap_s != CarTimes.NO_TIME:
		out.text = gap_text(car.gap_s)
	elif car.next_mark > 0:
		# It was first at the last mark it passed: level with first.
		out.text = gap_text(0.0)
	return out
