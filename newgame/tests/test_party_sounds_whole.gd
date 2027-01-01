## A whole party of three games (Rally, Shape Race, Rally) from the lobby to the end with music, sounds, engines and
## the hosts on, and the same party with each switched off: everything that should be heard is, nothing else is, and
## nothing is left behind. No phone is connected, so the computer drives and the pieces are set by hand.
extends "res://tests/music_case.gd"

const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const EffectsList := preload("res://scripts/sound/effects_list.gd")
const HostsGate := preload("res://scripts/party/screens/hosts_gate.gd")
const HostsLoader := preload("res://tests/hosts_loader.gd")
const Boards := preload("res://tests/hosts_boards.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const TownState := preload("res://tests/town_state.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const STEP_S := FRAME_MS / 1000.0
const PLAYERS := 2
## The search for a match runs on a worker thread.
const MOST_WAITS := 400
## The events of the rules that a person's car makes heard, sent by hand: no car has to find a ramp.
const SENT: Array[RallyCar.Event] = [RallyCar.Event.BUMP, RallyCar.Event.WALL_BUMP, RallyCar.Event.TAKEOFF,
	RallyCar.Event.LANDING, RallyCar.Event.RELEASE_BOOST]

## By kind: how often it started; and the hosts' sentences, and in which game each started.
var _sounds: Dictionary[StringName, int] = {}
var _said: Array[String] = []
var _engines_heard := 0
var _music_heard := 0


func _init() -> void:
	super()
	EffectsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()
	HostsGate.default_loader = func() -> MusicLoader: return HostsLoader.new()
	HostsGate.default_exists = func(path: String) -> bool: return path.ends_with("-1.ogg")


func unmount() -> void:
	super()
	HostsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()
	HostsGate.default_exists = func(_path: String) -> bool: return false


func _session() -> RaceSession:
	return page.host.party_host.race.session


# One picture of everything: the host, the three sound players' time, and a frame for the gates to follow.
func _picture() -> void:
	page.host.picture(FRAME_MS)
	var effects := _gate().effects
	_gate().hosts.talk.step(STEP_S)
	effects.player.step(STEP_S)
	effects.engines.step(STEP_S)
	if page.host.party_host.race.session != null:
		for id: String in _session().sim.cars:
			_engines_heard += effects.engines.sounding(id).size()
	_music_heard += int(_gate().player.playing_path() != "")
	await tree.process_frame


func _until(done: Callable, what: String, most := MOST_PICTURES) -> void:
	for i in most:
		if done.call():
			return
		await _picture()
	check(false, what)


func _in_phase(phase: Party.Phase) -> void:
	await _until(func() -> bool: return _party().phase == phase, "came to %s" % Party.Phase.keys()[phase])


func _listen() -> void:
	var gate := _gate()
	gate.hosts.talk.set_process(false)
	gate.effects.player.set_process(false)
	gate.effects.engines.set_process(false)
	gate.effects.player.started.connect(
		func(kind: StringName, _path: String) -> void: _sounds[kind] = _sounds.get(kind, 0) + 1)
	gate.hosts.talk.started.connect(func(slug: String) -> void: _said.append(slug))


# What a person's car does in a race, which a computer standing in never makes heard.
func _drive_by_hand() -> void:
	var id: String = _session().players[0].id
	var car: RallyCar = _session().sim.cars[id]
	_session().set_away(id, false)
	_gate().effects.player.step(1.1)
	var events: Array[RallySimEvent] = []
	for kind in SENT:
		events.append(RallySimEvent.new(id, kind))
	page.host.party_host.race.happened.emit(events)
	car.bolts += 1
	# Written here: the rules reach a drift or the grass only after many steps of steering.
	car._drift_dir = Steer.Kind.LEFT
	car.edges.grass_side = 0.0
	await settle()
	_gate().effects.player.step(0.2)
	await settle()
	car._drift_dir = Steer.Kind.NONE
	car.edges.grass_side = 1.0
	await settle()
	car.edges.grass_side = 0.0
	_session().set_away(id, true)


func _rally(first: bool) -> void:
	await _in_phase(Party.Phase.GAME)
	for i in DRIVING_PICTURES:
		await _picture()
	if first:
		await _drive_by_hand()
	await _in_phase(Party.Phase.RESULTS)


func _shape() -> void:
	await _in_phase(Party.Phase.GAME)
	var shape := page.host.party_host.shape
	for i in MOST_WAITS:
		if shape.game_match != null:
			break
		OS.delay_msec(5)
		await _picture()
	check(shape.game_match != null, "the match is there")
	if shape.game_match == null:
		return
	var game_match := shape.game_match
	for i in PLAYERS:
		game_match.come_back(i)
	for i in 50:
		await _picture()
	Boards.place(game_match.boards[0], 0, 1)
	for i in 50:
		await _picture()
	Boards.place(game_match.boards[0], 0, game_match.boards[0].lies.size())
	await _in_phase(Party.Phase.RESULTS)
	for i in 80:
		await _picture()


# From a game's results through the reward to the next game's card, or to the end.
func _on_from_results(last: bool) -> void:
	_party().next_step()
	await _picture()
	eq(_party().phase, Party.Phase.REWARD, "the reward")
	TownState.run(page.town.view)
	await settle()
	# The winners' floors land one after the other; past the last one, and before the moment ends by itself.
	await _until(func() -> bool: return _party().reward_ms >= 4000, "the floors land")
	_party().next_step()
	await _picture()
	if last:
		eq(_party().phase, Party.Phase.END, "the end")
		return
	_party().next_step()
	await _picture()
	if _party().phase == Party.Phase.TEAMS:
		_party().next_step()
	await _in_phase(Party.Phase.CARD)


func _whole_party(sounds: int, music: int, voices: bool) -> void:
	_sounds.clear()
	_said.clear()
	_engines_heard = 0
	_music_heard = 0
	var nodes_before := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var choices := Choices.current()
	choices.sounds = sounds
	choices.volume = music
	choices.voices = voices
	players = PLAYERS
	await _to_card()
	_listen()
	_party().kinds = [Result.Game.RALLY, Result.Game.SHAPE_RACE, Result.Game.RALLY] as Array[int]
	_party().length = 3
	await _rally(true)
	await _on_from_results(false)
	await _shape()
	await _on_from_results(false)
	await _rally(false)
	await _on_from_results(true)
	page.ending.set_process(false)
	TownState.run(page.town.view)
	for i in 10:
		page.ending.advance(0.5)
		await _picture()
	# Every sound is over and nobody talks, long after the end.
	_gate().hosts.talk.step(30.0)
	_gate().hosts.talk.step(30.0)
	_gate().effects.player.step(30.0)
	var left := 0
	for kind: StringName in EffectsList.FILES:
		left += _gate().effects.player.sounding(kind).size()
	eq([left, _gate().hosts.talk.talking()], [0, false], "nothing sounds on")
	unmount()
	await settle()
	await settle()
	eq(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), nodes_before, "no node is left")
	eq(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), orphans_before, "nor an orphan")


