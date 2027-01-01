## The player: one piece at a time, a cross-fade of 0.6 s, a loop, the "Music" bus and its loudness. The pieces are
## tones made here; the test steps the time.
extends "res://tests/case.gd"

const Player := preload("res://scripts/sound/music_player.gd")
const FakeLoader := preload("res://tests/fake_music_loader.gd")
const Voice := preload("res://scripts/sound/music_voice.gd")

var player: Player
var loader: FakeLoader


func unmount() -> void:
	super()
	player = null


func _make() -> void:
	player = Player.new()
	loader = FakeLoader.new()
	player.loader = loader
	await mount(player, Vector2i(100, 100))
	player.set_process(false)
	player.set_volume(60)


## Steps the player, a tenth of a second at a time.
func _pass(seconds: float) -> void:
	for i in roundi(seconds * 10):
		player.step(0.1)


## The stream players that hold a piece, the newest last.
func _voices() -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for child: Node in player.get_children():
		var voice := child as AudioStreamPlayer
		if voice != null and voice.stream != null and not voice.is_queued_for_deletion():
			out.append(voice)
	return out


func _bus_level() -> float:
	var bus := AudioServer.get_bus_index("Music")
	return -1.0 if bus < 0 else AudioServer.get_bus_volume_linear(bus)


func test_nothing_is_loaded_until_a_piece_is_wanted() -> void:
	await _make()
	_pass(1.0)
	eq(loader.asked, [] as Array[String], "asked")
	eq(_voices().size(), 0, "voices")


func test_a_wanted_piece_loads_and_plays_on_the_music_bus_under_master() -> void:
	await _make()
	player.want("tone_a", 0.25)
	_pass(1.0)
	eq(loader.asked, ["tone_a"] as Array[String], "asked once")
	eq(player.playing_path(), "tone_a", "playing")
	var voices := _voices()
	eq(voices.size(), 1, "voices")
	if voices.size() != 1:
		return
	eq(String(voices[0].bus), "Music", "bus")
	check(voices[0].playing, "it plays")
	var bus := AudioServer.get_bus_index("Music")
	check(bus >= 0, "the Music bus is there")
	if bus >= 0:
		eq(String(AudioServer.get_bus_send(bus)), "Master", "under Master")


## 0.25 s at 8000 samples a second is sample 2000; the tone is 8000 samples long.
func test_a_piece_loops_from_its_loop_point_to_its_end() -> void:
	await _make()
	player.want("tone_a", 0.25)
	_pass(1.0)
	var voices := _voices()
	if voices.size() != 1:
		check(false, "no voice")
		return
	var tone := voices[0].stream as AudioStreamWAV
	eq(tone.loop_mode, AudioStreamWAV.LOOP_FORWARD, "loops")
	eq(tone.loop_begin, 2000, "from")
	eq(tone.loop_end, 8000, "to")


## Halfway through 0.6 s each of the two stands at half; after it only the new one is left.
func test_a_new_piece_cross_fades_in_0_6_s_and_the_old_one_is_let_go() -> void:
	await _make()
	player.want("tone_a")
	_pass(1.0)
	player.want("tone_b")
	_pass(0.3)
	var voices := _voices()
	eq(voices.size(), 2, "both while fading")
	if voices.size() == 2:
		check(absf(voices[0].volume_linear - 0.5) < 0.01, "old at half: %f" % voices[0].volume_linear)
		check(absf(voices[1].volume_linear - 0.5) < 0.01, "new at half: %f" % voices[1].volume_linear)
	_pass(0.4)
	voices = _voices()
	eq(voices.size(), 1, "one piece in memory")
	if voices.size() == 1:
		check(absf(voices[0].volume_linear - 1.0) < 0.01, "the new one is full: %f" % voices[0].volume_linear)
	eq(player.playing_path(), "tone_b", "playing")


func test_the_old_piece_goes_on_while_the_new_one_loads() -> void:
	await _make()
	player.want("tone_a")
	_pass(1.0)
	loader.holding = true
	player.want("tone_b")
	_pass(2.0)
	eq(player.playing_path(), "tone_a", "still the old one")
	var voices := _voices()
	check(voices.size() == 1 and absf(voices[0].volume_linear - 1.0) < 0.01, "at full")
	loader.holding = false
	_pass(1.0)
	eq(player.playing_path(), "tone_b", "then the new one")


## A request the thread was given is always collected, or the engine keeps the piece.
func test_a_piece_no_longer_wanted_while_loading_is_collected_and_never_played() -> void:
	await _make()
	player.want("tone_a")
	_pass(1.0)
	loader.holding = true
	player.want("tone_b")
	_pass(0.2)
	player.want("tone_a")
	loader.holding = false
	_pass(1.0)
	eq(player.playing_path(), "tone_a", "playing")
	check(loader.taken.has("tone_b"), "collected")
	eq(_voices().size(), 1, "voices")
	eq(loader.asked, ["tone_a", "tone_b"] as Array[String], "the playing one is not asked again")


func test_the_same_piece_wanted_again_goes_on() -> void:
	await _make()
	player.want("tone_a")
	_pass(1.0)
	player.want("tone_a")
	_pass(1.0)
	eq(loader.asked, ["tone_a"] as Array[String], "asked once")


