## A big screen's page with nothing new does nothing: over 60 pictures no write, no redraw and no words or rows worked
## out again, and a change still shows.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const TownState := preload("res://tests/town_state.gd")

const SCREEN_SIZE := Vector2i(844, 390)
const SAFE := Rect2(0, 0, 844, 390)
const PICTURES := 60
## Sixty of these are far short of the card's 3 s.
const SHORT_MS := 1
const FRAME_MS := 100
## Far past the end of a one-lap race.
const MOST_PICTURES := 1000

var page: Page
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


## To the card of a party with one player, under a host that only steps when a test says so.
func _to_card() -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_still.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = SAFE
	page.has_touch = func() -> bool: return true
	await mount(page, SCREEN_SIZE)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	_party().join(1, 1)
	_party().player(1).name = "Leo"
	page.host.party_host.options.laps = 1
	page.host.party_host.options.car_speed = 5.0
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	await _picture()


func _to_results() -> void:
	await _to_card()
	for i in MOST_PICTURES:
		if _party().phase == Party.Phase.RESULTS:
			break
		page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, Party.Phase.RESULTS, "phase")


func _to_board() -> void:
	await _to_card()
	_party().skip()
	await _picture()


func _to_end() -> void:
	await _to_card()
	_party().end_party()
	await _picture()


func _party() -> Party:
	return page.host.party_host.party


func _picture() -> void:
	page.host.picture(SHORT_MS)
	await settle()


func _pictures() -> void:
	for i in PICTURES:
		page.host.picture(SHORT_MS)
		await tree.process_frame


## How often anything on `under` is drawn anew over the pictures.
func _redraws(under: Control) -> int:
	var count: Array[int] = [0]
	var items: Array[Node] = under.find_children("*", "CanvasItem", true, false)
	items.append(under)
	for item: CanvasItem in items:
		item.draw.connect(func() -> void: count[0] += 1)
	await _pictures()
	return count[0]


func test_the_board_writes_nothing_while_names_and_sizes_stay() -> void:
	await _to_board()
	TownState.run(page.town.view)
	var writes := page.board.writes
	var signs: int = page.town.view.signs.writes
	await _pictures()
	eq([page.board.writes, page.town.view.signs.writes], [writes, signs], "writes over 60 pictures")
	_party().player(1).name = "WWWWWWWWWW"
	await _picture()
	TownState.run(page.town.view)
	check(page.town.view.signs.writes > signs, "a new name is written on the lot's card")
	eq(page.board.writes, writes, "the page's own words stay")


func test_an_uncovered_card_is_not_redrawn_or_rebuilt() -> void:
	await _to_card()
	var builds := page.card.builds
	eq(await _redraws(page.card), 0, "redraws")
	eq(page.card.builds, builds, "builds")
	_party().length = 7
	await _picture()
	eq(page.card.builds, builds + 1, "a new length")


func test_uncovered_results_are_not_redrawn_or_rebuilt() -> void:
	await _to_results()
	# The gains pop in once (star_number.gd): step that to its end, and nothing is drawn again after it.
	for tween: Tween in tree.get_processed_tweens():
		tween.custom_step(1.0)
	await tree.process_frame
	var plate := page.results_page.find_child("Gain0Plate", true, false) as Control
	eq(plate.scale, Vector2.ONE, "popped to its full size")
	var builds := page.results_page.builds
	eq(await _redraws(page.results_page), 0, "redraws")
	eq(page.results_page.builds, builds, "builds")
	_party().player(1).name = "Mia"
	await _picture()
	eq(page.results_page.builds, builds + 1, "a new name")


func test_an_uncovered_board_is_not_redrawn_or_rebuilt() -> void:
	await _to_board()
	var builds := page.board.builds
	eq(await _redraws(page.board), 0, "redraws")
	eq(page.board.builds, builds, "builds")
	_party().player(1).points = 7
	await _picture()
	eq(page.board.builds, builds + 1, "new points")
	_party().player(1).here = false
	await _picture()
	eq(page.board.builds, builds + 2, "somebody away")


func test_an_end_page_is_not_redrawn_or_rebuilt() -> void:
	await _to_end()
	var builds := page.ending.builds
	eq(await _redraws(page.ending), 0, "redraws")
	eq(page.ending.builds, builds, "builds")
	_party().player(1).here = false
	await _picture()
	eq(page.ending.builds, builds + 1, "somebody away")
	check(page.ending.again.disabled, "nobody to play again with")


func test_a_phones_pause_writes_nothing_while_nothing_changes() -> void:
	await _to_card()
	check(Asks.take(_party(), 1, Asks.What.PAUSE, _party().turn), "paused")
	await _picture()
	var writes := page.pause.writes
	eq(await _redraws(page.pause), 0, "redraws")
	eq(page.pause.writes, writes, "writes over 60 pictures")


func test_pause_links_its_shown_buttons_when_it_opens_and_when_they_change() -> void:
	await _to_card()
	# The big screen's own Pause shows no face, so no part of the card changes as it opens.
	check(Asks.take(_party(), Party.SCREEN, Asks.What.PAUSE, _party().turn), "paused")
	await _picture()
	var pause := page.pause
	eq(pause.keep.focus_neighbor_top, pause.keep.get_path_to(pause.end), "End party is above Keep playing")
	var writes := pause.writes
	await _pictures()
	eq(pause.writes, writes, "writes over 60 pictures")
	pause.end.pressed.emit()
	await settle()
	eq(pause.no.focus_neighbor_top, pause.no.get_path_to(pause.yes), "Yes is above No")
