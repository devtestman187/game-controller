## The speed scene's real rules work (--rules=rally): one RallySim step each picture (at most 60 a second), 8 cars, driven by a recorded
## race, and a new race when one ends. Only the sim's step is inside the clock. The rules_* numbers of the SPEED lines
## are made here too.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Limits := preload("res://scripts/limits.gd")
## Settings, seed, draws and inputs of one recorded 8-car race (made by tests/make_drive_data.gd).
const DATA := "res://data/rally/pack8_drive.json"
## The recording's track.
const TRACK_ID := "loop_a"
## The game's step: one for each picture at 60 pictures a second.
const STEP_S := Limits.STEP_S
## A picture this much short of a step still counts as one: 16.5 to 16.9 ms pictures are a 60 a second screen, and
## timing noise of a few tenths of a ms must not skip a step.
const STEP_TOLERANCE_S := 0.001
## The recording has 30 inputs a second, so each one holds for this many steps.
const STEPS_PER_INPUT := 2
const INPUT_CHARS: Dictionary[String, int] = {"L": Steer.Kind.LEFT, "-": Steer.Kind.NONE, "R": Steer.Kind.RIGHT}

var sim: RallySim = null
var races := 0
var _data := read_data()
var _step := 0
var _draws_taken := 0
## Picture time not yet used by a step, at frame rates above 60.
var _due_s := 0.0


static func read_data() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if parsed is Dictionary:
		return parsed
	push_error("cannot read " + DATA)
	return {}


## The steer of that seat at sim step `step` (1 is the first); straight once the recording is over.
func steer(seat: String, step_number: int) -> Steer.Kind:
	var inputs: Dictionary = _data["inputs"]
	var line: String = inputs[seat]
	@warning_ignore("integer_division")
	var index := (step_number - 1) / STEPS_PER_INPUT
	if index >= line.length():
		return Steer.Kind.NONE
	return INPUT_CHARS[line[index]] as Steer.Kind


## Runs one step, starting a new race first when there is none or the last one is over. Returns the step's time in ms.
func step() -> float:
	if sim == null or sim.race_over():
		_start()
	_step += 1
	var inputs: Dictionary[String, Steer.Kind] = {}
	for seat: String in sim.cars:
		inputs[seat] = steer(seat, _step)
	var started := Time.get_ticks_usec()
	sim.step(STEP_S, inputs)
	return (Time.get_ticks_usec() - started) / 1000.0


## The step of this picture, if one is due: returns its time in ms, or -1 when none ran. A cap of 60 or less (above 0)
## steps every picture (a load test). No cap (0) or a higher one paces steps at most 60 times a second of picture time,
## so the numbers stay comparable.
func picture(delta_s: float, fps_cap: int) -> float:
	if fps_cap > 0 and fps_cap <= roundi(1.0 / STEP_S):
		return step()
	_due_s += delta_s
	if _due_s < STEP_S - STEP_TOLERANCE_S:
		return -1.0
	# A slow picture gets one step, not a burst to catch up; time short of a step is not carried as debt, or noise
	# would skip steps later.
	_due_s = clampf(_due_s - STEP_S, 0.0, STEP_S)
	return step()


## Milliseconds the track's search grid took to build (built once per process, on the first track).
static func grid_ms() -> float:
	return (RallyTrack.by_id(TRACK_ID) as RallyTrack).grid_ms


## The numbers of the SPEED lines, from speed_log's stats of the step times.
static func fields(stats: Dictionary) -> String:
	return " rules_avg_ms=%.2f rules_p95_ms=%.2f rules_max_ms=%.2f rules_steps=%d" % [stats.avg_ms, stats.p95_ms,
		stats.max_ms, stats.frames]


func _start() -> void:
	var recorded: Dictionary = _data["settings"]
	var seats: Array = recorded["cars"]
	var slots: Array[RallySlot] = []
	for seat: String in seats:
		slots.append(RallySlot.new(seat))
	_step = 0
	_draws_taken = 0
	races += 1
	sim = RallySim.new(RallyTrack.by_id(TRACK_ID), slots, _settings(recorded), _next_draw)


func _next_draw() -> float:
	var draws: Array = _data["draws"]
	_draws_taken += 1
	return draws[_draws_taken - 1]


static func _settings(recorded: Dictionary) -> RallySettings:
	var rules := RallySettings.new()
	var race_round: float = recorded["round"]
	var help: String = recorded["help"]
	var drift: String = recorded["drift"]
	var laps: float = recorded["laps"]
	rules.race_round = int(race_round)
	rules.help = SteeringHelp.Help.keys().find(help.to_upper()) as SteeringHelp.Help
	rules.drift = DriftTiming.Timing.keys().find(drift.to_upper()) as DriftTiming.Timing
	rules.laps = int(laps)
	rules.timer_scale = recorded["timerScale"]
	rules.speed = recorded["speed"]
	rules.car_size = recorded["carSize"]
	rules.countdown = recorded["countdown"]
	return rules
