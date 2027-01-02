## The play stats as the game wires them: the answers file, a real party host page, its record, the outbox and a made-up
## store.
extends "res://tests/stats_wired_case.gd"

const TextFile := preload("res://scripts/text_file.gd")


func test_without_a_yes_there_is_no_file_and_no_request() -> void:
	for answer: String in ["", "later", "damaged", "no"]:
		_fresh_files()
		_answer(answer)
		# What an earlier yes left behind goes too.
		Store.write(FOLDER, Store.OPEN, {"record": {}})
		Store.write(FOLDER, Store.LAST, {"ended": 1})
		_open_app()
		check(_record != null, "the host has a record")
		_whole_party()
		await _quiet()
		eq(_files(), [] as Array[String], "files after a party with answer '%s'" % answer)
		eq(_requests.size(), 0, "requests with answer '%s'" % answer)
		_close()


func test_with_a_yes_a_party_ends_in_one_file_and_one_request() -> void:
	_fresh_files()
	_answer("yes")
	_hold = true
	_open_app()
	_whole_party()
	eq(_sent_files(), 1, "records waiting as the lobby comes")
	await _until(func() -> bool: return _requests.size() >= 1)
	await _quiet()
	eq(_requests.size(), 1, "requests")
	var name := _files().filter(func(n: String) -> bool: return n.ends_with(".json") and n.begins_with("out/"))
	check(name.size() == 1 and _requests[0].contains("documentId=" + str(name[0]).get_file().get_basename()),
		"the request is the waiting record's")
	_close()


func test_a_yes_turned_to_no_empties_all_and_stops_the_send() -> void:
	_fresh_files()
	_answer("yes")
	_hold = true
	_open_app()
	_whole_party()
	await _until(func() -> bool: return _requests.size() >= 1)
	var sender: Node = _gate.get("sender")
	check(sender.call("is_sending"), "a send is running")
	_begin_party()
	_one_game()
	check(_files().has(Store.OPEN) and _files().has(Store.LAST), "a party's files are there: %s" % [_files()])
	_answer("no")
	await tree.process_frame
	await tree.process_frame
	eq(_files(), [] as Array[String], "files after the no")
	check(not sender.call("is_sending"), "the running send is stopped")
	_one_game()
	eq(_files(), [] as Array[String], "files after a further game")
	eq(_requests.size(), 1, "no further request")
	_close()


func test_a_phone_without_a_yes_has_nothing_in_the_unfinished_record() -> void:
	_fresh_files()
	_answer("yes")
	_open_app(3)
	var stats: Object = _page.server.stats
	stats.call("take", 1, Wire.Message.share(true))
	stats.call("take", 3, Wire.Message.share(true))
	_begin_party()
	_one_game()
	var saved := Store.read(FOLDER, Store.OPEN)
	var tallies: Dictionary = saved.get("players", {})
	var handed: Dictionary = saved.get("handed", {})
	var held: Dictionary = saved.get("record", {})
	eq(tallies.keys(), ["1", "3"], "tallies of those who said yes")
	eq(handed.keys(), ["1", "3"], "handed in")
	var rounds: Array = held.get("rounds", [])
	eq(rounds.size(), 1, "rounds saved")
	if rounds.size() == 1:
		var round_one: Dictionary = rounds[0]
		var each: Array = round_one.get("each", [])
		eq(each.map(func(e: Dictionary) -> int: return int(str(e["player"]))), [1, 3], "entries of the round")
		# Seat 1 finishes first.
		eq(round_one.get("winner", -1), 1, "the winner, who shares")
	# A yes taken back leaves nothing of them either.
	stats.call("take", 1, Wire.Message.share(false))
	var after: Dictionary = Store.read(FOLDER, Store.OPEN).get("players", {})
	eq(after.keys(), ["3"], "after player 1's no")
	_close()


func test_without_a_store_nothing_is_sent_and_the_outbox_stays_bounded() -> void:
	_fresh_files()
	_answer("yes")
	_target = {}
	_open_app()
	_whole_party()
	await _quiet()
	eq(_requests.size(), 0, "requests")
	eq(_sent_files(), 1, "the record waits")
	var outbox: Object = _gate.get("outbox")
	for i in 60:
		outbox.call("add", {"id": "extra%d" % i}, true)
	eq(_sent_files(), 50, "the outbox keeps the newest 50")
	_close()


func test_a_saved_party_leaves_the_apps_page_times_alone() -> void:
	_fresh_files()
	_answer("yes")
	_open_app()
	_begin_party()
	_one_game()
	var saved := Store.read(FOLDER, Store.OPEN)
	check(not saved.is_empty(), "a party was saved")
	saved["times"]["pages"] = {"title": 999000}
	Store.write(FOLDER, Store.OPEN, saved)
	_page.free()
	_page = null
	var times: Object = _gate.get("times")
	times.call("take_pages")
	times.call("open", "title")
	times.call("step", 2000)
	Store.write(FOLDER, Store.OPEN, saved)
	_host_page(2)
	var handed: Array[Dictionary] = []
	_record.connect("finished", func(record: Dictionary, _yes: bool) -> void: handed.append(record))
	# No saved party stands behind the unfinished record, so it is closed and handed over at once.
	_step()
	eq(handed.size(), 1, "the saved record is handed over")
	if handed.size() == 1:
		var pages: Dictionary = handed[0]["pages"]
		eq(pages.get("title", 0), 2, "the app's own seconds on the title")
	_close()
