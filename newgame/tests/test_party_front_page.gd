## Every page of the shell takes no press in its first moment: each one, as it comes to the front, is the page the press
## guard watches. Asked through the system's Back, which is a press of its own.
extends "res://tests/party_pause_case.gd"

const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")
const FrontWatch := preload("res://scripts/party/screens/front_watch.gd")
const Result := preload("res://scripts/party/party_result.gd")
## Past a page's 0.5 s and a swallowed press's own quiet, and not yet the 1.5 s of the end and the moment.
const SHORT_S := 1.0


## The page that just came is guarded, for the short wait or the long one; then a press counts.
func _guarded(named: String, long := false) -> void:
	page.pass_time(0.0)
	check(page.swallows_back(), named + " takes no press at once")
	page.pass_time(SHORT_S)
	eq(page.swallows_back(), long, named + " still waits after a second")
	page.pass_time(Fresh.END_FRESH_S)
	check(not page.swallows_back(), named + " takes one then")


func _open(kind: Page.Kind) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	await mount(page, SCREENS[1][0])


func _press(on: Control, named: String) -> void:
	(on.find_child(named, true, false) as Button).pressed.emit()


func _next_step() -> void:
	_party().next_step()
	await _pictures(1)


func test_the_pages_of_a_party() -> void:
	players = 2
	await _to_card(SCREENS[1], Page.Kind.BIG, Party.GOAL_MS)
	_party().kinds.assign([Result.Game.RALLY, Result.Game.SHAPE_RACE])
	_guarded("the goal")
	await _next_step()
	_guarded("the card")
	page.host.picture(Party.CARD_MS)
	page.pass_time(0.0)
	check(not page.swallows_back(), "the running race takes a press at once")
	_party().pause(Party.SCREEN)
	await _pictures(1)
	_guarded("Pause")
	page.pause.end.pressed.emit()
	_guarded("the question to end the party")
	_party().go_on()
	await _pictures(1)
	var result := Result.new()
	result.places = [1, 2] as Array[int]
	_party().game_done(result)
	await _pictures(1)
	_guarded("the results")
	await _next_step()
	_guarded("the moment after a game", true)
	await _next_step()
	_guarded("the board")
	await _next_step()
	eq(_party().phase, Party.Phase.TEAMS, "the second game has sides")
	_guarded("the sides' page")
	_party().end_party()
	await _pictures(1)
	_guarded("the end", true)


## Also where another page is seen under the game, as none is today.
func test_no_page_is_watched_on_a_running_game() -> void:
	await _to_card()
	page.host.picture(Party.CARD_MS)
	check(page.rally != null, "the race is on the screen")
	page.lobby.visible = true
	page.pass_time(0.0)
	check(not page.swallows_back(), "a press counts at once")


## A game's picture has no time to spare: only what may stand over the game is asked for.
func test_a_running_game_asks_no_other_gate() -> void:
	var asked: Array[int] = [0, 0]
	var on: Array[bool] = [true]
	var over := func() -> Control:
		asked[0] += 1
		return null
	var other := func() -> Control:
		asked[1] += 1
		return null
	var watch := FrontWatch.new([over], func() -> bool: return on[0], [other])
	for i in 60:
		watch.step(0.0)
	eq(asked, [60, 0] as Array[int], "asked in 60 pictures of a game")
	check(watch.front() == null, "no page is in front")
	on[0] = false
	watch.step(0.0)
	eq(asked[1], 1, "asked once the game is over")


func test_the_pages_around_the_lobby() -> void:
	await _open(Page.Kind.BIG)
	_guarded("the title")
	page.title.main.pressed.emit()
	page.host.set_process(false)
	_party().join(1, 1)
	await _pictures(1)
	_guarded("the lobby")
	_press(page.lobby, "Start")
	_guarded("setup")
	page.setup.more_chosen.emit()
	_guarded("More")
	page.go_back()
	page.go_back()
	page.settings.open_over(page.lobby, page.lobby.focus_settings)
	_guarded("Settings")
	page.settings.page.music_chosen.emit()
	_guarded("Sound")
	page.go_back()
	page.settings.page.name_chosen.emit()
	_guarded("the name page of Settings")


func test_the_name_pages_of_a_phone_and_of_play_here() -> void:
	await _open(Page.Kind.PHONE)
	page.asked.emit(&"join")
	check(page.joining.name_page() != null, "a first join asks for the name")
	_guarded("the name page before joining")
	page.go_back()
	page.asked.emit(&"play")
	page.host.set_process(false)
	(page.find_child("LookPage", false, false) as Control).emit_signal("change_name")
	_guarded("the name page of Play here")


func test_the_question_about_a_saved_party() -> void:
	await _to_card()
	check(page.host.has_saved(), "its Start saved it")
	page.get_parent().remove_child(page)
	page.queue_free()
	var kept := HostPage.default_save_path
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	await mount(page, SCREENS[1][0])
	eq(HostPage.default_save_path, kept, "the same file")
	page.title.main.pressed.emit()
	check(page.lobby == null, "the question stands before the lobby")
	_guarded("the question about it")
