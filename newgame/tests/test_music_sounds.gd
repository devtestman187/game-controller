## "Sounds" and "Voices" beside the music on Settings' "Sound" page: their own loudness and switch, saved in the same
## file, the effects following "Sounds" alone, and one short sound at each new loudness.
extends "res://tests/music_case.gd"

const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const Player := preload("res://scripts/sound/effects_player.gd")
const CREDITS: Array[String] = ["Music made with ACE Music - acemusic.ai",
	"Hosts' voices made with AI: Qwen3-TTS and dots.tts"]

## Each sound's kind, in the order the sounds started.
var _told: Array[String] = []


func _init() -> void:
	super()
	EffectsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()


func _effects() -> Player:
	return _gate().effects.player


func _listen() -> void:
	_told.clear()
	_effects().started.connect(func(kind: StringName, _path: String) -> void: _told.append(String(kind)))


func _open_sound(kind := Page.Kind.BIG) -> void:
	await _open_page(kind)
	await _tap("Settings")
	await _tap("Sound")
	_listen()


func _effects_level() -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Effects"))


func _saved(text: String) -> Choices:
	var path := run_path("music_sounds.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return Choices.load_from(path)


func test_a_save_from_before_has_sounds_at_60_and_voices_on() -> void:
	var old := _saved("{\"version\": 1, \"volume\": 20}")
	eq([old.volume, old.sounds, old.voices], [20, 60, true], "music, sounds, voices")
	var strange := _saved("{\"version\": 1, \"sounds\": 55, \"voices\": \"no\"}")
	eq([strange.sounds, strange.voices], [60, true], "neither a step nor a switch")


func test_sounds_and_voices_are_there_at_the_next_start() -> void:
	var choices := _saved("{\"version\": 1}")
	var list := MusicList.shared()
	choices.step("sounds", 1, list)
	choices.step("voices", -1, list)
	eq(choices.save(), OK, "saved")
	var again := Choices.load_from(choices.path)
	eq([again.volume, again.sounds, again.voices], [60, 80, false], "music, sounds, voices")
	again.step("voices", 1, list)
	eq(again.voices, true, "on again")


func test_the_page_is_called_sound_and_has_five_rows_and_the_credits() -> void:
	await _open_sound()
	eq((_seen("Title") as Label).text, "Sound", "title")
	var names: Array[String] = []
	var tops: Array[Vector2] = []
	for key: String in ["volume", "sounds", "voices", "rally", "shape"]:
		var label := _seen("music_%s_name" % key) as Label
		names.append("" if label == null else label.text)
		var row := _seen("music_" + key)
		tops.append(Vector2.ZERO if row == null else row.global_position)
	eq(names, ["Music", "Sounds", "Voices", "Rally music", "Shape Race music"] as Array[String], "names")
	eq([_words("sounds"), _words("voices")], ["60%", "On"], "choices")
	check(tops[1].y > tops[0].y and tops[2].y > tops[1].y and tops[4].y > tops[3].y, "order: %s" % [tops])
	var credits: Array[String] = []
	var bottom := maxf((_seen("music_voices") as Control).get_global_rect().end.y,
		(_seen("music_shape") as Control).get_global_rect().end.y)
	for key: String in ["Credit", "VoicesCredit"]:
		var label := _seen(key) as Label
		credits.append("" if label == null else label.text)
		if label != null:
			var rect := label.get_global_rect()
			check(rect.position.y >= bottom, "%s is under what stands above it" % key)
			check(label.get_viewport_rect().encloses(rect), "%s is whole: %s" % [key, rect])
			bottom = rect.end.y
	eq(credits, CREDITS, "the credits")


func test_the_remote_goes_down_through_the_rows_in_order() -> void:
	await _open_sound()
	var seen: Array[String] = [_focus_name()]
	for i in 5:
		await _key(KEY_DOWN)
		seen.append(_focus_name())
	eq(seen, ["music_volume_value", "music_sounds_value", "music_voices_value", "music_rally_value",
		"music_shape_value", "music_shape_value"] as Array[String], "down")
	for i in 5:
		await _key(KEY_UP)
	eq(_focus_name(), "Back", "up")


func test_voices_go_off_and_on_by_arrows_and_by_a_press() -> void:
	await _open_sound()
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_LEFT)
	eq(_words("voices"), "Off", "left")
	await _key(KEY_RIGHT)
	eq(_words("voices"), "On", "right")
	await _tap("music_voices_value")
	eq(_words("voices"), "Off", "a press")
	eq(Choices.load_from(Choices.default_path).voices, false, "saved")
	await _tap("music_voices_value")
	eq(_words("voices"), "On", "and another")


# 60 % and one step more is 80 %, and the bus stands there.
func test_a_new_loudness_of_sounds_is_heard_as_one_bolt() -> void:
	await _open_sound()
	await settle()
	eq(_told, [] as Array[String], "nothing by itself")
	await _tap("music_sounds_plus")
	await settle()
	eq(_told, ["bolt"] as Array[String], "one bolt")
	check(absf(_effects_level() - 0.8) < 0.001, "at 80 %%: %f" % _effects_level())
	eq(_effects().sounding(&"bolt").size(), 1, "it is not stopped at once")
	_effects().step(1.1)
	_told.clear()
	await _tap("music_sounds_minus")
	await settle()
	eq(_told, ["bolt"] as Array[String], "down too")


## Settings also opens over the lobby, where the gate listens to the party and no race is on the screen.
func test_the_bolt_goes_on_in_the_lobby() -> void:
	await _open_page()
	page.title.main.pressed.emit()
	await settle()
	_listen()
	Choices.current().step("sounds", 1, MusicList.shared())
	await settle()
	await settle()
	eq(_told, ["bolt"] as Array[String], "one bolt")
	eq(_effects().sounding(&"bolt").size(), 1, "not cut by the next picture")


func test_sounds_turned_off_and_other_rows_play_none() -> void:
	await _open_sound()
	await _tap("music_volume_plus")
	await _tap("music_voices_minus")
	await settle()
	eq(_told, [] as Array[String], "other rows")
	# 60, 40, 20 and Off: two bolts and silence.
	for i in 3:
		await _tap("music_sounds_minus")
		_effects().step(1.1)
	await settle()
	eq(_told, ["bolt", "bolt"] as Array[String], "none at Off")


func test_music_at_off_leaves_the_sounds_on() -> void:
	Choices.current().volume = 0
	await _to_card()
	_listen()
	await _to_phase(Party.Phase.GAME)
	check(_told.size() > 0, "the race is heard")


func test_sounds_at_off_silence_the_race_and_leave_the_music() -> void:
	Choices.current().sounds = 0
	await _to_card()
	_listen()
	await _to_phase(Party.Phase.GAME)
	eq(_told, [] as Array[String], "nothing")
	eq((_effects().loader as FakeLoader).asked.size(), 0, "nothing loaded")
	check(await _plays() != "", "the music plays")
