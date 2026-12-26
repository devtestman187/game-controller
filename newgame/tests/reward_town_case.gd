## For the big screen's page after a game: the real shell brought to it through a real lobby, with a game's result given
## by hand, so that the moment's time is the test's own (the host steps only in picture()).
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const TownState := preload("res://tests/town_state.gd")
const Town := preload("res://scripts/house/house_town.gd")

const TV := Vector2i(1920, 1080)
const FRAME_MS := 100
## The spec's 8 s of the reward, its 1.5 s without a press, and the get-ready card's 3 s.
const REWARD_MS := 8000
const DEAF_MS := 1500
const CARD_MS := 3000

var page: Page
## The town as built, taken before the reward's moment moves anything; empty when _to_reward did not prepare it.
var settled := {}
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


func _mount(screen := TV) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_reward_town.json")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = Rect2(Vector2.ZERO, screen)
	page.has_touch = func() -> bool: return true
	await mount(page, screen)
	page.title.main.pressed.emit()
	page.host.set_process(false)


func _party() -> Party:
	return page.host.party_host.party


func _picture(ms := FRAME_MS) -> void:
	page.host.picture(ms)
	await settle()


func _click(button: Button, waited := true) -> void:
	if waited:
		past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = button.get_global_rect().get_center()
		e.global_position = e.position
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


## Two players, or as many as given, at the results of a Rally that player 1 won, over the standing race, or of the game
## given.
func _to_results(games_played := 0, result: Result = null, screen := TV, players := 2) -> bool:
	NetSavedJson.remove(run_path("party_reward_town.json"))
	await _mount(screen)
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = ["WWWWWWWWWW", "Ava", "Bo", "Cy"][i]
	page.lobby.refresh()
	await settle()
	await _click(page.lobby.find_child("Start", true, false) as Button)
	await _click(page.setup.find_child("Start", true, false) as Button)
	past_goal(_party())
	_party().games_played = games_played
	_party().step(CARD_MS)
	await _picture()
	if result == null:
		result = Result.new()
		result.places.assign(range(1, players + 1))
	check(_party().game_done(result), "the game is taken")
	await _picture()
	check(page.results_page != null, "a results page")
	return page.results_page != null


## Runs every queued step of the town.
func _prepare() -> void:
	TownState.run(page.town.view)
	await settle()


func _to_reward(prepared := true, games_played := 0, screen := TV, players := 2) -> bool:
	if not await _to_results(games_played, null, screen, players):
		return false
	settled = {}
	if prepared:
		await _prepare()
		settled = TownState.of(_view())
	await _click(page.results_page.next)
	eq(_party().phase, Party.Phase.REWARD, "the reward")
	check(page.reward != null, "a reward page is there")
	return page.reward != null


func _view() -> Town:
	var view: Node3D = page.town.view
	return view as Town


func _words(index := 0) -> Label:
	return page.reward.find_child("Words%d" % index, true, false) as Label


func _said(label: Label) -> String:
	return label.text.replace("\n", " ") if label != null else ""
