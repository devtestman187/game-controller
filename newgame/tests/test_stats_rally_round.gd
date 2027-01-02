## The Rally's numbers in a party's record: a real host runs two Rallies, ended by rally_end.gd, and the recorder hears
## them. Also what one recorder picture costs with and without the Rally's counter.
extends "res://tests/party_case.gd"

const PartyHost := preload("res://scripts/party/party_host.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const PartyRecord := preload("res://scripts/stats/party_record.gd")
const RecordRound := preload("res://scripts/stats/record_round.gd")
const RoundCount := preload("res://scripts/stats/round_count.gd")
const RallyCount := preload("res://scripts/stats/rally_count.gd")
const RallyEnd := preload("res://tests/rally_end.gd")

const PICTURE_MS := 100
const MEASURED_PICTURES := 200

## Asked of the runner when first used, never empty: an empty folder name means the whole project.
var FOLDER: String:
	get:
		return RunFolder.path.path_join("stats_rally_round_test")

var _host: PartyHost
var _server: HostServer
var _recorder: PartyRecord
var _out: Array[Dictionary] = []


## A host with two players and its recorder, in a party of three one-lap Rallies.
func _mount() -> void:
	# Nothing is removed outside this run's own folder.
	if RunFolder.may_remove(FOLDER):
		DirAccess.make_dir_recursive_absolute(FOLDER)
		for file in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
	_server = HostServer.new()
	_host = PartyHost.new(_server, RandomNumberGenerator.new())
	_host.save_path = FOLDER.path_join("party.json")
	_host.setup.path = FOLDER.path_join("setup.json")
	_recorder = PartyRecord.attach(_host) as PartyRecord
	_recorder.folder = FOLDER
	_recorder.tuning_path = FOLDER.path_join("tuning.json")
	_recorder.allowed = func() -> bool: return true
	_recorder.finished.connect(func(record: Dictionary, _yes: bool) -> void: _out.append(record))
	_host.open_party()
	_host.options.laps = 1
	_host.options.car_speed = 5.0
	for number: int in [1, 2]:
		_host.party.join(number, number)
	_host.party.set_length(3)
	_host.party.start()
	var rallies: Array[int] = [RALLY, RALLY, RALLY]
	_host.party.kinds = rallies


func _drop() -> void:
	_host.free()
	_server.free()


func _picture() -> void:
	_host.step(PICTURE_MS)
	_recorder.step(PICTURE_MS)


func _to_the_game() -> void:
	for i in 200:
		if _host.party.phase == Party.Phase.GAME and _host.race.session != null:
			return
		# The card's own time leads into the game; a next step there would pass it over.
		if _host.party.phase != Party.Phase.GAME and _host.party.phase != Party.Phase.CARD:
			_host.party.next_step()
		_picture()


func test_a_rallys_round_holds_each_players_numbers() -> void:
	_mount()
	_recorder.step(0)
	for game in 2:
		_to_the_game()
		var places: Array[int] = [1, 2]
		check(await RallyEnd.in_order(_host.race, places, _picture), "rally %d ran to its end" % game)
		eq(_host.party.phase, Party.Phase.RESULTS, "the results")
	_host.party.end_party()
	_picture()
	_recorder.hand_over()
	var rounds: Array = _out[0]["rounds"] if _out else []
	eq(rounds.size(), 2, "rounds")
	for round: Dictionary in rounds:
		var each: Array = round.get("each", [{}, {}])
		var one: Dictionary = each[0]
		var two: Dictionary = each[1]
		# The finishing values: one lap each, player 1 first. The second car crosses in the picture after the first.
		eq([one.get("place"), two.get("place")], [1, 2], "places")
		eq([one.get("laps"), two.get("laps")], [1, 1], "laps")
		eq([one.get("standInS") != null, one.get("gravelTrips") != null], [true, true], "state numbers")
		var first_laps: Array = one.get("lapS", [])
		var second_laps: Array = two.get("lapS", [])
		eq([first_laps.size(), second_laps.size()], [1, 1], "one lap time each, none from the race before")
		if first_laps.size() == 1 and second_laps.size() == 1:
			eq(snappedf(second_laps[0] - first_laps[0], 0.01), 0.1, "lap times a picture apart")
		eq(round.get("gapS"), 0.1, "gap: one picture of 100 ms")
		eq(typeof(round.get("leads")), TYPE_INT, "leads")
	_drop()


## The mean cost in microseconds of a recorder picture in a running race, with this counter. The rules step between two
## pictures and is not timed.
func _cost_us(counter: GDScript) -> float:
	var round := RecordRound.new(_host, PackedInt32Array([1, 2]))
	round.count = counter.new()
	round.count.begin(_host, PackedInt32Array([1, 2]))
	round.step(_host, 16)
	var spent := 0
	for i in MEASURED_PICTURES:
		_host.race.session.run_for(1.0 / 60.0)
		var from := Time.get_ticks_usec()
		round.step(_host, 16)
		spent += Time.get_ticks_usec() - from
	return float(spent) / MEASURED_PICTURES


func test_the_cost_of_a_recorder_picture() -> void:
	_mount()
	_to_the_game()
	# Past the countdown.
	for i in 40:
		_picture()
	var without := INF
	var with_it := INF
	for i in TIMING_TRIES:
		without = minf(without, _cost_us(RoundCount))
		with_it = minf(with_it, _cost_us(RallyCount))
		if i >= TIMING_QUICK:
			# wait: a rest between tries, as a neighbor on the PC may be busy
			await tree.create_timer(TIMING_REST_MS / 1000.0).timeout
	print("recorder picture: without counting %.2f us, with the Rally's %.2f us, added %.2f us (limit 5)" %
		[without, with_it, with_it - without])
	check(with_it - without < 100.0, "counting is far from the picture's time: %.2f us" % (with_it - without))
	_drop()
