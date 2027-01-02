## The sound effects' player and bag: every sound of a kind comes once before one comes again, two tire sounds at most,
## one gravel loop, quiet in a pause and in the background, and a file that is not there is left out.
extends "res://tests/case.gd"

const Bag := preload("res://scripts/sound/sound_bag.gd")
const Player := preload("res://scripts/sound/effects_player.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")


## Every file is there at once as one second of silence, or none is.
class FakeLoader extends MusicLoader:
	var there := true
	var asked: Array[String] = []

	func start(path: String) -> void:
		asked.append(path)

	func state(_path: String) -> State:
		return State.READY if there else State.FAILED

	func take(_path: String) -> AudioStream:
		var wave := AudioStreamWAV.new()
		wave.mix_rate = 8000
		var bytes := PackedByteArray()
		bytes.resize(8000)
		wave.data = bytes
		wave.format = AudioStreamWAV.FORMAT_8_BITS
		return wave


func _player(there := true) -> Player:
	var out := Player.new()
	var fake := FakeLoader.new()
	fake.there = there
	out.loader = fake
	tree.root.add_child(out)
	out.set_process(false)
	out.set_volume(60)
	out.load_ahead()
	out.step(0.0)
	return out


## A drift held for the 0.15 s before its sound starts.
func _drifts(player: Player, car: String) -> void:
	player.drift(car, true)
	player.step(0.15)
	player.drift(car, true)


func _end(player: Player) -> void:
	tree.root.remove_child(player)
	player.free()


# 200 draws of 4: 50 whole bags, each with all four, and no number twice in a row, also across two bags.
func test_the_bag_gives_each_once_and_never_the_same_twice_in_a_row() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bag := Bag.new(4, rng)
	var drawn: Array[int] = []
	for i in 200:
		drawn.append(bag.next())
	var whole := 0
	for i in 50:
		var part := drawn.slice(i * 4, i * 4 + 4)
		part.sort()
		whole += int(part == [0, 1, 2, 3])
	eq(whole, 50, "bags with every one")
	var twice := 0
	for i in range(1, 200):
		twice += int(drawn[i] == drawn[i - 1])
	eq(twice, 0, "the same twice in a row")


func test_each_kind_plays_once_on_the_effects_bus() -> void:
	for kind: StringName in [&"firework", &"firework_crackle", &"firework_rain", &"firework_finale",
			&"crowd_crown", &"crowd_trophy", &"crowd_finish", &"crowd_opening"]:
		var player := _player()
		player.play(kind)
		var voices := player.sounding(kind)
		eq(voices.size(), 1, str(kind))
		if not voices.is_empty():
			eq(voices[0].bus, &"Effects", str(kind) + " bus")
		player.step(1.1)
		eq(player.sounding(kind).size(), 0, str(kind) + " is let go at its end")
		_end(player)


# Beside the music's 60%: fireworks and the crown's crowd as loud, other crowds 6 dB, tires 10, gravel 20 lower.
func test_the_levels() -> void:
	var player := _player()
	var wanted: Dictionary[StringName, float] = {&"firework": 0.0, &"firework_crackle": 0.0,
		&"firework_rain": 0.0, &"firework_finale": 0.0, &"crowd_crown": 0.0,
		&"crowd_trophy": -6.0, &"crowd_finish": -6.0, &"crowd_opening": -6.0}
	for kind in wanted:
		player.play(kind)
		var voices := player.sounding(kind)
		check(not voices.is_empty() and absf(voices[0].volume_db - wanted[kind]) < 0.01, str(kind))
	_drifts(player, "a")
	player.gravel(true)
	player.step(0.3)
	var tire :=player.sounding(&"tire")
	check(not tire.is_empty() and absf(tire[0].volume_db + 10.0) < 0.01, "tire")
	var stones := player.sounding(&"gravel")
	check(not stones.is_empty() and absf(stones[0].volume_db + 20.0) < 0.01, "gravel")
	var bus := AudioServer.get_bus_index("Effects")
	check(bus >= 0 and absf(AudioServer.get_bus_volume_linear(bus) - 0.6) < 0.001, "the bus at the music's 60%")
	_end(player)


func test_two_tires_at_most() -> void:
	var player := _player()
	for i in 2:
		for car: String in ["a", "b", "c"]:
			player.drift(car, true)
		player.step(0.15)
	player.drift("a", true)
	eq(player.sounding(&"tire").size(), 2, "three cars drift")
	_end(player)


