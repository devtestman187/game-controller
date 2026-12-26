## One head a player, on every page: the race's flat head of their seat, so a child finds their car by it; gray while
## they are away. On the board and at the end the town's toys wear the same color and hat.
extends "res://tests/join_net_case.gd"

const Face := preload("res://scripts/race/race_party_face.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const TownState := preload("res://tests/town_state.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SCREEN: Array = [Vector2i(844, 390), Rect2(0, 0, 844, 390)]
const FRAME_MS := 100
const NAMES: Array[String] = ["Abe", "Bo", "Cal", "Dee"]
## Seats 1 to 4: the colors of their cars and the hats their drivers wear in the race.
const SEAT_COLORS: Array[String] = ["#3494f3", "#f58703", "#8124bd", "#1acfbe"]
const SEAT_HATS: Array[String] = ["ears", "antenna", "bow", "cap"]
const AWAY := "#a6a6a6"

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


## The shell on its title, under a host that only steps when a test says so.
func _open() -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_faces.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = SCREEN[1]
	page.has_touch = func() -> bool: return true
	await mount(page, SCREEN[0])


func _to_lobby(players: int) -> void:
	await _open()
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = NAMES[i]
	page.lobby.refresh()
	await settle()


## The first game is skipped, so no race has to run.
func _to_board(players: int) -> void:
	await _to_lobby(players)
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().skip()
	await _picture()


func _party() -> Party:
	return page.host.party_host.party


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


func _stand() -> void:
	TownState.run(page.town.view)
	await settle()


## The race's head of this seat, as bytes.
func _head(seat: int, away := false) -> PackedByteArray:
	var color := Color(AWAY if away else SEAT_COLORS[seat - 1])
	return Face.paint(color, SEAT_HATS[seat - 1]).get_image().get_data()


func _shows(face: Node) -> PackedByteArray:
	var picture := face as TextureRect
	if picture == null or picture.texture == null:
		return PackedByteArray()
	return picture.texture.get_image().get_data()


## What the lot's toy was built with: [color, hat]. The key also names the animal and face; a bear with no hat is what
## showed "ears", and each other animal with no hat stands in with its own.
func _toy(index: int) -> Array:
	var lot := page.town.view.get_node_or_null("Built/Lot%d" % index)
	if lot == null:
		return []
	var stands: Array = lot.get_meta("stands")
	var key: String = stands[0]
	var hat: String = stands[1]
	var look := PlayerLook.new(key.get_slice(":", 1).to_int(), hat, key.get_slice(":", 2))
	return ["%s:%s" % [key.get_slice(":", 0), key.get_slice(":", 1)], look.drawn_hat()]


## Whether the house says its player is away: the words on its foundation and a toy without the seat's color.
func _shown_away(index: int) -> Array:
	var words := page.town.view.writing_of(index).get_node("Away") as Label
	var toy := page.town.view.toy_of(index)
	return [words.visible, words.text, TownState.painted(toy, Color(SEAT_COLORS[index]))]


func test_the_board_s_and_the_end_s_toys_wear_each_seats_color_and_hat() -> void:
	await _to_board(4)
	await _stand()
	for i in 4:
		eq(_toy(i), ["0:%d" % i, SEAT_HATS[i]], "board, seat %d" % (i + 1))
	_party().end_party()
	await _picture()
	await _stand()
	for i in 4:
		eq(_toy(i), ["0:%d" % i, SEAT_HATS[i]], "end, seat %d" % (i + 1))
		check(TownState.painted(page.town.view.toy_of(i), Color(SEAT_COLORS[i])), "end, color %d" % (i + 1))


func test_pause_shows_the_race_head_of_who_paused() -> void:
	await _to_board(4)
	_party().pause(4)
	await _picture()
	check(page.pause != null and _shows(page.pause.face) == _head(4), "seat 4's head on Pause")


func test_an_away_player_is_said_to_be_away_on_their_house() -> void:
	await _to_board(2)
	await _stand()
	eq(_shown_away(1), [false, "is away", true], "here: no words, the toy in color")
	_party().set_here(2, false)
	await _picture()
	await _stand()
	eq(_shown_away(1), [true, "is away", false], "away: the words and a gray toy")
	_party().set_here(2, true)
	await _picture()
	await _stand()
	eq(_shown_away(1), [false, "is away", true], "back again")


func test_a_head_is_painted_once_for_every_page_and_picture() -> void:
	await _to_board(2)
	await _stand()
	_party().pause(2)
	await _picture()
	var first := page.pause.face.texture
	check(first == Face.paint(Color(SEAT_COLORS[1]), SEAT_HATS[1]), "Pause has the race's picture")
	_party().set_here(2, false)
	await _picture()
	var gray := page.pause.face.texture
	check(gray == Face.paint(Color(AWAY), SEAT_HATS[1]), "the gray head is the race's picture")
	await _picture()
	check(page.pause.face.texture == gray, "still the same picture")
