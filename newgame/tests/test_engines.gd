## Every animal's engine: which loops of the six sound at a speed, how high and how loud, whose car is heard and when
## it stops. Revs are engines.json's; the sums are in the comments. The loops are made tones that carry their file's name.
extends "res://tests/case.gd"

const Engines := preload("res://scripts/sound/engine_sounds.gd")
const EngineList := preload("res://scripts/sound/engine_list.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceOptions := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")

## -9 dB as a factor: 10 ^ (-9 / 20).
const ONE_ENGINE := 0.354813


class NamedLoader extends MusicLoader:
	var there := true
	var asked: Array[String] = []

	func start(path: String) -> void:
		asked.append(path)

	func state(_path: String) -> State:
		return State.READY if there else State.FAILED

	func take(path: String) -> AudioStream:
		var wave := AudioStreamWAV.new()
		wave.mix_rate = 8000
		var bytes := PackedByteArray()
		bytes.resize(8000)
		wave.data = bytes
		wave.format = AudioStreamWAV.FORMAT_8_BITS
		wave.resource_name = path.get_file().get_basename()
		return wave


func _engines(there := true) -> Engines:
	var out := Engines.new()
	var fake := NamedLoader.new()
	fake.there = there
	out.loader = fake
	tree.root.add_child(out)
	out.set_process(false)
	out.set_volume(60)
	out.load_ahead()
	out.step(0.0)
	return out


func _end(engines: Engines) -> void:
	tree.root.remove_child(engines)
	engines.free()


## A race of people with these animals, past its start count unless `counting`.
func _race(animals: Array, counting := false) -> RaceSession:
	var people: Array[RacePlayer] = []
	for i in animals.size():
		var animal: String = animals[i]
		people.append(RacePlayer.new("p%d" % i, i, "", animal))
	var session := RaceSession.new(RaceOptions.new(), 3, people)
	while not counting and session.countdown_left_s() > 0.0:
		session.run_for(0.1)
	return session


func _car(session: RaceSession, i := 0) -> RallyCar:
	return session.sim.cars[session.players[i].id]


## The loops of a car as "file volume pitch", the lower step first.
func _heard(engines: Engines, car_id: String) -> Array[String]:
	var out: Array[String] = []
	for node in engines.sounding(car_id):
		out.append("%s %.3f %.3f" % [node.stream.resource_name, node.volume_linear / ONE_ENGINE, node.pitch_scale])
	out.sort()
	return out


## One car at `share` of its cruise speed, long enough for the easing to be over.
func _at(engines: Engines, session: RaceSession, share: float) -> Array[String]:
	_car(session).speed = share * _car(session).cruise
	engines.follow(session, false, 0, false)
	engines.step(5.0)
	return _heard(engines, "p0")


func test_each_of_the_eight_animals_has_its_own_engine() -> void:
	var wanted: Dictionary[String, String] = {"bear": "truck", "cat": "electric", "bunny": "f1", "dog": "car",
		"frog": "boat", "elephant": "tractor", "lion": "moto", "dino": "jet"}
	for animal in wanted:
		eq(EngineList.type_of(animal), wanted[animal], animal)
		var paths := EngineList.paths(wanted[animal])
		eq(paths.size(), 6, animal + " loops")
		for i in paths.size():
			eq(paths[i], "res://assets/sounds/engine-%s-%d.ogg" % [wanted[animal], i + 1], animal)
			check(ResourceLoader.exists(paths[i]), paths[i])
		var engines := _engines()
		var heard := _at(engines, _race([animal]), 1.0)
		eq(heard, ["engine-%s-4 1.000 1.000" % wanted[animal]] as Array[String], animal + " cruising")
		_end(engines)


# The dog's car: revs 0.36, 0.5061, 0.7114, 1.0, 1.245, 1.55. Place: the share, above 1 twice as fast, at most 2.
# Volume sin(weight * 90 deg); pitch (revs now) / (revs of the step), revs on a log scale between two steps.
func test_the_loops_their_volumes_and_pitches_at_each_speed() -> void:
	var wanted: Dictionary[float, Array] = {
		0.0: ["engine-car-1 1.000 1.000"],
		# 0.6 of the way from step 1 to 2: sin 36, sin 54; (0.5061/0.36)^0.6 = 1.227, and ^-0.4 = 0.873.
		0.2: ["engine-car-1 0.588 1.227", "engine-car-2 0.809 0.873"],
		# 0.86 from step 2 to 3: sin 12.6, sin 77.4; (0.7114/0.5061)^0.86 = 1.340, and ^-0.14 = 0.953.
		0.62: ["engine-car-2 0.218 1.340", "engine-car-3 0.976 0.953"],
		1.0: ["engine-car-4 1.000 1.000"],
		# Place 1.2, 0.4 from step 4 to 5: sin 54, sin 36; 1.245^0.4 = 1.092, and ^-0.6 = 0.877.
		1.1: ["engine-car-4 0.809 1.092", "engine-car-5 0.588 0.877"],
		1.25: ["engine-car-5 1.000 1.000"],
		1.5: ["engine-car-6 1.000 1.000"],
		1.8: ["engine-car-6 1.000 1.000"],
	}
	for share in wanted:
		var engines := _engines()
		eq(_at(engines, _race(["dog"]), share), Array(wanted[share], TYPE_STRING, "", null), "share %.2f" % share)
		_end(engines)


