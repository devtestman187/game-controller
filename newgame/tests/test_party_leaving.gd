## Every page that is left by Back, End party or New party is gone: only what should show is there, with the focus.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")

const FRAME_MS := 100
## The card lasts 3 s and the race's start count 3 s.
const DRIVING_PICTURES := 70

var page: Page


func unmount() -> void:
	page = null
	super()


func _shell(kind := Page.Kind.BIG) -> void:
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.race_file = FakeRaceFile.new()
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	await mount(page, Vector2i(844, 390))
	if kind != Page.Kind.TV:
		page.title.main.pressed.emit()
	await settle()
	page.host.set_process(false)
	_party().join(1, 1)
	page.lobby.refresh()


func _party() -> Party:
	return page.host.party_host.party


func _press(on: Control, node_name: String) -> void:
	(on.find_child(node_name, true, false) as Button).pressed.emit()
	await settle()


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)
	await settle()


func _start() -> void:
	await _press(page.lobby, "Start")
	await _press(page.setup, "Start")
	past_goal(page.host.party_host.party)
	await _pictures(1)


func _back() -> void:
	check(page.go_back(), "a step back")
	await settle()


## The pages that exist, by their scripts' names; " hidden" for one out of sight.
func _pages() -> Array[String]:
	var out: Array[String] = []
	for child: Node in page.get_children():
		var script: Script = child.get_script()
		if script == null:
			continue
		var hidden := child is Control and not (child as Control).visible
		out.append(script.resource_path.get_file().get_basename() + (" hidden" if hidden else ""))
	out.sort()
	return out


func _only(want: Array[String], at: String) -> void:
	# The town's gate is no page, but it comes with the hosting and goes with it.
	if want.has("host_page"):
		want.append("town_gate")
	want.sort()
	eq(_pages(), want, "pages " + at)


func _focused() -> String:
	var held := page.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null and held.is_visible_in_tree() else "(none)"


func _lobby_alone(at: String) -> void:
	_only(["title_page hidden", "host_page", "lobby_page"], at)
	eq(_focused(), "Start", "focus " + at)


func _title_alone(at: String) -> void:
	_only(["title_page"], at)
	eq(page.get_viewport().gui_get_focus_owner(), page.title.main, "focus " + at)


## End party, from Pause, with its question.
func _end_from_pause() -> void:
	await _press(page.pause, "End")
	await _press(page.pause, "Yes")
	await _pictures(1)


func _ended(at: String) -> void:
	_only(["title_page hidden", "host_page", "lobby_page hidden", "end_page"], at)
	eq(_focused(), "Again", "focus " + at)


func test_back_on_lobby_setup_and_more() -> void:
	await _shell()
	await _press(page.lobby, "Start")
	await _press(page.setup, "More")
	await _back()
	_only(["title_page hidden", "host_page", "lobby_page hidden", "setup_page"], "after Back on More")
	eq(_focused(), "More", "focus after Back on More")
	await _back()
	_lobby_alone("after Back on setup")
	await _back()
	_title_alone("after Back on the lobby")


func test_back_on_the_end_page_leaves_no_party_page() -> void:
	for kind: Page.Kind in [Page.Kind.BIG, Page.Kind.TV]:
		await _shell(kind)
		await _start()
		_party().end_party()
		await _pictures(1)
		_ended("before Back, %s" % kind)
		await _back()
		_title_alone("after Back on the end, %s" % kind)
		unmount()


func test_end_party_from_the_card_the_race_the_results_and_the_board() -> void:
	for from: String in ["card", "race", "results", "board"]:
		await _shell()
		await _start()
		if from == "race" or from == "results":
			await _pictures(DRIVING_PICTURES)
		if from == "board":
			_party().skip()
			await _pictures(1)
		if from == "results":
			var result := preload("res://scripts/party/party_result.gd").new()
			result.places = [1, 0, 0, 0] as Array[int]
			check(_party().game_done(result), "the game is done")
			await _pictures(1)
		# Back asks for Pause on each of these.
		await _back()
		await _pictures(1)
		check(page.pause != null, "paused from " + from)
		if page.pause != null:
			await _end_from_pause()
			_ended("after End party from " + from)
		unmount()


func test_new_party_leaves_only_the_lobby() -> void:
	await _shell()
	await _start()
	_party().end_party()
	await _pictures(1)
	await _press(page.ending, "NewParty")
	await _pictures(1)
	_lobby_alone("after New party")
