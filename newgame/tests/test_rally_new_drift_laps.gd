extends "res://tests/case.gd"
## Whole laps of loop_b with the new drift: a driver who taps along the road, and holds at the big bends with a
## delay, as a player who is a little late.

const Car := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Track := preload("res://scripts/rally/rally_track.gd")
const Turns := preload("res://scripts/rally/rally_turns.gd")
const DT := 1.0 / 60.0
## Phone's steer buffer 0.06 s plus 0.05 s to the TV, in steps.
const DELAY_STEPS := 7

var _track: Track = Track.by_id("loop_b")
var _bends: Array[Turns.Turn] = Turns.of(_track)
## When the lap being driven began, -1 before.
var _began := -1.0


## Taps that follow the middle of the road, looking at where the car will be when what was sent arrives.
class Driver extends RefCounted:
	var sent: Array[Steer.Kind] = []
	var same := 0
	var last := Steer.Kind.NONE

	func clear() -> void:
		sent.clear()
		for i in DELAY_STEPS:
			sent.append(Steer.Kind.NONE)
		same = 0

	func tap(car: Car, track: Track, setting: float) -> Steer.Kind:
		var h := car.heading
		var x := car.x
		var y := car.y
		for one in sent:
			h += Steer.sign_of(one) * 1.6 * car.cruise / 1.4 * DT
			x += cos(h) * car.speed * DT
			y += sin(h) * car.speed * DT
		var target := track.point_beside(track.nearest_progress(x, y) + 1.0, 0.0)
		var error := angle_difference(h, atan2(target.y - y, target.x - x))
		var want := Steer.Kind.NONE
		if absf(error) > 0.12:
			want = Steer.Kind.RIGHT if error > 0.0 else Steer.Kind.LEFT
		# A tap never lasts long enough to start a drift.
		var most := maxi(1, int(ceil(0.3 / setting / DT - 1e-6)) - 1)
		same = same + 1 if want == last else 1
		if want != Steer.Kind.NONE and same > most:
			want = Steer.Kind.NONE
			same = 1
		last = want
		sent.append(want)
		return sent.pop_front()


## The holds at the big bends: begun `late_s` after a bend's start and let go `late_s` after its end; below 0 never;
## `keep` never lets go before the next bend.
class Holds extends RefCounted:
	var late_s := 0.0
	var keep := false
	var key := Steer.Kind.NONE
	var holding := false
	var next := 0
	var past_end_s := 0.0

	func step(car: Car, track: Track, bends: Array[Turns.Turn]) -> void:
		var bend := bends[next % bends.size()]
		var here := track.nearest_progress(car.x, car.y)
		var to := fposmod(here - bend.start + track.length() / 2.0, track.length()) - track.length() / 2.0
		if late_s >= 0.0 and not holding and to >= late_s * car.cruise and to < bend.length:
			holding = true
			key = Steer.Kind.RIGHT if bend.side > 0.0 else Steer.Kind.LEFT
			past_end_s = 0.0
		var after := bends[(next + 1) % bends.size()]
		if holding and keep:
			if fposmod(here - after.start, track.length()) <= after.length:
				holding = false
				next += 1
		elif holding and to >= bend.length:
			past_end_s += DT
			if past_end_s >= late_s:
				holding = false
				key = Steer.Kind.NONE
				next += 1
		elif late_s < 0.0 and to >= bend.length:
			next += 1


# One flying lap. Returns its seconds (-1 if not finished) and its pays.
func _lap(setting: float, late_s: float, keep := false) -> Array[float]:
	var at := _bends[0].start - 3.0
	var p := _track.point_beside(at, 0.0)
	var t := _track.tangent_at(at)
	var car := Car.new("a", p.x, p.y, atan2(t.y, t.x), setting)
	car.use_new_drift(_bends)
	car.track_distance(_track)
	var driver := Driver.new()
	driver.clear()
	var holds := Holds.new()
	holds.late_s = late_s
	holds.keep = keep
	var result: Array[float] = [-1.0, 0.0]
	_began = -1.0
	for step in 20000:
		holds.step(car, _track, _bends)
		var sent := holds.key
		if holds.holding or (keep and holds.key != Steer.Kind.NONE):
			driver.clear()
		else:
			sent = driver.tap(car, _track, setting)
		_count(car, sent, step * DT, result)
		if result[0] > 0.0:
			break
	return result


# One step of the lap. `result` is its seconds (-1 until it is finished) and pays; `_began` when it began.
func _count(car: Car, sent: Steer.Kind, now: float, result: Array[float]) -> void:
	var events := car.step(DT, sent, _track)
	if _began >= 0.0:
		result[1] += events.count(Car.Event.RELEASE_BOOST)
	car.track_distance(_track)
	var done := car.race_distance(_track) - (_bends[0].start - 3.0)
	if _began < 0.0 and done >= 3.0:
		_began = now
	if done >= _track.length() + 3.0:
		result[0] = now - _began


func _late_pays_all_six_and_beats_taps(setting: float) -> Array[float]:
	var taps := _lap(setting, -1.0)
	var late := _lap(setting, 0.2)
	eq(late[1], 6.0, "setting %s: bends paid" % setting)
	check(taps[0] > 0.0 and late[0] > 0.0 and late[0] < taps[0], "setting %s: %s s, taps %s s" % [setting, late[0], taps[0]])
	return taps


func test_holds_0_2_s_late_pay_all_six_and_beat_taps() -> void:
	var taps := _late_pays_all_six_and_beats_taps(2.0)
	var kept := _lap(2.0, 0.2, true)
	check(kept[0] < 0.0 or kept[0] > taps[0], "never letting go: %s s, taps %s s" % [kept[0], taps[0]])


func test_the_same_at_speed_setting_1() -> void:
	_late_pays_all_six_and_beats_taps(1.0)


func test_the_same_at_speed_setting_3() -> void:
	_late_pays_all_six_and_beats_taps(3.0)
