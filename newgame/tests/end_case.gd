## A party that is over, through the real shell, for the tests of the end page.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const TownState := preload("res://tests/town_state.gd")

const TV: Array = [Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)]
const SMALL: Array = [Vector2i(844, 390), Rect2(0, 0, 844, 390)]
const PHONE: Array = [Vector2i(956, 440), Rect2(62, 0, 832, 419)]
const TABLET: Array = [Vector2i(1280, 800), Rect2(0, 0, 1280, 800)]
const FRAME_MS := 100
const NAMES: Array[String] = ["WWWWWWWWWW", "Ava", "Sam", "Mia"]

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


## A party that is over, `points` by seat and `floors` floors in every house. The town is not run: it builds as the
## pictures pass.
func _to_end(points: Array[int], screen: Array = TV, floors := 0) -> bool:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_end_town.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = screen[1]
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in points.size():
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = NAMES[i]
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().skip()
	await _picture()
	for i in points.size():
		_party().player(i + 1).points = points[i]
	_give_houses(points.size(), floors)
	_party().end_party()
	await _picture()
	check(page.ending != null, "an end page is there")
	return page.ending != null


func _party() -> Party:
	return page.host.party_host.party


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


func _stand() -> void:
	TownState.run(page.town.view)
	await settle()


func _built(path: String) -> Node3D:
	return page.town.view.get_node_or_null("Built/" + path) as Node3D


func _named(called: String) -> Control:
	return page.ending.find_child(called, true, false) as Control


func _words(called: String) -> String:
	var label := _named(called) as Label
	return "" if label == null or not label.is_visible_in_tree() else label.text


## Every seat has `games` games of 3 stars, so its house has that many floors.
func _give_houses(seats: int, games: int) -> void:
	for i in seats:
		var player := _party().player(i + 1)
		player.entries.clear()
		for game in games:
			player.entries.append(Entry.of("", 3))
