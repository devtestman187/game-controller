## A page's half second passes by the engine's own pictures: nothing here calls pass_time() or picture() once the page is
## up, so a shell that feeds its pages no time leaves them dead. Every press is a real one, after real waiting.
extends "res://tests/party_whole_case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const StartPage := preload("res://scripts/start.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const PARTY_SCREEN := Vector2i(1280, 800)

## Past a page's 0.5 s, with room for the engine to smooth its frame times.
const PAST_FRESH_MS := 900

## Holds the port a host wants, so that it can't start.
var _holder: TCPServer


func unmount() -> void:
	if _holder != null:
		_holder.stop()
		_holder = null
	super()
	SavedJson.remove(HostPage.default_save_path)
	SavedJson.remove(NameFile.default_path)


func _engine_time() -> void:
	var until_ms := Time.get_ticks_msec() + PAST_FRESH_MS
	while Time.get_ticks_msec() < until_ms:
		await tree.process_frame


func _finger_on(page: Page, button: Button) -> void:
	finger(page.get_viewport(), button.get_global_rect().get_center())
	await settle()


func _take_the_port() -> void:
	_holder = TCPServer.new()
	eq(_holder.listen(0, LOOPBACK), OK, "port held")
	HostPage.default_port = _holder.get_local_port()


func test_back_works_on_a_tv_that_cannot_host() -> void:
	_take_the_port()
	var tv := await _page(Page.Kind.TV, PARTY_SCREEN)
	check(tv.host != null and tv.host.problem() != "", "it cannot host")
	await _engine_time()
	await _finger_on(tv, seen(tv, "Back") as Button)
	check(tv.host == null and tv.title.visible, "a finger's Back works")


func test_the_systems_back_works_where_hosting_cannot_start() -> void:
	_take_the_port()
	var start := (load("res://scenes/start.tscn") as PackedScene).instantiate() as StartPage
	start.args = PackedStringArray()
	start.results = SpeedResults.new(FakeResults.new())
	# A Back that runs out of pages would quit the test run.
	start.quit_app = func() -> void: pass
	await mount(start, PARTY_SCREEN)
	await settle()
	start.open("party")
	var shell := start.current as Page
	await settle()
	shell.title.main.pressed.emit()
	await settle()
	check(shell.host != null and shell.host.problem() != "", "it cannot host")
	await _engine_time()
	start.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle()
	check(shell.host == null and shell.title.visible, "the system's Back works")


func test_the_titles_button_takes_a_press_after_real_time() -> void:
	var page := await _page(Page.Kind.BIG, PARTY_SCREEN)
	await _engine_time()
	await _finger_on(page, page.title.main)
	check(page.host != null, "Host was pressed")


## A second big screen finds the party the first one started, and so saved.
func test_go_on_with_your_party_takes_a_press_after_real_time() -> void:
	await open_big()
	await add_phone("Mia")
	await start_three_games()
	var page := await _page(Page.Kind.BIG, PARTY_SCREEN)
	page.title.main.pressed.emit()
	await settle()
	var new_party := seen(page, "NewParty") as Button
	check(new_party != null, "the question is asked")
	if new_party == null:
		return
	await _engine_time()
	await _finger_on(page, new_party)
	check(seen(page, "NewParty") == null and page.lobby != null, "New party was pressed")


## The host's own _process runs here: its pictures are the pages' time.
func test_a_party_paused_with_nobody_here_takes_a_press_after_real_time() -> void:
	await open_big()
	party().join(1, 1)
	party().player(1).name = "Leo"
	big.lobby.refresh()
	await start_three_games()
	await to_phase(Party.Phase.GAME)
	party().set_here(1, false)
	big.host.set_process(true)
	for i in MOST_PICTURES:
		if big.pause != null:
			break
		await tree.process_frame
	check(big.pause != null, "it paused itself")
	if big.pause == null:
		return
	await _engine_time()
	await _finger_on(big, big.pause.end)
	check(big.pause != null and big.pause.questioning, "End party was pressed")


func test_a_joining_phones_page_takes_a_press_after_real_time() -> void:
	NameFile.new().keep("Mia")
	var page := await _page(Page.Kind.PHONE, PHONE_SIZE)
	page.title.main.pressed.emit()
	await settle()
	await _engine_time()
	await _finger_on(page, seen(page, "LeaveJoin") as Button)
	check(joining(page).phone == null and page.title.visible, "Back was pressed")
