## The hosts through the game's shell: they talk on the screen that shows the race, and are silent where they must be;
## the other sounds make room; listening changes nothing. The recordings are tones made here.
extends "res://tests/music_case.gd"

const HostsGate := preload("res://scripts/party/screens/hosts_gate.gd")
const HostsRally := preload("res://scripts/party/screens/hosts_rally.gd")
const HostsLoader := preload("res://tests/hosts_loader.gd")
const EffectsList := preload("res://scripts/sound/effects_list.gd")
const EffectsPlayer := preload("res://scripts/sound/effects_player.gd")
const Talk := preload("res://scripts/sound/hosts_talk.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceOptions := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

const COUNT_LINES: Array[String] = ["man-count-3", "man-count-2", "man-count-1", "man-go"]

var _said: Array[String] = []


func _init() -> void:
	super()
	_said.clear()
	HostsGate.default_loader = func() -> MusicLoader: return HostsLoader.new()
	HostsGate.default_exists = func(path: String) -> bool: return path.ends_with("-1.ogg")


func unmount() -> void:
	super()
	HostsGate.default_loader = func() -> MusicLoader: return HostsLoader.new()
	HostsGate.default_exists = func(_path: String) -> bool: return false


func _hosts() -> HostsGate:
	return _gate().hosts


func _listen() -> void:
	_said.clear()
	_hosts().talk.set_process(false)
	_hosts().talk.started.connect(func(slug: String) -> void: _said.append(slug))


func _run_for(pictures: int) -> void:
	for i in pictures:
		page.host.picture(FRAME_MS)
		_hosts().talk.step(FRAME_MS / 1000.0)
	await settle()


func _in_race() -> void:
	await _to_card()
	_listen()
	await _run_for(DRIVING_PICTURES)
	eq(_party().phase, Party.Phase.GAME, "in the race")


func _bump() -> void:
	var id: String = page.host.party_host.race.session.players[0].id
	page.host.party_host.race.happened.emit([RallySimEvent.new(id, RallyCar.Event.WALL_BUMP)] as Array[RallySimEvent])


func _sentence() -> void:
	_hosts().talk.say(Moment.new(Line.new("man-go"), Moment.Rank.WIN))


func test_the_count_is_called_as_the_race_starts() -> void:
	await _to_card()
	_listen()
	await _run_for(DRIVING_PICTURES)
	eq(_said.slice(0, 4), COUNT_LINES, "the count")


func test_with_the_voices_off_nothing_is_loaded_or_said() -> void:
	Choices.current().voices = false
	await _in_race()
	_sentence()
	var loader := _hosts().talk.takes.loader as HostsLoader
	eq([loader.asked.size(), _said.size()], [0, 0], "off")


func test_turned_off_in_a_race_they_stop() -> void:
	await _in_race()
	_sentence()
	check(_hosts().talk.talking(), "talking")
	Choices.current().voices = false
	await _run_for(1)
	check(not _hosts().talk.talking(), "stopped")


# The recordings are asked for a few a picture, fewer on a busy computer.
func _all_asked() -> void:
	for i in 300:
		if _hosts().talk.takes.all_asked():
			return
		await _run_for(1)


func test_turned_on_again_in_a_race_they_load_and_talk_as_before() -> void:
	await _in_race()
	await _all_asked()
	var loader := _hosts().talk.takes.loader as HostsLoader
	var first := loader.asked.size()
	check(first > 0, "loaded")
	Choices.current().voices = false
	await _run_for(1)
	Choices.current().voices = true
	await _run_for(1)
	await _all_asked()
	eq(loader.asked.size(), 2 * first, "asked anew")
	# The player takes what has loaded as it steps, and it was asked for after the last step.
	await _run_for(1)
	_said.clear()
	_sentence()
	eq(_said, ["man-go"] as Array[String], "talking again")


func test_a_pause_stops_the_sentence_and_it_does_not_come_back() -> void:
	await _in_race()
	_sentence()
	if not await _paused_by(Party.SCREEN):
		return
	await _run_for(1)
	eq(_hosts().talk.talking(), false, "stopped")
	_said.clear()
	await _run_for(20)
	eq(_said, [] as Array[String], "forgotten")
	check(page.host.party_host.ask(Asks.What.GO_ON, _party().turn), "going on")
	await _run_for(40)
	eq(_said, ["man-count-3", "man-count-2", "man-count-1"] as Array[String], "the count again, no go")


func test_a_phone_that_joined_is_silent() -> void:
	await _to_card()
	var gate := HostsGate.new()
	tree.root.add_child(gate)
	gate.talk.set_process(false)
	gate.follow(page.host, true, true)
	page.host.picture(FRAME_MS)
	gate.talk.say(Moment.new(Line.new("man-go"), Moment.Rank.WIN))
	var loader := gate.talk.takes.loader as HostsLoader
	eq([loader.asked.size(), gate.talk.talking()], [0, false], "silent")
	tree.root.remove_child(gate)
	gate.free()


func test_in_the_background_they_are_silent() -> void:
	await _in_race()
	_sentence()
	check(_hosts().talk.talking(), "talking")
	_hosts().talk.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	eq(_hosts().talk.talking(), false, "stopped")
	_sentence()
	eq(_hosts().talk.talking(), false, "and none starts")
	_hosts().talk.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


func test_in_colorblind_mode_the_screen_leaves_out_colors() -> void:
	await _in_race()
	eq(_hosts().talk.colorblind, false, "the usual colors")
	PlayerColors.use(PlayerColors.RED_GREEN)
	await _run_for(1)
	eq(_hosts().talk.colorblind, true, "the other set")
	PlayerColors.use(PlayerColors.EVERYONE)


func test_missing_recordings_say_nothing() -> void:
	HostsGate.default_exists = func(_path: String) -> bool: return false
	await _in_race()
	_bump()
	await _run_for(3)
	eq(_said, [] as Array[String], "none there")


func test_the_winner_is_called_and_a_finished_race_has_no_other_lines() -> void:
	await _in_race()
	for i in MOST_PICTURES:
		if _party().phase != Party.Phase.GAME:
			break
		await _run_for(1)
	eq(_party().phase, Party.Phase.RESULTS, "raced to the end")
	eq(_said.filter(func(slug: String) -> bool: return slug.ends_with("-wins")).size(), 1, "the winner once")
	await _run_for(60)
	_said.clear()
	_bump()
	await _run_for(5)
	eq(_said, [] as Array[String], "a race that is over")


func test_the_count_s_beeps_are_4_db_lower_while_the_voices_are_on() -> void:
	var beep := db_to_linear(EffectsList.COUNT_DB)
	var player := EffectsPlayer.new()
	tree.root.add_child(player)
	player.set_process(false)
	player.loader = HostsLoader.new()
	player.set_volume(60)
	player.load_ahead()
	player.step(0.0)
	player.under_voices(false, 0.0)
	player.play(EffectsList.COUNT)
	check(absf(player.sounding(EffectsList.COUNT)[0].volume_linear - beep) < 0.001, "voices off")
	player.step(2.0)
	player.under_voices(true, 1.0)
	player.play(EffectsList.COUNT)
	var level: float = player.sounding(EffectsList.COUNT)[0].volume_linear
	check(absf(level - beep * db_to_linear(-4.0)) < 0.001, "4 dB, also under a sentence: %s" % level)
	tree.root.remove_child(player)
	player.free()


func test_under_a_sentence_crowds_go_5_db_down_and_other_effects_3() -> void:
	var player := EffectsPlayer.new()
	tree.root.add_child(player)
	player.set_process(false)
	player.loader = HostsLoader.new()
	player.set_volume(60)
	player.load_ahead()
	player.step(0.0)
	var wanted: Dictionary[StringName, float] = {EffectsList.FINISH: -5.0, EffectsList.FIREWORK: -3.0}
	for kind in wanted:
		player.play(kind)
		player.under_voices(true, 1.0)
		player.step(0.0)
		var level: float = player.sounding(kind)[0].volume_linear
		var want := db_to_linear(EffectsList.LEVELS_DB[kind] + wanted[kind])
		check(absf(level - want) < 0.001, "%s: got %s, want %s" % [kind, level, want])
		player.under_voices(true, 0.0)
		player.step(0.0)
		level = player.sounding(kind)[0].volume_linear
		check(absf(level - db_to_linear(EffectsList.LEVELS_DB[kind])) < 0.001, "%s back" % kind)
	tree.root.remove_child(player)
	player.free()


func test_the_music_goes_5_db_down_while_somebody_talks() -> void:
	await _in_race()
	# Whatever was said at the start is over, and the music is back.
	_hosts().talk.forget()
	_hosts().talk.step(1.0)
	_gate().follow(page.host, false)
	var before := _bus_level()
	_sentence()
	_hosts().talk.step(0.1)
	_gate().follow(page.host, false)
	check(absf(_bus_level() - before * db_to_linear(-5.0)) < 0.001, "down: %s of %s" % [_bus_level(), before])
	# The sentence of 1 s ends, and half a second later the music is back.
	_hosts().talk.step(1.0)
	_hosts().talk.step(0.6)
	_gate().follow(page.host, false)
	check(absf(_bus_level() - before) < 0.001, "back: %s of %s" % [_bus_level(), before])


# A race of one with computer cars, run at 30 pictures a second; where every car stood.
func _run_race(listen: bool) -> Array[Vector3]:
	var options := RaceOptions.new()
	options.laps = 1
	var session := RaceSession.new(options, 5, [RacePlayer.new("you")] as Array[RacePlayer])
	var talk := Talk.new()
	tree.root.add_child(talk)
	talk.set_process(false)
	talk.takes.loader = HostsLoader.new()
	talk.takes.exists = func(_path: String) -> bool: return true
	talk.set_on(listen)
	talk.load_ahead(HostsRally.slugs())
	talk.started.connect(func(slug: String) -> void: _said.append(slug))
	var reader := HostsRally.new(talk)
	var out: Array[Vector3] = []
	for picture in 30 * 120:
		if session.race_over():
			break
		var events := session.run_for(1.0 / 30.0)
		if listen:
			reader.hear(events)
			reader.picture(session, 0)
			talk.step(1.0 / 30.0)
		if picture % 30 == 0:
			for id: String in session.sim.cars:
				var car: RallyCar = session.sim.cars[id]
				out.append(Vector3(car.x, car.y, car.heading))
	tree.root.remove_child(talk)
	talk.free()
	return out


func test_a_race_with_and_without_the_hosts_is_the_same_race() -> void:
	var quiet := _run_race(false)
	var heard := _run_race(true)
	check(_said.size() > 4, "they talked: %s" % [_said])
	check(quiet.size() > 40, "a whole race: %d" % quiet.size())
	eq(heard, quiet, "every car's way")
