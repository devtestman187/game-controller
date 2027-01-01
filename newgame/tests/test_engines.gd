## Every animal's engine: which loops of the six sound at a speed, how high and how loud, whose car is heard and when
## it stops. Revs are engines.json's; the sums are in the comments. The loops are made tones that carry their file's name.
extends "res://tests/case.gd"

const Engines := preload("res://scripts/sound/engine_sounds.gd")
const EngineList := preload("res://scripts/sound/engine_list.gd")
const EngineLoop := preload("res://scripts/sound/engine_loop.gd")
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


## Gives the game's own files, loaded at once.
class FileLoader extends NamedLoader:
	func take(path: String) -> AudioStream:
		return load(path)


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
		# Place 1.2, 0.4 from step 4 to 5: sin 54, sin 36; 1.245^0.4 = 1.092, and ^-0.6 = 0.877. The car's loops 5
		# and 6 are loud to the ear and are turned down in the list: -2.5 dB = 0.750, -2.9 dB = 0.716.
		1.1: ["engine-car-4 0.809 1.092", "engine-car-5 0.441 0.877"],
		1.25: ["engine-car-5 0.750 1.000"],
		1.5: ["engine-car-6 0.716 1.000"],
		1.8: ["engine-car-6 0.716 1.000"],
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
	# Two loops start a picture.
	engines.step(0.0)
	engines.step(0.0)
	var pitches: Array[String] = []
	for i in 4:
		pitches.append("%.3f" % engines.sounding("p%d" % i)[0].pitch_scale)
	eq(pitches, ["1.000", "1.000", "1.060", "0.940"] as Array[String], "a cat between the dogs has its own first")
	engines.follow(_race(["dog", "dog", "dog", "dog"], true), false, 0, false)
	engines.step(0.0)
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


# A dog's car and a frog's boat have 6 loops each: they are the first 12, and nothing is asked for twice.
func test_the_engines_of_who_plays_are_asked_for_first() -> void:
	var engines := Engines.new()
	var fake := NamedLoader.new()
	engines.loader = fake
	engines.load_ahead(["dog", "frog", "dog"] as Array[String])
	eq(fake.asked.slice(0, 12), EngineList.paths("car") + EngineList.paths("boat"), "the first 12")
	eq(fake.asked.size(), 48, "and the rest after them")
	engines.free()


# Making a loop raw takes 10 ms on the PC: it is done beside the pictures, and closing waits for it.
func test_the_raw_loops_are_made_beside_the_pictures() -> void:
	var engines := Engines.new()
	engines.loader = FileLoader.new()
	tree.root.add_child(engines)
	engines.set_process(false)
	engines.set_volume(60)
	engines.load_ahead()
	engines.step(0.0)
	eq(engines.making(), 48, "in the making after one picture")
	engines.follow(_race(["bear"]), false, 0, false)
	for picture in 600:
		if engines.making() == 0:
			break
		engines.step(0.0)
		await tree.process_frame
	engines.step(0.0)
	var nodes := engines.sounding("p0")
	check(not nodes.is_empty() and nodes[0].stream is AudioStreamWAV, "the engine is heard, from raw samples")
	engines.load_ahead()
	engines.step(0.0)
	tree.root.remove_child(engines)
	eq(engines.making(), 0, "nothing left running once it is out of the tree")
	engines.free()


# The dog's car runs loop 4 at revs 1.0 and loop 5 (revs 1.245) comes in: both then stand at the same place in the
# engine's cycle, a loop's seconds times its revs being the same for both within the 1 s loop. A player just started
# reads 128 frames ahead (0.016 s here), so the running one, put at 0.30, reads 0.316: loop 5 starts at 0.316 / 1.245 =
# 0.2538. The other way, loop 5 at 0.90 reads 0.916: 0.916 * 1.245 = 1.1404, less loop 4's one second: 0.1404.
# Both are started again together, so that both read the same 0.016 ahead of their place.
func test_a_loop_that_comes_in_starts_where_the_running_one_is_in_its_cycle() -> void:
	var cases: Array[Array] = [[1.0, 0.30, 1.125, 0.316, 0.2538], [1.25, 0.90, 1.125, 0.916, 0.1404]]
	for one in cases:
		var engines := _engines()
		var session := _race(["dog"])
		var from: float = one[0]
		var at_s: float = one[1]
		var to: float = one[2]
		var kept: float = one[3]
		var come: float = one[4]
		_at(engines, session, from)
		var running := engines.sounding("p0")[0]
		# Held, so that the mixer moves neither between the readings.
		AudioServer.lock()
		running.seek(at_s)
		_car(session).speed = to * _car(session).cruise
		engines.follow(session, false, 0, false)
		engines.step(5.0)
		var at: Array[float] = [-1.0, -1.0]
		for node in engines.sounding("p0"):
			at[0 if node == running else 1] = node.get_playback_position() - 0.016
		AudioServer.unlock()
		check(absf(at[0] - kept) < 0.002, "from %.2f, the running loop: %.4f, want %.4f" % [from, at[0], kept])
		check(absf(at[1] - come) < 0.002, "from %.2f, the new loop: %.4f, want %.4f" % [from, at[1], come])
		_end(engines)


