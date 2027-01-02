## The page times of the record: seconds per page, scenes shown and skipped, the start. Pictures are stubbed parties
## and podiums; the expected numbers are counted by hand.
extends "res://tests/party_case.gd"

const PageTimes := preload("res://scripts/stats/page_times.gd")
const PartyHost := preload("res://scripts/party/party_host.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const PartyRecord := preload("res://scripts/stats/party_record.gd")

## Asked of the runner when first used, never empty: an empty folder name means the whole project.
var FOLDER: String:
	get:
		return RunFolder.path.path_join("stats_pages_test")

var _host: PartyHost
var _server: HostServer
var _recorder: PartyRecord
var _out: Array[Dictionary] = []


## A party as the recorder's pictures see it: a phase, paused or not, and the goal's and reward's times.
class StubParty extends RefCounted:
	var phase := Party.Phase.LOBBY
	var paused := false
	var goal_ms := 0
	var goal_length_ms := 60000
	var reward_ms := 0
	var reward_length_ms := 60000


## A podium as the host shows it: over or not.
class StubPodium extends RefCounted:
	var done := false

	func over() -> bool:
		return done


func _fresh_files() -> void:
	# Nothing is removed outside this run's own folder.
	if not RunFolder.may_remove(FOLDER):
		check(false, "not a run folder: '%s'" % FOLDER)
		return
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))


## A host and its recorder, as at an app start; the files stay.
func _mount() -> void:
	_server = HostServer.new()
	_host = PartyHost.new(_server, RandomNumberGenerator.new())
	_host.save_path = FOLDER.path_join("party.json")
	_host.setup.path = FOLDER.path_join("setup.json")
	_recorder = PartyRecord.attach(_host) as PartyRecord
	_recorder.folder = FOLDER
	_recorder.tuning_path = FOLDER.path_join("tuning.json")
	_recorder.allowed = func() -> bool: return true
	_recorder.finished.connect(func(record: Dictionary, _yes: bool) -> void:
		_out.append(record))


func _drop() -> void:
	_host.free()
	_server.free()


func _start(count: int, length: int) -> void:
	_host.party = _party(count)
	_host.party.set_length(length)
	_recorder.step(0)
	_host.party.start()
	_recorder.step(0)


## Card, then `game_ms` of the game in pictures of 10 ms, then the finish in seat order.
func _game(game_ms: int) -> void:
	var party := _host.party
	party.step(Party.CARD_MS)
	for i in game_ms / 10:
		_recorder.step(10)
	_finish(party)
	_recorder.step(0)


func _on() -> void:
	var party := _host.party
	for i in 3:
		if party.phase != Party.Phase.CARD and party.phase != Party.Phase.END:
			party.next_step()
			_recorder.step(0)


func test_each_phase_counts_its_whole_seconds() -> void:
	var times := PageTimes.new()
	var party := StubParty.new()
	times.picture(party, null, 1400)
	times.picture(party, null, 600)           # lobby: 2000 ms
	party.phase = Party.Phase.TEAMS
	times.picture(party, null, 2499)          # setup: 2.499 s, rounds down
	party.phase = Party.Phase.GOAL
	times.picture(party, null, 2600)          # goal: 2.6 s, rounds up
	party.phase = Party.Phase.CARD
	times.picture(party, null, 3000)          # card: 3 s
	party.phase = Party.Phase.RESULTS
	times.picture(party, null, 4000)          # results: 4 s
	party.phase = Party.Phase.REWARD
	times.picture(party, null, 8000)          # trophy: 8 s
	party.phase = Party.Phase.BOARD
	times.picture(party, null, 6000)          # town: 6 s
	party.phase = Party.Phase.END
	times.picture(party, null, 1000)          # end: 1 s
	party.phase = Party.Phase.BOARD
	party.paused = true
	times.picture(party, null, 1400)          # pause: 1.4 s
	party.paused = false
	party.phase = Party.Phase.GAME
	times.picture(party, null, 5000)          # the game counts no page
	eq(times.take_pages(), {"lobby": 2, "setup": 2, "goal": 3, "card": 3, "results": 4, "trophy": 8, "town": 6,
		"end": 1, "pause": 1}, "seconds per page, the game not among them")


func test_title_and_setup_count_before_a_party() -> void:
	var times := PageTimes.new()
	times.open("title")
	times.step(2300)                          # title: 2.3 s
	times.open("setup")
	times.step(4100)                          # setup: 4.1 s
	times.open("nonsense")
	times.step(5000)                          # not a page: not counted
	times.picture(StubParty.new(), null, 1000)  # the lobby: 1 s
	eq(times.take_pages(), {"title": 2, "setup": 4, "lobby": 1}, "title, setup, then the lobby")


func test_start_is_given_once_with_the_first_game() -> void:
	var times := PageTimes.new()
	times.step(1700)
	times.title_shown()                       # loadS: 1.7 s
	var party := StubParty.new()
	party.phase = Party.Phase.GAME
	times.picture(party, null, 2600)          # app start + 4.3 s: firstGameS
	times.picture(party, null, 5000)          # only the first game counts
	eq(times.take_start(), {"loadS": 2, "firstGameS": 4}, "start")
	eq(times.take_start(), {}, "start is given once")


