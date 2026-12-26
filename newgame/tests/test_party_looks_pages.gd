## The big screen's pages show the head each player picked, not the one of their seat: a child finds themselves by it.
## A new pick shows at once; away stays gray with the player's own hat.
extends "res://tests/join_net_case.gd"

const Head := preload("res://tests/flat_head.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Away := preload("res://scripts/party/screens/away_heads.gd")
const LostPage := preload("res://scripts/party/screens/lost_page.gd")
const ResultsPage := preload("res://scripts/party/screens/results_page.gd")
const TownState := preload("res://tests/town_state.gd")

const SCREEN_SIZE := Vector2i(844, 390)
const FRAME_MS := 100
## Color 7 of the eight. The hats picked with it are not its own (the bow).
const GREEN := "#2a8448"
## Color 6 of the eight.
const RED := "#f20000"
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


## A lobby of two on the big screen, seat 1 with color 7 and `hat`; the host only steps when a test says so.
func _to_lobby(hat := "antenna") -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_looks_pages.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = Rect2(Vector2.ZERO, SCREEN_SIZE)
	page.has_touch = func() -> bool: return true
	await mount(page, SCREEN_SIZE)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in 2:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = ["Abe", "Bo"][i]
	_pick(7, hat)
	await _picture()


func _to_board(hat := "antenna") -> void:
	await _to_lobby(hat)
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().skip()
	await _picture()


func _party() -> Party:
	return page.host.party_host.party


func _pick(color: int, hat: String) -> void:
	var picked := PlayerLook.read(color, hat, null, null)
	check(Looks.wish(_party().players, _party().player(1), picked), "the pick is taken")


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


func _bytes(texture: Texture2D) -> PackedByteArray:
	return PackedByteArray() if texture == null else texture.get_image().get_data()


func _head(color: String, hat: String) -> PackedByteArray:
	# Seat 1 holds color 7 unless a test gives it color 6.
	return _bytes(Head.of(Color(color), 6 if color == RED else 7, hat))


# What the first lot's holder says it was built with (house_town.gd): [color set and number, hat, ...]. The key also
# names the animal and face; a bear with no hat is what showed "ears".
func _stands() -> Array:
	TownState.run(page.town.view)
	var lot := page.town.view.get_node_or_null("Built/Lot0")
	if lot == null:
		return []
	var stands: Array = lot.get_meta("stands")
	var key: String = stands[0]
	var hat: String = stands[1]
	if hat == "none" and key.get_slice(":", 2) == "bear":
		hat = "ears"
	return ["%s:%s" % [key.get_slice(":", 0), key.get_slice(":", 1)], hat]


# The plate behind the first house's writing: the player's color, darkened by 0.6.
func _town_edge() -> Color:
	var writing := page.town.view.writing_of(0)
	if writing == null:
		return Color.BLACK
	return ((writing.get_node("Plate") as Panel).get_theme_stylebox("panel") as StyleBoxFlat).bg_color


func test_the_lobby_s_toy_and_card_are_the_picked_ones_and_follow_each_new_pick() -> void:
	await _to_lobby()
	eq(_stands(), ["0:7", "antenna"], "the green toy with the antenna")
	eq(_town_edge(), Color(GREEN).darkened(0.6), "a green plate")
	_pick(7, "ears")
	await _picture()
	eq(_stands(), ["0:7", "ears"], "a new hat shows")
	_pick(6, "ears")
	await _picture()
	eq(_stands(), ["0:6", "ears"], "a new color shows")
	eq(_town_edge(), Color(RED).darkened(0.6), "a red plate")


func test_the_board_s_toy_and_card_are_the_picked_ones_and_follow_each_new_pick() -> void:
	await _to_board()
	eq(_stands(), ["0:7", "antenna"], "the green toy with the antenna")
	_pick(7, "ears")
	await _picture()
	eq(_stands(), ["0:7", "ears"], "a new hat shows")
	_pick(6, "ears")
	await _picture()
	eq(_stands(), ["0:6", "ears"], "a new color shows")
	eq(_town_edge(), Color(RED).darkened(0.6), "a red plate")


func test_the_end_s_toy_and_plate_are_the_picked_ones_and_follow_a_new_pick() -> void:
	await _to_board()
	_party().end_party()
	await _picture()
	eq(_stands(), ["0:7", "antenna"], "the green toy with the antenna")
	eq(_town_edge(), Color(GREEN).darkened(0.6), "a green plate")
	_pick(7, "ears")
	await _picture()
	eq(_stands(), ["0:7", "ears"], "a new hat shows")


func test_pause_shows_the_pausers_picked_head_and_it_gray_while_away() -> void:
	await _to_board()
	_party().pause(1)
	await _picture()
	check(page.pause != null and _bytes(page.pause.face.texture) == _head(GREEN, "antenna"), "their own head")
	_party().set_here(1, false)
	await _picture()
	check(page.pause != null and _bytes(page.pause.face.texture) == _head(AWAY, "antenna"), "gray, with the antenna")


## The lost page is a phone's: it is given the look, the seat alone does not say it.
func test_the_lost_page_shows_the_look_it_is_given() -> void:
	var lost := LostPage.new()
	await mount(lost, SCREEN_SIZE)
	lost.show_seat(1, PlayerLook.new(7, "antenna"))
	var face := lost.find_child("LostFace", true, false) as TextureRect
	check(_bytes(face.texture) == _head(GREEN, "antenna"), "the green head with the antenna")


func test_the_away_sign_is_gray_with_the_players_own_hat_and_follows_it() -> void:
	var view := Away.new()
	await mount(view, Vector2i(1920, 1080))
	view.lay_out(Rect2(0, 0, 1920, 1080), 1080.0)
	var player := Player.new()
	player.seat = 1
	player.name = "Abe"
	player.here = false
	player.look.color = 7
	player.look.animal = "dino"
	player.look.hat = "antenna"
	var players: Array[Player] = [player]
	view.show_players(players)
	var face := view.find_child("AwayFace", true, false) as TextureRect
	check(_bytes(face.texture) == _head(AWAY, "antenna"), "gray, with the antenna")
	player.look.hat = "none"
	player.look.animal = "bear"
	view.show_players(players)
	check(_bytes(face.texture) == _head(AWAY, "ears"), "a new hat shows")


func test_a_puzzles_results_show_the_picked_head() -> void:
	await _to_lobby()
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.places = [1] as Array[int]
	result.finished = true
	_party().last_result = result
	_party().phase = Party.Phase.RESULTS
	var results := ResultsPage.new()
	page.add_child(results)
	results.lay_out(Rect2(Vector2.ZERO, SCREEN_SIZE), 0.0)
	results.show_host(page.host)
	await settle()
	var want := _head(GREEN, "antenna")
	var shown := results.find_children("*", "TextureRect", true, false).filter(
		func(one: TextureRect) -> bool: return _bytes(one.texture) == want)
	eq(shown.size(), 1, "the green head with the antenna is on the page")


## The pages and the race show one flat head, painted once.
func test_a_picked_cap_is_the_races_head_and_is_not_painted_twice() -> void:
	HeadPicture.forget()
	await _to_board("cap")
	_party().pause(1)
	_party().set_here(1, false)
	await _picture()
	var race := Head.of(Color(AWAY), 7, "cap")
	check(page.pause != null and page.pause.face.texture == race, "the very picture the race paints, gray while away")
