## The sounds joined: the Voices row turns the hosts off and on at once, "Sounds" drives effects and engines but not
## the hosts, the dips under a crowd and a sentence do not add up on the music, and the engines make room for a sentence.
extends "res://tests/music_case.gd"

const HostsGate := preload("res://scripts/party/screens/hosts_gate.gd")
const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const EffectsList := preload("res://scripts/sound/effects_list.gd")
const Engines := preload("res://scripts/sound/engine_sounds.gd")
const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const HostsLoader := preload("res://tests/hosts_loader.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")


func _init() -> void:
	super()
	HostsGate.default_loader = func() -> MusicLoader: return HostsLoader.new()
	HostsGate.default_exists = func(path: String) -> bool: return path.ends_with("-1.ogg")
	EffectsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()


func unmount() -> void:
	super()
	HostsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()
	HostsGate.default_exists = func(_path: String) -> bool: return false


func _talk() -> Talk:
	return _gate().hosts.talk


func _sentence() -> void:
	_talk().say(Moment.new(Line.new("man-go"), Moment.Rank.WIN))


func _follow() -> void:
	_gate().follow(page.host, false)


# A race past its count, with nobody's phone here: the computer stands in and every engine is heard.
func _in_race() -> void:
	await _to_card()
	_talk().set_process(false)
	_gate().effects.engines.set_process(false)
	await _to_phase(Party.Phase.GAME)
	for i in DRIVING_PICTURES:
		page.host.picture(FRAME_MS)
		_talk().step(FRAME_MS / 1000.0)
		_gate().effects.engines.step(FRAME_MS / 1000.0)
	await settle()
	_talk().forget()
	_talk().step(1.0)
	_follow()


# The whole engine, both of its loops together: one alone may be the one that only just comes in, at next to nothing.
func _engine_level() -> float:
	var session: RaceSession = page.host.party_host.race.session
	var power := 0.0
	for node in _gate().effects.engines.sounding(session.players[0].id):
		power += node.volume_linear * node.volume_linear
	return sqrt(power)


func test_the_voices_row_stops_the_sentence_and_lets_them_talk_again() -> void:
	await _open_page()
	page.title.main.pressed.emit()
	await settle()
	await _tap("Settings")
	await _tap("Sound")
	_talk().set_process(false)
	_sentence()
	check(_talk().talking(), "talking")
	await _tap("music_voices_value")
	await settle()
	eq([_words("voices"), _talk().talking()], ["Off", false], "off in mid-sentence")
	_sentence()
	eq(_talk().talking(), false, "and none starts")
	await _tap("music_voices_value")
	await settle()
	_talk().step(4.0)
	_sentence()
	eq([_words("voices"), _talk().talking()], ["On", true], "on again")


func test_with_sounds_and_music_at_nothing_the_hosts_are_at_full() -> void:
	Choices.current().sounds = 0
	Choices.current().volume = 0
	await _in_race()
	_sentence()
	check(_talk().talking(), "they talk")
	var voices := AudioServer.get_bus_index("Voices")
	eq([AudioServer.get_bus_volume_linear(voices), AudioServer.is_bus_mute(voices)], [1.0, false], "at full")
	eq(_engine_level(), 0.0, "no engine")


func test_music_at_nothing_leaves_the_engines_and_sounds_moves_their_bus() -> void:
	Choices.current().volume = 0
	Choices.current().sounds = 80
	await _in_race()
	check(_engine_level() > 0.0, "the engine is heard")
	var bus := AudioServer.get_bus_index("Effects")
	check(absf(AudioServer.get_bus_volume_linear(bus) - 0.8) < 0.001, "the engines' bus at 80 %")


# The effects dip the music 4 dB and the hosts 5 dB: together it goes down by the deeper, 5, never by 9.
func test_a_crowd_and_a_sentence_together_dip_the_music_by_the_deeper_only() -> void:
	await _in_race()
	_gate().effects.player.set_process(false)
	# Past every crowd of the race, and the half second their dip takes to come back.
	_gate().effects.player.step(30.0)
	_gate().effects.player.step(1.0)
	_follow()
	var before := _bus_level()
	_gate().effects.player.play(EffectsList.FIREWORK)
	_gate().effects.player.step(0.0)
	_sentence()
	_talk().step(0.1)
	_follow()
	var ratio_db := linear_to_db(_bus_level() / before)
	check(absf(ratio_db - -5.0) < 0.01, "down 5 dB, got %s" % ratio_db)


func test_the_engines_go_3_db_down_under_a_sentence_and_come_back() -> void:
	await _in_race()
	var engines := _gate().effects.engines
	engines.step(0.0)
	var before := _engine_level()
	check(before > 0.0, "the engine is heard")
	_sentence()
	_talk().step(0.1)
	_follow()
	engines.step(0.0)
	var ratio_db := linear_to_db(_engine_level() / before)
	check(absf(ratio_db - -3.0) < 0.01, "down 3 dB, got %s" % ratio_db)
	_talk().step(1.0)
	_talk().step(0.6)
	_follow()
	engines.step(0.0)
	check(absf(_engine_level() - before) < 0.001, "back")
