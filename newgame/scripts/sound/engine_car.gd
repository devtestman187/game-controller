## One car's engine: two players for the two loops next to its speed. A loop that is not needed is stopped. Nothing is
## made anew from picture to picture.
extends RefCounted

const List := preload("res://scripts/sound/engine_list.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

## A loop weighted less than this is not heard, and not run.
const LEAST_WEIGHT := 0.001

var players: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
## The car whose engine this is; null for none.
var car: RallyCar
## Where among the steps it sounds, and where it is going.
var place := 0.0
var target := 0.0
var fade := 0.0
## True once it is to go: finished, the race over, or not this screen's.
var done := false

var _type := ""
## The type's loops by step; a place not loaded yet holds null.
var _loops: Array = []
var _seat_pitch := 1.0
## The step each player runs; -1 for none.
var _steps: Array[int] = [-1, -1]


func take(of_car: RallyCar, type: String, loops: Array, seat_pitch: float) -> void:
	drop()
	car = of_car
	_type = type
	_loops = loops
	_seat_pitch = seat_pitch


func drop() -> void:
	silence()
	car = null
	fade = 0.0


func silence() -> void:
	for slot in players.size():
		_stop(slot)


## `level` is the loudness of the whole engine, as a factor.
func sound(level: float) -> void:
	var step := List.step_of(place)
	var part := List.part_of(place, step)
	var revs := List.revs_at(_type, step, part)
	# Two neighboring steps differ in parity, so each keeps its player while the other one changes.
	_run(step % 2, step, 1.0 - part, revs, level)
	_run((step + 1) % 2, step + 1, part, revs, level)


func sounding() -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for slot in players.size():
		if _steps[slot] >= 0:
			out.append(players[slot])
	return out


func _run(slot: int, step: int, weight: float, revs: float, level: float) -> void:
	var loop: AudioStream = null if _loops.is_empty() else _loops[step]
	if weight < LEAST_WEIGHT or loop == null:
		_stop(slot)
		return
	var player := players[slot]
	player.volume_linear = sin(weight * PI / 2.0) * level
	var own: float = List.REVS[_type][step]
	player.pitch_scale = revs / own * _seat_pitch
	if _steps[slot] != step:
		_steps[slot] = step
		player.stream = loop
		player.play()


func _stop(slot: int) -> void:
	if _steps[slot] >= 0:
		_steps[slot] = -1
		players[slot].stop()