# From 0 towards 1 in 0.12 s: 1 - 1/e = 0.632, 0.896 from step 2 to 3: sin 9.4, sin 80.6;
# (0.7114/0.5061)^0.896 = 1.357, and ^-0.104 = 0.965.
func test_the_speed_is_eased_over_120_ms() -> void:
	var engines := _engines()
	var session := _race(["dog"])
	_at(engines, session, 0.0)
	_car(session).speed = _car(session).cruise
	engines.follow(session, false, 0, false)
	engines.step(0.12)
	eq(_heard(engines, "p0"), ["engine-car-2 0.162 1.357", "engine-car-3 0.987 0.965"] as Array[String], "after 0.12 s")
	_end(engines)


func test_a_car_never_has_more_than_two_loops_through_every_speed() -> void:
	var engines := _engines()
	var session := _race(["lion", "lion", "lion", "lion"])
	var most := 0
	var playing_most := 0
	for picture in 400:
		for i in 4:
			_car(session, i).speed = _car(session, i).cruise * absf(sin(picture * 0.02 + i)) * 1.6
		engines.follow(session, false, 0, false)
		engines.step(1.0 / 60.0)
		for i in 4:
			most = maxi(most, engines.sounding("p%d" % i).size())
		var playing := 0
		for node: AudioStreamPlayer in engines.get_children():
			playing += int(node.playing)
		playing_most = maxi(playing_most, playing)
	eq(most, 2, "a car's loops")
	eq(playing_most, 8, "streams at once")
	eq(engines.get_child_count(), 8, "players, none made while racing")
	_end(engines)


func test_the_cars_stand_in_the_start_count_and_in_the_count_after_a_pause() -> void:
	var engines := _engines()
	var counting := _race(["dog"], true)
	engines.follow(counting, false, 0, false)
	engines.step(0.1)
	eq(_heard(engines, "p0"), ["engine-car-1 1.000 1.000"] as Array[String], "the start count")
	var session := _race(["dog"])
	engines.follow(session, false, 3000, false)
	engines.step(5.0)
	eq(_heard(engines, "p0"), ["engine-car-1 1.000 1.000"] as Array[String], "the count after a pause")
	_end(engines)


# The later seat 6% higher, the third 6% lower, the fourth 12% higher.
func test_the_same_animal_again_is_a_little_higher_or_lower() -> void:
	var engines := _engines()
	engines.follow(_race(["dog", "cat", "dog", "dog"], true), false, 0, false)
	engines.step(0.0)
	var pitches: Array[String] = []
	for i in 4:
		pitches.append("%.3f" % engines.sounding("p%d" % i)[0].pitch_scale)
	eq(pitches, ["1.000", "1.000", "1.060", "0.940"] as Array[String], "a cat between the dogs has its own first")
	engines.follow(_race(["dog", "dog", "dog", "dog"], true), false, 0, false)
	engines.step(0.0)
	pitches.clear()
	for i in 4:
		pitches.append("%.3f" % engines.sounding("p%d" % i)[0].pitch_scale)
	eq(pitches, ["1.000", "1.060", "0.940", "1.120"] as Array[String], "four dogs")
	_end(engines)


# Four engines together are 3 dB over one: each is 4^-0.25 = 0.707 of one, and 4 * 0.707^2 = 2 in power.
func test_more_engines_are_each_lower() -> void:
	var wanted: Dictionary[int, float] = {1: 1.0, 2: 0.841, 4: 0.707}
	for count in wanted:
		var engines := _engines()
		var animals: Array = ["bear", "cat", "bunny", "dog"].slice(0, count)
		engines.follow(_race(animals, true), false, 0, false)
		engines.step(0.0)
		var node := engines.sounding("p0")[0]
		check(absf(node.volume_linear / ONE_ENGINE - wanted[count]) < 0.001, "%d engines: %f" % [count,
			node.volume_linear / ONE_ENGINE])
		_end(engines)


func test_whose_engines_the_shared_picture_and_the_race_for_one_have() -> void:
	var engines := _engines()
	var session := _race(["bear", "cat"])
	session.set_away("p1", true)
	engines.follow(session, false, 0, false)
	engines.step(0.1)
	eq([engines.sounding("p0").size() > 0, engines.sounding("p1").size() > 0], [true, true], "every person's car")
	engines.follow(session, true, 0, false)
	engines.step(0.5)
	eq([engines.sounding("p0").size() > 0, engines.sounding("p1").size()], [true, 0], "the own car only")
	var lone := _race(["frog"])
	engines.follow(lone, false, 0, false)
	engines.step(0.1)
	check(engines.sounding("p0").size() > 0, "the person's")
	for id: String in lone.drivers:
		eq(engines.sounding(id).size(), 0, "computer car " + id)
	_end(engines)