# The fade takes 0.12 s.
func test_a_drift_that_ends_fades() -> void:
	var player := _player()
	_drifts(player, "a")
	player.step(0.3)
	player.drift("a", false)
	player.step(0.06)
	var voices := player.sounding(&"tire")
	eq(voices.size(), 1, "still there half way")
	if not voices.is_empty():
		check(voices[0].volume_linear < 0.2 and voices[0].volume_linear > 0.1, "half as loud")
	player.step(0.07)
	eq(player.sounding(&"tire").size(), 0, "gone")
	_end(player)


# The sound is 1 s long: 0.12 s before its end the next one starts over it.
func test_a_long_drift_goes_on_with_another() -> void:
	var player := _player()
	_drifts(player, "a")
	player.step(0.87)
	var first := player.sounding(&"tire")
	player.step(0.02)
	eq(player.sounding(&"tire").size(), 2, "crossing")
	player.step(0.12)
	var after := player.sounding(&"tire")
	eq(after.size(), 1, "one again")
	check(not after.is_empty() and not first.is_empty() and after[0] != first[0], "another voice")
	_end(player)


# The fades take 0.2 s.
func test_one_gravel_loop_fades_in_and_out() -> void:
	var player := _player()
	player.gravel(true)
	player.step(0.1)
	player.gravel(true)
	var voices := player.sounding(&"gravel")
	eq(voices.size(), 1, "one loop")
	if not voices.is_empty():
		check(voices[0].volume_linear > 0.04 and voices[0].volume_linear < 0.06, "half way in")
	player.step(2.0)
	eq(player.sounding(&"gravel").size(), 1, "it goes on past the file's length")
	player.gravel(false)
	player.step(0.21)
	eq(player.sounding(&"gravel").size(), 0, "gone")
	_end(player)


func test_a_pause_stops_tires_and_gravel() -> void:
	var player := _player()
	_drifts(player, "a")
	player.gravel(true)
	player.step(0.1)
	player.hold(true)
	player.drift("a", true)
	player.gravel(true)
	eq(player.sounding(&"tire").size() + player.sounding(&"gravel").size(), 0, "paused")
	player.hold(false)
	_drifts(player, "a")
	eq(player.sounding(&"tire").size(), 1, "going on")
	_end(player)


func test_the_background_is_silent_and_so_are_sounds_at_nothing() -> void:
	var player := _player()
	player.play(&"firework")
	player.set_away(true)
	var voices := player.sounding(&"firework")
	check(not voices.is_empty() and voices[0].stream_paused, "held")
	var bus := AudioServer.get_bus_index("Effects")
	check(bus >= 0 and AudioServer.is_bus_mute(bus), "muted")
	player.step(5.0)
	eq(player.sounding(&"firework").size(), 1, "no time passes away")
	player.set_away(false)
	check(bus >= 0 and not AudioServer.is_bus_mute(bus), "back")
	player.set_volume(0)
	eq(player.sounding(&"firework").size(), 0, "off")
	player.play(&"firework")
	eq(player.sounding(&"firework").size(), 0, "nothing starts")
	_end(player)


# 4 dB down while a crowd or fireworks play, back in 0.5 s.
func test_the_music_s_dip_comes_back() -> void:
	var player := _player()
	_drifts(player, "a")
	player.step(0.1)
	eq(player.duck_db(), 0.0, "a tire leaves the music")
	player.play(&"crowd_finish")
	player.step(0.1)
	eq(player.duck_db(), -4.0, "down")
	player.step(0.9)
	player.step(0.25)
	check(absf(player.duck_db() + 2.0) < 0.01, "half way back: %f" % player.duck_db())
	player.step(0.25)
	eq(player.duck_db(), 0.0, "back")
	_end(player)


func test_a_fade_ends_a_crowd() -> void:
	var player := _player()
	player.play(&"crowd_opening")
	eq(player.sounding(&"crowd_opening").size(), 1, "it plays")
	player.fade_out(&"crowd_opening", 0.2)
	player.step(0.21)
	eq(player.sounding(&"crowd_opening").size(), 0, "gone")
	_end(player)


