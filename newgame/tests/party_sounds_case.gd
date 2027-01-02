## Base of the whole parties with every sound: three games (Rally, Shape Race, Rally) from the lobby to the end with
## music, sounds, engines and the hosts as a test sets them, what was heard, and that nothing is left behind. No phone
## is connected: the computer drives the first Rally to its line, rally_end.gd ends the other one after a while, and
## the pieces are set by hand.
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
const RallyEnd := preload("res://tests/rally_end.gd")

const STEP_S := FRAME_MS / 1000.0
const PLAYERS := 2
## The search for a match runs on a worker thread.
const MOST_WAITS := 400
## The events of the rules that a person's car makes heard, sent by hand: no car has to find a ramp.
const SENT: Array[RallyCar.Event] = [RallyCar.Event.BUMP, RallyCar.Event.WALL_BUMP, RallyCar.Event.TAKEOFF,
	RallyCar.Event.LANDING, RallyCar.Event.RELEASE_BOOST]

## By kind: how often it started; the hosts' sentences; and the pictures in which an engine and the music played.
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
	else:
		await _end_race()
	await _in_phase(Party.Phase.RESULTS)


# The Rally that is on ends by the rules, not driven: player 1 wins, and the computers' cars come after the players.
func _end_race() -> void:
	var places: Array[int] = []
	for player in _party().players:
		places.append(player.number)
	if places.size() == 1:
		places.append_array([0, 0, 0])
	check(await RallyEnd.in_order(page.host.party_host.race, places, _picture), "the race is over")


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
	eq(_engines_playing(), 0, "no engine runs after a game")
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
	var nodes_before := await _still_node_count()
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
	await _watch_the_end()
	await _gone(nodes_before, orphans_before)


func _watch_the_end() -> void:
	page.ending.set_process(false)
	TownState.run(page.town.view)
	# The crown sits at 1.8 s and the finale's rocket leaves 3.9 s after it.
	for i in 12:
		page.ending.advance(0.5)
		await _picture()


func _gone(nodes_before: int, orphans_before: int) -> void:
	# Every sound is over and nobody talks, long after the end.
	_gate().hosts.talk.step(30.0)
	_gate().hosts.talk.step(30.0)
	_gate().effects.player.step(30.0)
	var left := 0
	for kind: StringName in EffectsList.FILES:
		left += _gate().effects.player.sounding(kind).size()
	eq([left, _gate().hosts.talk.talking()], [0, false], "nothing sounds on")
	await _sounds_go_on(2.0)
	_only_the_music("pop-a.ogg", "at the end")
	var again := page.ending.find_child("NewParty", true, false) as Button
	past_fresh(again)
	again.pressed.emit()
	await settle()
	check(page.go_back(), "back from the lobby")
	# The title asks for its own piece in its first picture; only then does the lobby's fade.
	await settle()
	await _sounds_go_on(2.0)
	check(page.host == null, "at the title")
	_only_the_music("dance-c.ogg", "at the title")
	unmount()
	await settle()
	await settle()
	var nodes_after := await _still_node_count()
	check(nodes_after <= nodes_before, "no node is left: %d, before %d" % [nodes_after, nodes_before])
	# Orphans of earlier tests may go meanwhile; the party adds none.
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	check(orphans <= orphans_before, "no orphan more: %d, before %d" % [orphans, orphans_before])


# Nodes of the test before may still wait to be freed: counted once the number stands still.
func _still_node_count() -> int:
	var count := -1
	for i in 20:
		var now := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if now == count:
			break
		count = now
		await settle()
	return count


func _engines_playing() -> int:
	return _gate().effects.engines.get_children().filter(
		func(node: Node) -> bool: return (node as AudioStreamPlayer).playing).size()


# The sounds' time with no race to step them by: their fades run out.
func _sounds_go_on(seconds: float) -> void:
	for i in ceili(seconds / STEP_S):
		_gate().hosts.talk.step(STEP_S)
		_gate().effects.player.step(STEP_S)
		_gate().effects.engines.step(STEP_S)
		_gate().player.step(STEP_S)
	await settle()


# No sound player runs but the music's one, with this piece, and the sounds and the hosts keep none.
func _only_the_music(file: String, at: String) -> void:
	var playing := page.find_children("*", "AudioStreamPlayer", true, false).filter(
		func(node: Node) -> bool: return (node as AudioStreamPlayer).playing)
	var others := playing.filter(func(node: Node) -> bool: return node.get_parent() != _gate().player)
	# With "Music" at nothing, nothing at all.
	var on := Choices.current().volume > 0
	eq([others.size(), playing.size() - others.size()], [0, int(on)], "%s only the music plays" % at)
	eq(_gate().player.playing_path().get_file(), file if on else "", "%s the piece" % at)
	eq([_gate().effects.player.get_child_count(), _gate().hosts.talk.get_child_count()], [0, 0],
		"%s no player is left over" % at)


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