## Left at 0.5 s in and wanted again 29 s after: it goes on there. 31 s after: from the start. The wait begins when
## the other piece takes over, one step after it was wanted.
func test_a_piece_left_less_than_30_s_ago_goes_on_where_it_was() -> void:
	await _make()
	player.position_of = func(_voice: AudioStreamPlayer) -> float: return 0.5
	player.want("tone_a")
	_pass(1.0)
	player.want("tone_b")
	_pass(29.0)
	player.want("tone_a")
	_pass(1.0)
	eq(_started_at(), 0.5, "29 s away")
	player.want("tone_b")
	_pass(31.0)
	player.want("tone_a")
	_pass(1.0)
	eq(_started_at(), 0.0, "31 s away")


## The same piece left at 0.5 s and wanted again 1 s later: a game's piece is asked to start from its beginning, so
## it does not go on where it was. Without the last argument it would go on at 0.5 s.
func test_a_piece_wanted_from_its_start_starts_at_0_s_even_when_left_recently() -> void:
	await _make()
	player.position_of = func(_voice: AudioStreamPlayer) -> float: return 0.5
	player.want("tone_a")
	_pass(1.0)
	player.want("tone_b")
	_pass(1.0)
	player.want("tone_a", 0.0, "", null, true)
	_pass(1.0)
	eq(_started_at(), 0.0, "from its start")


## Where the newest voice was started, in seconds.
func _started_at() -> float:
	var voices := _voices()
	if voices.is_empty():
		return -1.0
	var voice := voices[voices.size() - 1] as Voice
	return voice.from_s


func test_wanting_silence_fades_out_and_lets_the_piece_go() -> void:
	await _make()
	player.want("tone_a")
	_pass(1.0)
	player.want("")
	_pass(0.3)
	var voices := _voices()
	check(voices.size() == 1 and absf(voices[0].volume_linear - 0.5) < 0.01, "half way out")
	_pass(0.4)
	eq(_voices().size(), 0, "nothing loaded")
	eq(player.playing_path(), "", "nothing playing")


func test_off_drops_everything_at_once_and_loads_nothing() -> void:
	await _make()
	player.want("tone_a")
	_pass(1.0)
	player.set_volume(0)
	player.step(0.0)
	eq(_voices().size(), 0, "nothing loaded")
	player.want("tone_b")
	_pass(1.0)
	eq(loader.asked, ["tone_a"] as Array[String], "nothing more is loaded")
	player.set_volume(20)
	_pass(1.0)
	eq(player.playing_path(), "tone_b", "on again: what is wanted now")


func test_the_bus_stands_at_the_chosen_loudness() -> void:
	await _make()
	check(absf(_bus_level() - 0.6) < 0.001, "60%%: %f" % _bus_level())
	player.set_volume(100)
	check(absf(_bus_level() - 1.0) < 0.001, "100%%: %f" % _bus_level())


## 30% of the chosen 60% is 18%.
func test_paused_the_music_is_at_30_percent_of_its_loudness() -> void:
	await _make()
	player.set_quiet(true)
	check(absf(_bus_level() - 0.18) < 0.001, "quieter: %f" % _bus_level())
	player.set_quiet(false)
	check(absf(_bus_level() - 0.6) < 0.001, "as before: %f" % _bus_level())


func test_in_the_background_it_is_silent_and_goes_on_after() -> void:
	await _make()
	player.want("tone_a")
	_pass(1.0)
	player.set_away(true)
	var bus := AudioServer.get_bus_index("Music")
	check(bus >= 0 and AudioServer.is_bus_mute(bus), "muted")
	var voices := _voices()
	check(voices.size() == 1 and voices[0].stream_paused, "held")
	player.set_away(false)
	check(bus >= 0 and not AudioServer.is_bus_mute(bus), "heard again")
	voices = _voices()
	check(voices.size() == 1 and not voices[0].stream_paused, "goes on")


func test_the_app_going_into_the_background_silences_it() -> void:
	await _make()
	player.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var bus := AudioServer.get_bus_index("Music")
	check(bus >= 0 and AudioServer.is_bus_mute(bus), "muted")
	player.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(bus >= 0 and not AudioServer.is_bus_mute(bus), "heard again")


## The broken piece is reported once and not tried again every picture; the old one stops.
func test_a_piece_that_cannot_load_is_asked_for_once() -> void:
	await _make()
	loader.broken = ["tone_x"]
	player.want("tone_x")
	_pass(2.0)
	eq(loader.asked, ["tone_x"] as Array[String], "asked")
	eq(_voices().size(), 0, "voices")


## 60% turned down by 4 dB: 0.6 * 10^(-4/20) = 0.6 * 0.631 = 0.3786.
func test_the_music_is_turned_down_by_the_duck_and_comes_back() -> void:
	await _make()
	player.set_duck(-4.0)
	check(absf(_bus_level() - 0.3786) < 0.001, "ducked: %f" % _bus_level())
	player.set_duck(0.0)
	check(absf(_bus_level() - 0.6) < 0.001, "back: %f" % _bus_level())
