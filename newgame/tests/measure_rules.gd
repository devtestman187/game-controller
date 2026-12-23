## Rules time per step with four people steering (no computer drivers): all steps, those with no car past x 16 and
## those with two or more there, where the wide board is.
##   godot --headless --path newgame --script res://tests/measure_rules.gd -- --fast
extends SceneTree

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const LAPS := 10
const SEATS := 4
const STEER_SEED := 7
## How long each player holds what they hold, and the most steps measured.
const HOLD_STEPS := 40
const STEPS := 5400
## The car speed of --fast.
const FAST_SPEED := 2.0
## The column of the board from which a car counts as on the right side.
const RIGHT_TILES := 16.0
const P95_SHARE := 0.95


func _initialize() -> void:
	var session := _start()
	var random := RandomNumberGenerator.new()
	random.seed = STEER_SEED
	var all := PackedInt64Array()
	var right := PackedInt64Array()
	var left := PackedInt64Array()
	while all.size() < STEPS and not session.race_over():
		if all.size() % HOLD_STEPS == 0:
			for i in SEATS:
				var held: Steer.Kind = [Steer.Kind.NONE, Steer.Kind.LEFT, Steer.Kind.RIGHT][random.randi() % 3]
				session.set_input("p%d" % i, held)
		var started := Time.get_ticks_usec()
		session.run_for(RaceSession.STEP_S)
		var spent := Time.get_ticks_usec() - started
		all.append(spent)
		var beyond := 0
		for car: RallyCar in session.sim.cars.values():
			if car.x >= RIGHT_TILES:
				beyond += 1
		if beyond >= 2:
			right.append(spent)
		if beyond == 0:
			left.append(spent)
	_say("all", all)
	_say("no car past x 16", left)
	_say("two or more past x 16", right)
	quit()


func _start() -> RaceSession:
	var options := Options.new()
	options.laps = LAPS
	if OS.get_cmdline_user_args().has("--fast"):
		options.car_speed = FAST_SPEED
	var seats: Array[RacePlayer] = []
	for i in SEATS:
		seats.append(RacePlayer.new("p%d" % i, i))
	var session := RaceSession.new(options, 1, seats)
	while session.countdown_left_s() > 0.0:
		session.run_for(RaceSession.STEP_S)
	return session


func _say(part: String, times: PackedInt64Array) -> void:
	times.sort()
	if times.size() > 0:
		print("RULES %s n=%d median %d p95 %d" % [
				part, times.size(), times[times.size() >> 1], times[int(times.size() * P95_SHARE)]])
