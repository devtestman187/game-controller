## A race session with clocks around what it does besides the rules' step: the computer drivers and stand-ins, the
## blend's two ends, the lap times and the order. Every one is the game's own. It hangs on RaceSession's _step_inputs,
## blend, _times and _order.
extends "res://scripts/race/race_session.gd"


class TimedBlend extends RaceBlend:
	var usec := 0

	func before_step(of_sim: RallySim) -> void:
		var started := Time.get_ticks_usec()
		super(of_sim)
		usec += Time.get_ticks_usec() - started

	func after_step(of_sim: RallySim) -> void:
		var started := Time.get_ticks_usec()
		super(of_sim)
		usec += Time.get_ticks_usec() - started


class TimedTimes extends RallyTimes:
	var usec := 0

	func read(of_sim: RallySim) -> void:
		var started := Time.get_ticks_usec()
		super(of_sim)
		usec += Time.get_ticks_usec() - started


class TimedOrder extends RallyOrder:
	var usec := 0

	func ids(cars: Dictionary[String, RallyCar], track: RallyTrack, finish_ticks: Dictionary[String, int],
			tie_winner: String) -> Array[String]:
		var started := Time.get_ticks_usec()
		var out := super(cars, track, finish_ticks, tie_winner)
		usec += Time.get_ticks_usec() - started
		return out


## Microseconds the drivers and stand-ins took since the session was made.
var inputs_usec := 0


func _init(options: Options, race_seed: int, in_seat_order: Array[RacePlayer] = []) -> void:
	super(options, race_seed, in_seat_order)
	blend = TimedBlend.new()
	var ids: Array[String] = []
	ids.assign(sim.cars.keys())
	_times = TimedTimes.new(sim.track.length(), sim.settings.laps, ids)
	_order = TimedOrder.new()


## {"inputs", "blend", "times", "order"}: microseconds since the session was made.
func part_usec() -> Dictionary[String, int]:
	return {"inputs": inputs_usec, "blend": (blend as TimedBlend).usec, "times": (_times as TimedTimes).usec,
		"order": (_order as TimedOrder).usec}


func _step_inputs() -> Dictionary[String, Steer.Kind]:
	var started := Time.get_ticks_usec()
	var out := super()
	inputs_usec += Time.get_ticks_usec() - started
	return out
