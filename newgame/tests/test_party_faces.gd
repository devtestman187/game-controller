## One head a player, on every page: the race's flat head of their seat, so a child finds their car by it; gray while
## they are away. And the end page's crowns, on the champions' heads, with everybody's points under their names.
extends "res://tests/join_net_case.gd"

const Face := preload("res://scripts/race/race_party_face.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const FRAME_MS := 100
const NAMES: Array[String] = ["Abe", "Bo", "Cal", "Dee"]
## Seats 1 to 4: the colors of their cars and the hats their drivers wear in the race.
const SEAT_COLORS: Array[String] = ["#2e86de", "#f08a24", "#8e5cc9", "#1aa59a"]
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
func _open(screen: Array = SCREENS[1]) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = "res://build/probe/party_faces.json"
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = screen[1]
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])


func _to_lobby(players: int, screen: Array = SCREENS[1]) -> void:
	await _open(screen)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = NAMES[i]
	page.lobby.refresh()
	await settle()


## The first game is skipped, so no race has to run.
func _to_board(players: int, screen: Array = SCREENS[1]) -> void:
	await _to_lobby(players, screen)
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().skip()
	await _picture()


func _to_end(points: Array[int], screen: Array = SCREENS[1]) -> bool:
	await _to_board(points.size(), screen)
	for i in points.size():
		_party().player(i + 1).points = points[i]
	_party().end_party()
	await _picture()
	check(page.ending != null, "an end page is there")
	return page.ending != null


func _party() -> Party:
	return page.host.party_host.party


func _picture() -> void:
	page.host.picture(FRAME_MS)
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


func _place(on: Control, at: int, part: String) -> Control:
	return on.find_child("Place%d" % at, true, false).get_node(part) as Control


## The row's heads are those of the players in `seats`, left to right.
func _check_row(on: Control, seats: Array[int], away: Array[int], at: String) -> void:
	for i in seats.size():
		var same := _shows(_place(on, i, "Face")) == _head(seats[i], away.has(seats[i]))
		check(same, "%s: place %d shows seat %d's head" % [at, i, seats[i]])


func test_the_title_shows_the_four_race_heads() -> void:
	await _open()
	for i in 4:
		check(_shows(page.title.find_child("Face%d" % i, true, false)) == _head(i + 1), "title head %d" % i)


func test_lobby_board_and_end_show_each_players_race_head() -> void:
	await _to_lobby(4)
	_check_row(page.lobby, [1, 2, 3, 4], [], "lobby")
	unmount()
	await _to_board(4)
	_check_row(page.board, [1, 2, 3, 4], [], "board")
	unmount()
	if await _to_end([4, 3, 2, 1]):
		_check_row(page.ending, [1, 2, 3, 4], [], "end")


func test_pause_shows_the_race_head_of_who_paused() -> void:
	await _to_board(4)
	_party().pause(4)
	await _picture()
	check(page.pause != null and _shows(page.pause.face) == _head(4), "seat 4's head on Pause")


func test_an_away_players_race_head_is_gray() -> void:
	await _to_board(2)
	_party().set_here(2, false)
	await _picture()
	_check_row(page.board, [1, 2], [2], "board")
	_party().set_here(2, true)
	await _picture()
	_check_row(page.board, [1, 2], [], "board, back again")


func test_a_head_is_painted_once_for_every_page_and_picture() -> void:
	await _to_lobby(2)
	var first: Texture2D = (_place(page.lobby, 1, "Face") as TextureRect).texture
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().skip()
	await _picture()
	check((_place(page.board, 1, "Face") as TextureRect).texture == first, "the board has the lobby's picture")
	await _picture()
	check((_place(page.board, 1, "Face") as TextureRect).texture == first, "still the same picture")


func test_every_end_box_shows_its_points_under_the_name() -> void:
	if not await _to_end([2, 7, 3]):
		return
	var shown: Array[String] = []
	for i in 3:
		var points := _place(page.ending, i, "Points") as Label
		shown.append(points.text if points.is_visible_in_tree() else "")
		check(points.position.y >= _place(page.ending, i, "Name").get_rect().end.y - 0.5, "under the name %d" % i)
	# Best first.
	eq(shown, ["7", "3", "2"] as Array[String], "total points")


## A crown's shape fills its square from 0.12 down to 0.84; its foot lies on the head, whose top is 0.23 down the
## head's picture. It is at least as wide as the head's picture, where the crown under the name was half that.
func test_each_winner_wears_a_large_crown_on_the_head() -> void:
	for screen: Array in SCREENS:
		for points: Array[int] in [[999] as Array[int], [1, 999, 1, 1] as Array[int], [999, 999, 999, 999] as Array[int]]:
			if await _to_end(points, screen):
				_check_crowns(points, "%s %s" % [screen[0], points])
			unmount()


## Winners stand first, so the first `count` places are theirs.
func _check_crowns(points: Array[int], at: String) -> void:
	var count := points.count(points.max())
	var title := page.ending.find_child("Title", true, false) as Control
	for i in points.size():
		var mark := _place(page.ending, i, "Mark")
		eq(mark.is_visible_in_tree(), i < count, "crown at place %d %s" % [i, at])
		if i >= count:
			continue
		var head := _place(page.ending, i, "Face").get_global_rect()
		var crown := mark.get_global_rect()
		check(crown.size.x >= head.size.x, "as wide as the head %s: %s on %s" % [at, crown, head])
		check(crown.size.y >= head.size.y * 0.7, "high %s: %s on %s" % [at, crown, head])
		check(absf(crown.get_center().x - head.get_center().x) < 1.0, "over its middle " + at)
		var foot := (crown.position.y + crown.size.y * 0.84 - head.position.y) / head.size.y
		check(foot >= 0.18 and foot <= 0.35, "its foot on the head %s: %.2f" % [at, foot])
		var box := _place(page.ending, i, "Face").get_parent_control().get_global_rect()
		var top := crown.position.y + crown.size.y * 0.12
		check(top >= box.position.y - 0.5, "inside its box " + at)
		if title.is_visible_in_tree():
			check(top >= title.get_global_rect().end.y - 0.5, "under the title " + at)
