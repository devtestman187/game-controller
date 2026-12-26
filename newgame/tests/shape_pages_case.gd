## Base of the tests of the party's pages for a Shape Race with phones: the big screen's shell and each phone's page,
## as the app makes them, over the real link on loopback. All take pictures of 100 ms. A game's end is made up: the
## Rally's result is handed to the party, and the match's clock is run out.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const PhonePage := preload("res://scripts/party/screens/phone_page.gd")
const JoinPage := preload("res://scripts/join/join_page.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const FakeSecretFile := preload("res://tests/fake_secret_file.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Result := preload("res://scripts/party/party_result.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const BIG := Vector2i(1920, 1080)
const SMALL := Vector2i(956, 440)
const NAMES: Array[String] = ["Ann", "Ben", "Cid", "Dot"]
const PICTURE_MS := 100
## A new page takes no press for 0.5 s, the goal for 1.2 s: pictures past each.
const FRESH_PICTURES := 7
const GOAL_PICTURES := 15
## Far past the 8 s of a moment and the search for a tray.
const MOST_PICTURES := 600

var page: Page
var phones: Array[PhonePage] = []
var _port := 0
var _save := ""
var _root_size := Vector2i.ZERO


func unmount() -> void:
	for phone in phones:
		phone.player.client.close()
	super()
	phones.clear()
	if page != null:
		HostPage.default_save_path = _save
		tree.root.size = _root_size
		page = null


## The big screen at its lobby with `count` phones in it, for three games; `px` is what the host reads its size by.
func open_party(count: int, px := BIG) -> void:
	_save = HostPage.default_save_path
	_root_size = tree.root.size
	HostPage.default_save_path = run_path("shape_pages.json")
	SavedJson.remove(HostPage.default_save_path)
	SetupFile.new().set_length(3)
	tree.root.size = px
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	await mount(page, BIG)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in count:
		await add_phone(NAMES[i])
	go()


func add_phone(wanted: String) -> void:
	var phone := PhonePage.new()
	var player := phone.player
	player.interfaces = JoinPage.default_interfaces
	player.finder = JoinPage.default_finder.call(player.interfaces)
	player.last_host = JoinPage.default_last_host.call()
	player.client.secret_file = FakeSecretFile.new()
	player.client.set_player_name(wanted)
	await mount(phone, SMALL)
	player.set_process(false)
	phone.lay_out(Rect2(Vector2.ZERO, SMALL))
	phones.append(phone)
	link(phone)


## The phone types the code on the screen; with the secret it kept it gets its seat again.
func link(phone: PhonePage) -> void:
	var client := phone.player.client
	eq(client.start("127.0.0.1", page.host.server.port(), page.host.server.code()), OK, "phone started")
	for i in MOST_PICTURES:
		picture()
		if client.state() == JoinClient.State.PLAYING and client.party() != null:
			# A first join opens the picking page over the lobby.
			phone.look.close()
			return
	check(false, "the phone is in")


func picture() -> void:
	for phone in phones:
		phone.player.picture(PICTURE_MS)
	page.host.picture(PICTURE_MS)
	OS.delay_msec(2)


func go(pictures := 4) -> void:
	OS.delay_msec(20)
	for i in pictures:
		picture()


func party() -> Party:
	return page.host.party_host.party


func pictures_to(phase: Party.Phase) -> void:
	for i in MOST_PICTURES:
		if party().phase == phase:
			break
		picture()
	eq(party().phase, phase, "the phase")
	go()


## The big screen asks, in the turn it shows.
func screen(what: Asks.What) -> void:
	check(page.host.party_host.ask(what, party().turn), "the screen asks %d" % what)
	go()


## Phone `at` asks, in the turn it was last told.
func tap(at: int, what: String) -> void:
	var client := phones[at].player.client
	check(client.ask(what, client.party().turn), "phone %d asks %s" % [at, what])
	go()


func child(named: String) -> Control:
	return page.find_child(named, true, false) as Control


## The names of the big screen's pages that are seen.
func big_up() -> Array[String]:
	var out: Array[String] = []
	var all: Dictionary[String, Control] = {"lobby": page.lobby, "goal": page.goal, "teams": child("TeamsPage"),
		"card": page.card, "rally": page.rally, "shape": child("ShapePlace"), "results": page.results_page,
		"reward": page.reward, "board": page.board, "end": page.ending}
	for named in all:
		if all[named] != null and all[named].is_visible_in_tree():
			out.append(named)
	return out


## The names of the pages seen on this phone, Pause among them.
func phone_up(at: int) -> Array[String]:
	var pages := phones[at].pages
	var out: Array[String] = []
	var all: Dictionary[String, Control] = {"lobby": pages.lobby, "goal": pages.goal, "teams": pages.teams,
		"card": pages.card, "game": pages.game, "hand": pages.shape, "results": pages.results,
		"reward": pages.reward, "board": pages.board, "end": pages.ended, "pause": pages.pause}
	for named in all:
		if all[named].is_visible_in_tree():
			out.append(named)
	return out


## These pages and no other are up, on the big screen and on every phone.
func shows(big: Array[String], small: Array[String], at: String) -> void:
	eq(big_up(), big, "big screen " + at)
	for i in phones.size():
		eq(phone_up(i), small, "phone %d %s" % [i, at])


func start_party() -> void:
	screen(Asks.What.START)
	eq(party().phase, Party.Phase.GOAL, "the goal")


## From a card through the Rally to its results, which are made up.
func rally_to_results() -> void:
	pictures_to(Party.Phase.GAME)
	var result := Result.new()
	for player in party().players:
		result.places.append(player.number)
	check(party().game_done(result), "judged")
	go()


## Every phone says it is ready.
func all_ready() -> void:
	go(FRESH_PICTURES)
	for i in phones.size():
		tap(i, "ready")


## From a card until the match plays.
func to_match() -> void:
	pictures_to(Party.Phase.GAME)
	var game := page.host.party_host.shape
	for i in MOST_PICTURES:
		if game.game_match != null and game.count_left_ms == 0:
			return
		picture()
	check(false, "the match plays")


## The match's clock runs out.
func match_to_results() -> void:
	page.host.party_host.shape.game_match.time_left_s = 0.1
	pictures_to(Party.Phase.RESULTS)