func test_a_file_that_is_not_there_is_left_out() -> void:
	var player := _player(false)
	player.play(&"firework")
	_drifts(player, "a")
	player.gravel(true)
	player.step(0.1)
	eq(player.sounding(&"firework").size(), 0, "nothing")
	eq((player.loader as FakeLoader).asked.size(), 42, "all 42 files were asked for")
	_end(player)


# The real files, by the briefs: 8 fireworks (3 balls, 2 crackles, 2 rains, 1 finale), 3 tires, 2 gravels, 4 + 6 + 4 + 4 crowds, and the race's 11 short ones.
func test_the_sounds_and_their_credits_go_into_both_exports() -> void:
	var player := _player()
	for path: String in (player.loader as FakeLoader).asked:
		check(ResourceLoader.exists(path), path)
	eq((player.loader as FakeLoader).asked.size(), 42, "files")
	_end(player)
	var presets := ConfigFile.new()
	eq(presets.load("res://export_presets.cfg"), OK, "read")
	for section: String in ["preset.0", "preset.1"]:
		var filter: String = presets.get_value(section, "include_filter", "")
		for file: String in ["assets/sounds/CREDITS.md", "assets/voices/CREDITS.md"]:
			check(filter.split(",").has(file), "%s carries %s" % [section, file])
	var voices := FileAccess.get_file_as_string("res://assets/voices/CREDITS.md")
	check(voices.contains("Qwen3-TTS") and voices.contains("dots.tts"), "the voices' models")
	var text := FileAccess.get_file_as_string("res://assets/sounds/CREDITS.md")
	check(text.contains("Sound effects computed for this game"), "the computed ones")
	check(text.contains("Stable Audio 3 (Stability AI)"), "the generated ones")


func test_the_app_going_into_the_background_silences_the_effects() -> void:
	var player := _player()
	player.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var bus := AudioServer.get_bus_index("Effects")
	check(bus >= 0 and AudioServer.is_bus_mute(bus), "muted")
	player.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(bus >= 0 and not AudioServer.is_bus_mute(bus), "heard again")
	player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(bus >= 0 and AudioServer.is_bus_mute(bus), "muted without the focus")
	player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(bus >= 0 and not AudioServer.is_bus_mute(bus), "heard with it")
	_end(player)


func test_the_bus_stands_at_the_sounds_loudness() -> void:
	var player := _player()
	var bus := AudioServer.get_bus_index("Effects")
	# Down from the helper's 60 too, and back from nothing.
	for percent: int in [20, 40, 60, 100, 0, 20]:
		player.set_volume(percent)
		var level := AudioServer.get_bus_volume_linear(bus)
		check(absf(level - percent / 100.0) < 0.001, "at %d: %f" % [percent, level])
	_end(player)


# They would be heard on the way back, long after their moment.
func test_a_moment_asked_for_in_the_background_is_dropped() -> void:
	var player := _player()
	player.set_away(true)
	for kind: StringName in [&"firework", &"crowd_crown", &"crowd_trophy"]:
		player.play(kind)
	player.set_away(false)
	eq(player.sounding(&"firework").size() + player.sounding(&"crowd_crown").size()
		+ player.sounding(&"crowd_trophy").size(), 0, "nothing plays late")
	_end(player)


func test_each_start_is_told_with_its_file() -> void:
	var player := _player()
	var told: Array[String] = []
	player.started.connect(func(kind: StringName, path: String) -> void:
		told.append("%s %s" % [kind, path.get_file()]))
	player.play(&"firework_finale")
	eq(told, ["firework_finale firework-finale-1.ogg"] as Array[String], "told")
	_end(player)


# Rest: what moves with the cars fades (tires 0.12 s, gravel 0.2 s), a crowd goes on. Stop: everything goes.
func test_rest_ends_what_moves_and_stop_all_ends_everything() -> void:
	var player := _player()
	_drifts(player, "a")
	player.gravel(true)
	player.play(&"crowd_finish")
	player.step(0.3)
	player.rest()
	player.step(0.25)
	eq(player.sounding(&"tire").size() + player.sounding(&"gravel").size(), 0, "at rest")
	eq(player.sounding(&"crowd_finish").size(), 1, "the crowd goes on")
	player.stop_all()
	eq(player.sounding(&"crowd_finish").size(), 0, "stopped")
	eq(player.find_children("*", "AudioStreamPlayer", false, false).filter(
		func(node: Node) -> bool: return not node.is_queued_for_deletion()).size(), 0, "no player left")
	_end(player)
