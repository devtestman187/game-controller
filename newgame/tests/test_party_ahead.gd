## A race's pictures and drivers are made once and used again, and what can be made ahead is made while the get-ready
## card stands, one piece a picture of at most 15 ms, so that the card's own count stays smooth.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")

const SIZE := Vector2i(956, 440)
## A screen's picture at 60 a second.
const FRAME_MS := 16
## A rally has four cars, one of each color. Each needs a plain and a happy face, and a driver for each of the seven
## poses: plain, turning right, turning left, gaining, bump, bumped and winning.
const CARS := 4
const FACES := CARS * 2
const DRIVERS := CARS * 7
## With nothing made before, the card also builds the town, in 14 pieces (see test_party_still_ahead.gd), and works
## out each driver's head, then the outline of each pose's driver and then each car's own.
const TOWN := 14
const PIECES := TOWN + FACES + CARS + DRIVERS + DRIVERS + CARS
const PIECE_LIMIT_MS := 15.0
## The card stands 3 s: 188 pictures of 16 ms. Well inside that.
const CARD_PICTURES := 100
## The cards the pictures are timed over.
const TIMED_CARDS := 3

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


## A party of one player, its card just up, with nothing kept from before.
func _to_card() -> CardPage:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_ahead.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	await mount(page, SIZE)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	_party().join(1, 1)
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	Face.forget()
	DriverMesh.forget()
	Scenery.forget()
	Poses.forget()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	page.host.picture(0)
	await settle()
	check(page.card != null, "the card is up")
	return page.card


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


func test_a_face_is_painted_once() -> void:
	Face.forget()
	var first := Face.paint(Color.RED, "ears")
	check(Face.paint(Color.RED, "ears") == first, "the same picture again")
	eq(Face.kept(), 1, "faces kept")
	check(Face.paint(Color.RED, "ears", true) != first, "the happy face is another")
	check(Face.paint(Color.BLUE, "ears") != first, "another color is another")
	check(Face.paint(Color.RED, "bow") != first, "another hat is another")
	eq(Face.kept(), 4, "faces kept")


func test_a_driver_is_built_once_and_wears_the_race_s_own_material() -> void:
	DriverMesh.forget()
	var looks: Array[CarLook] = [CarLook.new("a", 0, "ears")]
	var first := DriverMesh.new(Kit.new(), looks)
	var kit := Kit.new()
	var second := DriverMesh.new(kit, looks)
	for pose: DriverState.Kind in [DriverState.Kind.PLAIN, DriverState.Kind.TURN, DriverState.Kind.WIN]:
		check(second.mesh_of("a", pose, 1) == first.mesh_of("a", pose, 1), "pose %d is not built again" % pose)
	check(second.mesh_of("a", DriverState.Kind.TURN, -1) != second.mesh_of("a", DriverState.Kind.TURN, 1),
		"left and right are two")
	check(second.mesh_of("a", DriverState.Kind.WIN, 1).surface_get_material(0) == kit.material, "one material")
	eq(DriverMesh.kept(), 7, "drivers kept")


## One card from nothing: each picture makes at most one piece and all are made. Lowers each picture's entry in
## `fastest_ms` to what it took this time.
func _time_a_card(fastest_ms: Array[float]) -> void:
	var card := await _to_card()
	eq(card.ahead.left(), PIECES, "to make")
	for i in CARD_PICTURES:
		var before := card.ahead.left()
		var from := Time.get_ticks_usec()
		_pictures(1)
		fastest_ms[i] = minf(fastest_ms[i], (Time.get_ticks_usec() - from) / 1000.0)
		check(before - card.ahead.left() <= 1, "one piece a picture, made %d" % (before - card.ahead.left()))
	eq(card.ahead.left(), 0, "all made while the card stands")


## The limit is on the work in a picture, but the clock also counts the time this process waits for a busy PC. Such a
## wait hits one picture by chance, while a slow piece is slow on every card: so each picture counts at its fastest.
func test_the_card_makes_one_piece_a_picture_until_all_are_made() -> void:
	var fastest_ms: Array[float] = []
	fastest_ms.resize(CARD_PICTURES)
	fastest_ms.fill(INF)
	for i in TIMED_CARDS:
		if i > 0:
			unmount()
		await _time_a_card(fastest_ms)
	var slowest: float = fastest_ms.max()
	check(slowest <= PIECE_LIMIT_MS, "a card's picture took %.1f ms" % slowest)
	eq(Face.kept(), FACES, "faces")
	eq(DriverMesh.kept(), DRIVERS, "drivers")


## The race and its results take what the card made: nothing is painted or built again.
func test_the_race_and_its_results_make_nothing_again() -> void:
	await _to_card()
	_pictures(CARD_PICTURES)
	for i in 300:
		if page.rally != null:
			break
		page.host.picture(100)
	check(page.rally != null, "the race is up")
	eq(Face.kept(), FACES, "faces after the race opened")
	eq(DriverMesh.kept(), DRIVERS, "drivers after the race opened")


func test_a_paused_card_makes_nothing_and_goes_on_after() -> void:
	var card := await _to_card()
	_pictures(5)
	eq(card.ahead.left(), PIECES - 5, "five made")
	_party().pause(Party.SCREEN)
	_pictures(20)
	eq(card.ahead.left(), PIECES - 5, "none under Pause")
	page.pause.keep.pressed.emit()
	_pictures(20)
	check(card.ahead.left() < PIECES - 5, "it goes on")


func test_a_skipped_card_leaves_no_work_behind() -> void:
	var card := await _to_card()
	_pictures(3)
	_party().skip()
	_pictures(1)
	check(page.card == null, "the card is gone")
	var ahead: RefCounted = card.ahead
	var left: int = ahead.call("left")
	var listening := page.host.stepped.get_connections().filter(
		func(one: Dictionary) -> bool:
			var callable: Callable = one["callable"]
			return callable.get_object() == card)
	eq(listening.size(), 0, "the card hears no more pictures")
	_pictures(10)
	eq(ahead.call("left"), left, "nothing more is made")


func test_a_puzzle_s_card_makes_nothing() -> void:
	var card := await _to_card()
	# The puzzle takes the second turn: the first game is skipped and the next one asked for.
	_party().kinds = [0, 1]
	_party().skip()
	_pictures(1)
	page.board.next.pressed.emit()
	await settle()
	card = page.card
	check(card != null, "the second card")
	eq(_party().kind(), 1, "a puzzle")
	var left := card.ahead.left()
	_pictures(10)
	eq(card.ahead.left(), left, "nothing made for a puzzle")
