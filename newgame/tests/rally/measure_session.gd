## Times what the game does around the rules' step, on loop_b with its usual options: a RaceSession step (one player
## with three computer cars, or several players alone) and, per picture, the phones' race messages of HostRace. The
## players steer by computer drivers that stand outside every clock.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Limits := preload("res://scripts/limits.gd")
const TimedSession := preload("res://tests/rally/timed_session.gd")

const RACE_SEED := 5
## A picture's whole milliseconds at 60 pictures a second.
const PICTURE_MS := 17


## The host with a clock around telling one phone, its message made into text as host_server.gd send_race() does.
class TimedHost extends HostRace:
	var usec := 0

	func _init() -> void:
		super(_encode)

	func _encode(_seat: int, message: Message) -> bool:
		Codec.encode(message)
		return true

	func _tell(phone: Phone) -> void:
		var started := Time.get_ticks_usec()
		super(phone)
		usec += Time.get_ticks_usec() - started


## Microseconds of each racing step of `players` players' session: run_for() as a whole, plus the order asked once.
## With `probed`, mean microseconds a step by part are written into `parts`: "inputs", "blend", "times", "sim" (the
## rest of run_for) and "order".
func session(players: int, steps: int, parts: Dictionary[String, float] = {}, probed := false) -> Array[float]:
	var times: Array[float] = []
	var race: RaceSession = null
	var drivers: Dictionary[String, RallyDriver] = {}
	while times.size() < steps:
		if race == null or race.race_over():
			var seats: Array[RacePlayer] = []
			drivers = {}
			for i in players:
				var id := "s%d" % i
				seats.append(RacePlayer.new(id, i))
				drivers[id] = RallyDriver.new(id, Options.DRIVER_STRENGTH_DEFAULT, RACE_SEED + i)
			race = (TimedSession.new(Options.new(), RACE_SEED, seats) if probed
					else RaceSession.new(Options.new(), RACE_SEED, seats))
		for id: String in drivers:
			race.set_input(id, drivers[id].steer(race.sim))
		var racing := race.countdown_left_s() <= 0.0
		var before: Dictionary[String, int] = {}
		if probed:
			before = (race as TimedSession).part_usec()
		var started := Time.get_ticks_usec()
		race.run_for(Limits.STEP_S)
		var ran := Time.get_ticks_usec()
		race.places()
		var ended := Time.get_ticks_usec()
		if not racing:
			continue
		times.append(float(ended - started))
		if probed:
			var after := (race as TimedSession).part_usec()
			for key: String in after:
				parts[key] = parts.get(key, 0.0) + float(after[key] - before[key]) / steps
			# The order's own time is outside run_for().
			var within := (ran - started) - (after["inputs"] - before["inputs"]) - (after["blend"]
					- before["blend"]) - (after["times"] - before["times"])
			parts["sim"] = parts.get("sim", 0.0) + float(within) / steps
	return times


## Microseconds spent telling `phones` phones in each picture of a running race.
func messages(phones: int, pictures: int) -> Array[float]:
	var times: Array[float] = []
	var host := TimedHost.new()
	for seat in phones:
		host.joined(seat, seat + 1)
	var drivers: Dictionary[int, RallyDriver] = {}
	while times.size() < pictures:
		if host.session == null or host.session.race_over():
			# Back first: a second start at once would be refused as a double press.
			host.stop()
			host.start(Options.new(), RACE_SEED)
			drivers = {}
			for seat in phones:
				drivers[seat] = RallyDriver.new(host.car_of(seat + 1), Options.DRIVER_STRENGTH_DEFAULT, RACE_SEED + seat)
		for seat: int in drivers:
			host.input(seat, Steer.sign_of(drivers[seat].steer(host.session.sim)))
		var racing := host.session.countdown_left_s() <= 0.0
		var before := host.usec
		host.step(PICTURE_MS, Limits.STEP_S)
		if racing:
			times.append(float(host.usec - before))
	return times