func test_a_finished_car_fades_out_in_400_ms_and_the_others_go_on() -> void:
	var engines := _engines()
	var session := _race(["bear", "cat"])
	engines.follow(session, false, 0, false)
	engines.step(1.0)
	_car(session).finished = true
	engines.follow(session, false, 0, false)
	engines.step(0.2)
	check(not engines.sounding("p0").is_empty(), "half way")
	var loudest := 0.0
	for node in engines.sounding("p0"):
		loudest = maxf(loudest, node.volume_linear / ONE_ENGINE)
	check(loudest < 0.6, "half as loud: %f" % loudest)
	engines.step(0.21)
	eq(engines.sounding("p0").size(), 0, "gone")
	check(not engines.sounding("p1").is_empty(), "the other goes on")
	_end(engines)


func test_a_race_that_is_over_has_no_engine() -> void:
	var engines := _engines()
	var session := _race(["bear", "cat"])
	engines.follow(session, false, 0, false)
	engines.step(1.0)
	check(not engines.sounding("p0").is_empty(), "heard while it runs")
	session.sim.phase = RallySim.Phase.FINISHED
	check(session.race_over(), "over")
	engines.follow(session, false, 0, false)
	engines.step(0.41)
	eq(engines.sounding("p0").size() + engines.sounding("p1").size(), 0, "silent")
	engines.follow(session, false, 0, false)
	engines.step(1.0)
	eq(engines.sounding("p0").size(), 0, "stays silent")
	_end(engines)


func test_leaving_the_race_fades_and_stop_all_is_at_once() -> void:
	var engines := _engines()
	var session := _race(["bear"])
	engines.follow(session, false, 0, false)
	engines.step(1.0)
	engines.leave()
	engines.step(0.2)
	check(not engines.sounding("p0").is_empty(), "fading")
	engines.step(0.21)
	eq(engines.sounding("p0").size(), 0, "left")
	engines.follow(session, false, 0, false)
	engines.step(0.1)
	check(not engines.sounding("p0").is_empty(), "back")
	engines.stop_all()
	eq(engines.sounding("p0").size(), 0, "at once")
	engines.step(1.0)
	eq(engines.sounding("p0").size(), 0, "nothing left")
	_end(engines)


func test_a_pause_the_background_and_volume_nothing_are_silent() -> void:
	var engines := _engines()
	var session := _race(["bear"])
	engines.follow(session, false, 0, false)
	engines.step(1.0)
	engines.follow(session, false, 0, true)
	eq(engines.sounding("p0").size(), 0, "paused")
	engines.step(1.0)
	eq(engines.sounding("p0").size(), 0, "still paused")
	engines.follow(session, false, 0, false)
	engines.step(0.1)
	check(not engines.sounding("p0").is_empty(), "going on")
	engines.set_away(true)
	var held := engines.sounding("p0")
	check(not held.is_empty() and held[0].stream_paused, "background")
	engines.set_away(false)
	check(not held.is_empty() and not held[0].stream_paused, "back in front")
	engines.set_volume(0)
	eq(engines.sounding("p0").size(), 0, "volume 0")
	engines.step(0.1)
	eq(engines.sounding("p0").size(), 0, "stays off")
	_end(engines)


func test_a_new_race_has_nothing_of_the_old_one() -> void:
	var engines := _engines()
	engines.follow(_race(["bear", "cat"]), false, 0, false)
	engines.step(1.0)
	engines.follow(_race(["frog"], true), false, 0, false)
	engines.step(0.0)
	eq(_heard(engines, "p0"), ["engine-boat-1 1.000 1.000"] as Array[String], "the new animal")
	eq(engines.sounding("p1").size(), 0, "no second player now")
	_end(engines)


# The music at nothing as a race begins asks for no file; turned up in the race, the engines come.
func test_loops_asked_for_in_the_middle_of_a_race_are_heard() -> void:
	var engines := Engines.new()
	engines.loader = NamedLoader.new()
	tree.root.add_child(engines)
	engines.set_process(false)
	var session := _race(["bear"])
	engines.follow(session, false, 0, false)
	engines.step(0.1)
	engines.set_volume(60)
	engines.load_ahead()
	engines.follow(session, false, 0, false)
	engines.step(0.1)
	check(not engines.sounding("p0").is_empty(), "heard")
	_end(engines)


func test_all_48_loops_load_ahead_and_missing_ones_are_no_error_stop() -> void:
	var engines := _engines(false)
	eq((engines.loader as NamedLoader).asked.size(), 48, "asked for")
	engines.follow(_race(["bear"]), false, 0, false)
	engines.step(1.0)
	eq(engines.sounding("p0").size(), 0, "silent, and still running")
	_end(engines)