# The game's own loops are held as raw samples, so that one starts in the middle at no cost. The numbers are the
# file's, read with soundfile: 93835 frames, the first and sixth 0.10336 and 0.07163; the 48 loops hold 3845 thousand
# frames of 2 bytes, under 8 MB.
func test_the_loops_are_held_as_raw_samples_under_8_mb() -> void:
	var wave := EngineLoop.raw(load("res://assets/sounds/engine-car-4.ogg") as AudioStream) as AudioStreamWAV
	check(wave != null, "raw samples")
	if wave == null:
		return
	eq([wave.mix_rate, wave.format, wave.stereo], [48000, AudioStreamWAV.FORMAT_16_BITS, false], "as the file")
	eq([wave.loop_mode, wave.loop_begin, wave.loop_end], [AudioStreamWAV.LOOP_FORWARD, 0, 93835], "whole")
	# The mixer reads one frame past the end at the seam, so the first frame stands there once more.
	eq(wave.data.size(), (93835 + 1) * 2, "bytes")
	# Played over its seam from 600 frames before it (2 silent frames lead): frame 602 is the file's first, 0.10336.
	var playback := wave.instantiate_playback()
	playback.start((93835 - 600) / 48000.0)
	var over := playback.mix_audio(AudioServer.get_mix_rate() / 48000.0, 700)
	check(absf(over[602].x - 0.10336) < 0.001 and absf(over[603].x - 0.07220) < 0.001,
		"over the seam: %f %f" % [over[602].x, over[603].x])
	var first := wave.data.decode_s16(0) / 32767.0
	var sixth := wave.data.decode_s16(10) / 32767.0
	check(absf(first - 0.10336) < 0.001 and absf(sixth - 0.07163) < 0.001, "samples %f %f" % [first, sixth])
	var bytes := 0
	for type: String in EngineList.TYPE_OF.values():
		for path in EngineList.paths(type):
			bytes += (EngineLoop.raw(load(path) as AudioStream) as AudioStreamWAV).data.size()
	check(bytes < 8 * 1000 * 1000, "48 loops: %d bytes" % bytes)


# Four cars between two steps want eight loops: two a picture.
func test_at_most_two_loops_start_in_one_picture() -> void:
	var engines := _engines()
	var session := _race(["lion", "cat", "bear", "dog"])
	for i in 4:
		_car(session, i).speed = 0.5 * _car(session, i).cruise
	engines.follow(session, false, 0, false)
	var playing: Array[int] = []
	for picture in 5:
		engines.step(0.0)
		var now := 0
		for i in 4:
			now += engines.sounding("p%d" % i).size()
		playing.append(now)
	eq(playing, [2, 4, 6, 8, 8] as Array[int], "loops after each picture")
	_end(engines)


# The files' loudness to the ear (A-weighted, from 180 Hz up, as sound-trial/s22/heard.py) of loops 4, 5 and 6: at
# cruising, between and boosting. With the game's own level of each loop added, the engines are alike at cruising
# (within 2 dB) and boosting is at most 5 dB over cruising.
func test_to_the_ear_the_engines_are_alike_and_boost_is_at_most_5_db_up() -> void:
	var heard_db: Dictionary[String, Array] = {
		"bear": [-24.3, -22.0, -21.1], "cat": [-24.0, -22.7, -22.0], "bunny": [-24.1, -22.4, -21.1],
		"dog": [-24.3, -17.3, -16.9], "frog": [-24.2, -22.4, -21.9], "elephant": [-24.4, -23.4, -23.0],
		"lion": [-24.2, -20.9, -18.8], "dino": [-24.1, -23.3, -23.0],
	}
	var shares: Array[float] = [1.0, 1.25, 1.5]
	var cruising: Array[float] = []
	for animal: String in heard_db:
		var levels: Array[float] = []
		for i in 3:
			var engines := _engines()
			_at(engines, _race([animal]), shares[i])
			var file_db: float = heard_db[animal][i]
			levels.append(file_db + linear_to_db(engines.sounding("p0")[0].volume_linear))
			_end(engines)
		cruising.append(levels[0])
		check(maxf(levels[1], levels[2]) - levels[0] <= 5.0, "%s boosting %.1f and %.1f, cruising %.1f" % [animal,
			levels[1], levels[2], levels[0]])
	check(cruising.max() - cruising.min() <= 2.0, "cruising %.1f to %.1f" % [cruising.min(), cruising.max()])
