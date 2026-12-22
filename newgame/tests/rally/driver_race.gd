## Races driven by computer drivers only, on loop A unless told another, with ramps and no hazards, and what happened in
## them.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## Progress a car must gain within STALL_LIMIT_S to count as moving.
const STALL_GAIN_TILES := 0.5
const STALL_LIMIT_S := 3.0

var sim: RallySim
var drivers: Dictionary[String, RallyDriver] = {}
var dt := 1.0 / 60.0
## Longest time any car went without gaining STALL_GAIN_TILES.
var longest_stall_s := 0.0
var takeoffs := 0
var pad_boosts := 0
## Steps on which a car was pushed back off a wall.
var wall_bumps := 0
## Every input and the first car's position, step by step; filled only when `keep_trace`.
var trace: Array[String] = []
var keep_trace := false

var _mark_tiles: Dictionary[String, float] = {}
var _mark_s: Dictionary[String, float] = {}


## One car for each strength. `rules` gets ramps on and hazards off.
func _init(strengths: Array[float], race_seed: int, rules: RallySettings, track_id := "loop_a") -> void:
	rules.ramps = true
	rules.hazards = false
	var slots: Array[RallySlot] = []
	for i in strengths.size():
		var id := "c%d" % i
		slots.append(RallySlot.new(id, RallySlot.Kind.CPU))
		drivers[id] = RallyDriver.new(id, strengths[i], race_seed * 16 + i)
	var track: RallyTrack = RallyTrack.by_id(track_id)
	sim = RallySim.new(track, slots, rules, RallySim.seeded_draw(race_seed))


func step() -> void:
	var inputs: Dictionary[String, Steer.Kind] = {}
	for id: String in drivers:
		inputs[id] = drivers[id].steer(sim)
	for event in sim.step(dt, inputs):
		if event.kind == RallyCar.Event.TAKEOFF:
			takeoffs += 1
		elif event.kind == RallyCar.Event.PAD_BOOST:
			pad_boosts += 1
		elif event.kind == RallyCar.Event.WALL_BUMP:
			wall_bumps += 1
	for id: String in drivers:
		_note_stall(id)
	if keep_trace:
		var first: RallyCar = sim.cars["c0"]
		trace.append("%s %.9f %.9f %.9f" % [inputs.values(), first.x, first.y, first.heading])


## Steps until the race is over or `limit_s` of racing has passed.
func run(limit_s: float) -> void:
	while not sim.race_over() and sim.race_time_s < limit_s:
		step()


func all_finished() -> bool:
	return sim.finish_times_s.size() == drivers.size()


func _note_stall(id: String) -> void:
	var car: RallyCar = sim.cars[id]
	var at := car.race_distance(sim.track)
	if car.finished or not _mark_tiles.has(id) or at > _mark_tiles[id] + STALL_GAIN_TILES:
		_mark_tiles[id] = at
		_mark_s[id] = sim.race_time_s
	longest_stall_s = maxf(longest_stall_s, sim.race_time_s - _mark_s[id])