func _kinds_not_heard() -> Array[StringName]:
	var out: Array[StringName] = []
	for kind: StringName in EffectsList.FILES:
		if not _sounds.has(kind):
			out.append(kind)
	return out


func _times(slug: String) -> int:
	return _said.count(slug)


func _wins() -> int:
	return _said.filter(func(slug: String) -> bool: return slug.ends_with("-wins")).size()


func _both_games_lines() -> void:
	eq([_times("man-go"), _wins()], [2, 2], "both Rallies: %s" % [_said])
	eq([_times("man-ready-set-build"), _times("man-they-did-it")], [1, 1], "the Shape Race: %s" % [_said])


func test_with_everything_on() -> void:
	await _whole_party(60, 60, true)
	eq(_kinds_not_heard(), [] as Array[StringName], "every kind of sound")
	check(_engines_heard > 0, "engines")
	check(_music_heard > 0, "music")
	_both_games_lines()


func test_with_sounds_at_nothing() -> void:
	await _whole_party(0, 60, true)
	eq([_sounds.size(), _engines_heard], [0, 0], "no sound and no engine")
	check(_music_heard > 0, "music")
	_both_games_lines()


func test_with_music_at_nothing() -> void:
	await _whole_party(60, 0, true)
	eq(_music_heard, 0, "no music")
	eq(_kinds_not_heard(), [] as Array[StringName], "every kind of sound")
	check(_engines_heard > 0, "engines")
	_both_games_lines()


func test_with_the_voices_off() -> void:
	await _whole_party(60, 60, false)
	eq(_said, [] as Array[String], "not a word")
	eq(_kinds_not_heard(), [] as Array[StringName], "every kind of sound")
	check(_engines_heard > 0, "engines")