func test_a_goal_watched_to_its_length_is_not_skipped() -> void:
	var times := PageTimes.new()
	var party := StubParty.new()
	party.goal_length_ms = 5000
	party.phase = Party.Phase.GOAL
	for i in 4:
		party.goal_ms = (i + 1) * 1000
		times.picture(party, null, 1000)      # 4 s seen
	party.phase = Party.Phase.BOARD
	party.goal_ms = 0
	times.picture(party, null, 1000)          # the goal reached 5 s: 4 s + this picture
	eq(times.take_scenes().get("town"), {"shown": 1, "skipped": 0}, "watched to its length")


func test_a_goal_left_early_is_skipped() -> void:
	var times := PageTimes.new()
	var party := StubParty.new()
	party.goal_length_ms = 5000
	party.phase = Party.Phase.GOAL
	for i in 3:
		party.goal_ms = (i + 1) * 1000
		times.picture(party, null, 1000)      # 3 s seen
	party.phase = Party.Phase.BOARD
	party.goal_ms = 0
	times.picture(party, null, 1000)          # 4 s in all, under 5 s
	eq(times.take_scenes().get("town"), {"shown": 1, "skipped": 1}, "left before its length")


func test_a_reward_watched_to_its_length_is_not_skipped() -> void:
	var times := PageTimes.new()
	var party := StubParty.new()
	party.reward_length_ms = 8000
	party.phase = Party.Phase.REWARD
	for i in 7:
		party.reward_ms = (i + 1) * 1000
		times.picture(party, null, 1000)      # 7 s seen
	party.phase = Party.Phase.BOARD
	party.reward_ms = 0
	times.picture(party, null, 1000)          # 8 s in all
	eq(times.take_scenes().get("trophy"), {"shown": 1, "skipped": 0}, "watched to its length")


func test_a_reward_left_early_is_skipped() -> void:
	var times := PageTimes.new()
	var party := StubParty.new()
	party.reward_length_ms = 8000
	party.phase = Party.Phase.REWARD
	for i in 3:
		party.reward_ms = (i + 1) * 1000
		times.picture(party, null, 1000)      # 3 s seen
	party.phase = Party.Phase.BOARD
	party.reward_ms = 0
	times.picture(party, null, 1000)          # 4 s in all
	eq(times.take_scenes().get("trophy"), {"shown": 1, "skipped": 1}, "left before its length")


func test_the_end_is_skipped_before_the_house_sits() -> void:
	# The house sits at 1.8 s: 0.6 s of the end and 0.6 s after it is not enough.
	var times := PageTimes.new()
	var party := StubParty.new()
	party.phase = Party.Phase.END
	times.picture(party, null, 600)
	party.phase = Party.Phase.LOBBY
	times.picture(party, null, 600)           # 1.2 s in all
	eq(times.take_scenes().get("end"), {"shown": 1, "skipped": 1}, "left before the house sits")
	party.phase = Party.Phase.END
	times.picture(party, null, 1000)
	party.phase = Party.Phase.LOBBY
	times.picture(party, null, 1000)          # 2 s in all
	eq(times.take_scenes().get("end"), {"shown": 1, "skipped": 0}, "watched until the house sits")


func test_the_podium_is_skipped_only_when_it_goes_away_before_over() -> void:
	var times := PageTimes.new()
	var party := StubParty.new()
	party.phase = Party.Phase.RESULTS
	var podium := StubPodium.new()
	times.picture(party, podium, 1000)
	times.picture(party, null, 1000)          # gone, and not over
	eq(times.take_scenes().get("podium"), {"shown": 1, "skipped": 1}, "gone before it was over")
	podium.done = true
	times.picture(party, podium, 1000)
	times.picture(party, null, 1000)          # gone, and it was over
	eq(times.take_scenes().get("podium"), {"shown": 1, "skipped": 0}, "gone once it was over")


func test_the_state_survives_a_save() -> void:
	var times := PageTimes.new()
	times.open("title")
	times.step(2300)
	times.title_shown()
	times.picture(StubParty.new(), null, 1400)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(times.state()))
	var again := PageTimes.new()
	again.set_state(saved)
	eq(again.take_pages(), {"title": 2, "lobby": 1}, "pages after a save")
	eq(again.take_start(), {"loadS": 2}, "start after a save")


func test_the_record_carries_errors_and_the_start_in_the_first_only() -> void:
	_fresh_files()
	_out.clear()
	_mount()
	_recorder.errors = func() -> int: return 3
	_recorder.times.open("title")
	_recorder.times.step(1700)
	_recorder.times.title_shown()
	for party_number in 2:
		_start(2, 3)
		for game in 3:
			_game(1000)
			_on()
		_recorder.hand_over()
	eq(_out.size(), 2, "two records")
	if _out.size() < 2:
		_drop()
		return
	var first: Dictionary = _out[0]
	var start: Dictionary = first.get("start", {})
	var pages: Dictionary = first.get("pages", {})
	eq([first.get("errors"), start.get("loadS"), pages.get("title")], [3, 2, 2], "errors, start and title of the first")
	var scenes: Dictionary = first.get("scenes", {})
	eq(scenes.has("end"), true, "the end is in its own record")
	var second: Dictionary = _out[1]
	var second_pages: Dictionary = second.get("pages", {})
	eq([second.get("errors"), second.has("start"), second_pages.has("title")], [3, false, false],
		"the second has no start and no title")
	_drop()
