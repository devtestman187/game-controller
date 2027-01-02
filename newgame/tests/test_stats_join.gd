## The last joints of the wired play stats: the fun answer, the counts before a clear, the title and setup pages, the
## sends, the TV, the app's build and battery, and a build without a store.
extends "res://tests/stats_wired_case.gd"

const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const SetupPage := preload("res://scripts/party/screens/setup_page.gd")
const SharingPage := preload("res://scripts/party/screens/sharing_page.gd")
const AppFile := preload("res://scripts/stats/app_file.gd")
const TitleSeen := preload("res://scripts/stats/title_seen.gd")


func test_the_fun_answer_of_one_who_plays_alone_reaches_player_1() -> void:
	_fresh_files()
	_answer("yes")
	_target = {}
	_open_gate()
	var alone := AloneHost.new()
	_host_page(0, alone)
	alone.open_party()
	alone.set_process(false)
	_begin_party()
	for i in 3:
		_one_game()
	_to_end()
	alone.say_fun(2)
	_to_lobby()
	var players: Array = _kept_record().get("players", [])
	eq(players.size(), 1, "players")
	if players.size() == 1:
		var one: Dictionary = players[0]
		eq(int(str(one.get("fun", -1))), 2, "the answer")
	_close()


func test_counts_are_collected_before_the_host_clears_them() -> void:
	_fresh_files()
	_answer("yes")
	_target = {}
	_open_app()
	var stats: Object = _page.server.stats
	stats.call("take", 1, Wire.Message.share(true))
	_begin_party()
	_one_game()
	stats.call("take", 1, Wire.Message.tally(1, "more", "", {"errors": 5}))
	stats.call("new_party")
	for i in 2:
		_one_game()
	_to_end()
	_to_lobby()
	var players: Array = _kept_record().get("players", [])
	eq(players.size(), 1, "players, the one who shares")
	if players.size() == 1:
		var one: Dictionary = players[0]
		eq(int(str(one.get("errors", -1))), 5, "the errors said before the clear")
	_close()


func test_the_title_counts_its_time_and_sends_what_waits() -> void:
	_fresh_files()
	_answer("yes")
	# Unanswered, so that the connection stays open while the title's time runs on.
	_hold = true
	_open_gate()
	_put_waiting()
	var title := Control.new()
	tree.root.add_child(title)
	TitleSeen.page = title
	var times: Object = _gate.get("times")
	var both := func() -> bool:
		var held: Dictionary = times.call("state")
		var pages: Dictionary = held["pages"]
		return pages.get("title", 0) >= 50 and _requests.size() >= 1
	check(await _until(both), "time on the title is counted and the waiting record is sent")
	TitleSeen.page = null
	title.free()
	_close()


func test_the_end_page_sends_what_waits() -> void:
	_fresh_files()
	_answer("yes")
	_open_app()
	_begin_party()
	for i in 3:
		_one_game()
	_put_waiting()
	_to_end()
	check(await _until(func() -> bool: return _requests.size() >= 1), "sent on the end page")
	_close()


func test_a_build_without_a_store_cannot_ask_for_stats() -> void:
	_fresh_files()
	var gate_before: Node = StatsGate.current
	var asks_before: Callable = SharingPage.can_stats
	var file_before := AppFile.default_path
	AppFile.default_path = FOLDER.path_join("from_app.json")
	NetSavedJson.remove(AppFile.default_path)
	StatsGate.current = null
	StatsGate.begin()
	var begun: Node = StatsGate.current
	# Before it enters the tree, so that it touches nothing outside this run's folder.
	begun.set("folder", FOLDER)
	check(not SharingPage.can_stats.call(), "no target, no question")
	_put_app('{"version":1,"project":"made-up","key":"made-up"}')
	check(SharingPage.can_stats.call(), "with a target the page may ask")
	await tree.process_frame
	begun.free()
	NetSavedJson.remove(AppFile.default_path)
	AppFile.default_path = file_before
	SharingPage.can_stats = asks_before
	StatsGate.current = gate_before


func test_a_tvs_record_says_tv() -> void:
	_fresh_files()
	_answer("yes")
	_target = {}
	_open_gate()
	_gate.set("tv", true)
	_host_page(2)
	_whole_party()
	var host: Dictionary = _kept_record().get("host", {})
	eq(host.get("type", ""), "tv", "the host's type")
	_close()


func test_the_hosts_record_has_the_apps_build_and_battery() -> void:
	_fresh_files()
	_answer("yes")
	_target = {}
	var file_before := AppFile.default_path
	AppFile.default_path = FOLDER.path_join("from_app.json")
	_put_app('{"version":1,"app":{"version":"9.9","build":"7"},"battery":{"level":85,"charging":false}}')
	_open_app()
	_whole_party()
	var host: Dictionary = _kept_record().get("host", {})
	eq(host.get("build", ""), "7", "the build")
	eq(int(str(host.get("battery", -1))), 85, "the battery's level")
	NetSavedJson.remove(AppFile.default_path)
	AppFile.default_path = file_before
	_close()


func test_the_setup_page_is_counted_apart_from_the_lobby() -> void:
	_fresh_files()
	_answer("yes")
	_open_app()
	var setup := SetupPage.new()
	tree.root.add_child(setup)
	# One that another shell built and has not shown does not take its place.
	var unseen := SetupPage.new()
	unseen.hide()
	tree.root.add_child(unseen)
	var times: Object = _gate.get("times")
	times.call("take_pages")
	_step(2000)
	setup.hide()
	_step(3000)
	eq(times.call("take_pages"), {"setup": 2, "lobby": 3}, "seconds in the lobby, by the page shown")
	setup.show()
	_begin_party()
	times.call("take_pages")
	_step(4000)
	eq(times.call("take_pages"), {"card": 4}, "in a party the page is the party's")
	setup.free()
	unseen.free()
	TitleSeen.setup = null
	_close()


## A record in the outbox, as one that a run before could not send.
func _put_waiting() -> void:
	var outbox: Object = _gate.get("outbox")
	outbox.call("add", {"id": "waiting-record", "schema": 2, "date": "2027-01-01", "host": {}}, true)
	eq(_sent_files(), 1, "a record waits")


func _put_app(text: String) -> void:
	FileAccess.open(AppFile.default_path, FileAccess.WRITE).store_string(text)
