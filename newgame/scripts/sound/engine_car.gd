## One car's engine: two players for the two loops next to its speed. A loop that is not needed is stopped. Nothing is
## made anew from picture to picture.
extends RefCounted

const List := preload("res://scripts/sound/engine_list.gd")
const EffectsList := preload("res://scripts/sound/effects_list.gd")
const EngineLoop := preload("res://scripts/sound/engine_loop.gd")
const Racer := preload("res://scripts/sound/engine_racer.gd")

## A loop weighted less than this is not heard, and not run.
const LEAST_WEIGHT := 0.001
## The players are told of a change only from here on: each telling goes through the mixer and costs more than all the
## sums. An ear tells two pitches apart from about 0.3% (5 cents) on, and two loudnesses from about 0.5 dB; the second
## limit is 0.25 dB, as a share.
const LEAST_PITCH := 0.003
const LEAST_LOUDNESS := 0.029

var players: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
## Whose engine this is; null for none.
var racer: Racer
## Where among the steps it sounds, and where it is going.
var place := 0.0
var target := 0.0
var fade := 0.0
## True once it is to go: finished, the race over, or not this screen's.
var done := false

## The type's loops by step; a place not loaded yet holds null.
var _loops: Array = []
## The type's revs by step, and the factor each loop is turned down by.
var _revs: Array[float] = []
var _trims: Array[float] = []
var _seat_pitch := 1.0
## The step each player runs; -1 for none.
var _steps: Array[int] = [-1, -1]
## The place and the level the players were last told, and the least change of place that is LEAST_PITCH for this type.
var _told_place := 0.0
var _told_level := 0.0
var _least_place := 0.0
## Whether they have been told, and every loop wanted runs.
var _settled := false


func take(of: Racer, type: String, loops: Array, seat_pitch: float) -> void:
	drop()
	racer = of
	_loops = loops
	_revs.assign(List.REVS[type])
	_trims.clear()
	for step in _revs.size():
		_trims.append(db_to_linear(EffectsList.engine_trim_db(type, step)))
	_seat_pitch = seat_pitch
	_least_place = INF
	for step in _revs.size() - 1:
		var for_each_place := log(_revs[step + 1] / _revs[step]) / (List.STEPS[step + 1] - List.STEPS[step])
		_least_place = minf(_least_place, LEAST_PITCH / for_each_place)


## A loop has come that was not there: what is wanted may now run.
func loops_changed() -> void:
	_settled = false


func drop() -> void:
	silence()
	racer = null
	fade = 0.0


func silence() -> void:
	_settled = false
	for slot in players.size():
		_stop(slot)


## `level` is the loudness of the whole engine, as a factor. At most `may_start` loops are started; returns how many.
## When one comes in, all that sound are started together from one clock: the loops then stand at the same place in the
## engine's cycle, and stay there, since their pitches keep the same ratio: both are told of a change, or neither.
func sound(level: float, may_start: int) -> int:
	if _settled and absf(place - _told_place) < _least_place \
			and absf(level - _told_level) < LEAST_LOUDNESS * _told_level:
		return 0
	_told_place = place
	_told_level = level
	var step := List.step_of(place)
	var part := List.part_of(place, step)
	var revs := List.revs_at(_revs, step, part)
	# Two neighboring steps differ in parity, so each keeps its player while the other one changes.
	var low := _wants(step, 1.0 - part)
	var high := _wants(step + 1, part)
	if low:
		_tune(step, 1.0 - part, revs, level)
	if high:
		_tune(step + 1, part, revs, level)
	var late := (low and _steps[step % 2] != step) or (high and _steps[(step + 1) % 2] != step + 1)
	var starts := int(low) + int(high) if late else 0
	if starts > may_start:
		starts = 0
	_settled = starts > 0 or not late
	# The mixer is held, so that both start at the same moment; a stop alone needs no hold.
	if starts > 0:
		AudioServer.lock()
	var clock := _clock() if starts > 0 else 0.0
	for slot in players.size():
		var near := step if step % 2 == slot else step + 1
		var wanted := low if near == step else high
		# A loop that is not needed stops; so does one whose place another is still waiting for.
		if not wanted or (starts == 0 and _steps[slot] != near):
			_stop(slot)
		elif starts > 0:
			_start(slot, near, clock)
	if starts > 0:
		AudioServer.unlock()
	return starts


func _wants(step: int, weight: float) -> bool:
	return weight >= LEAST_WEIGHT and _loops[step] != null


func _tune(step: int, weight: float, revs: float, level: float) -> void:
	var player := players[step % 2]
	player.volume_linear = sin(weight * PI / 2.0) * level * _trims[step]
	player.pitch_scale = revs / _revs[step] * _seat_pitch


## Where the engine is: the seconds of a loop that runs, times its revs. 0 when none does.
func _clock() -> float:
	for slot in players.size():
		if _steps[slot] >= 0:
			return players[slot].get_playback_position() * _revs[_steps[slot]]
	return 0.0


func _start(slot: int, step: int, clock: float) -> void:
	var loop: AudioStream = _loops[step]
	_steps[slot] = step
	players[slot].stream = loop
	players[slot].play(fposmod(clock / _revs[step], EngineLoop.seconds(loop)))


func sounding() -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for slot in players.size():
		if _steps[slot] >= 0:
			out.append(players[slot])
	return out


func _stop(slot: int) -> void:
	if _steps[slot] >= 0:
		_steps[slot] = -1
		players[slot].stop()
