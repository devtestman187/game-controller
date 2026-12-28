## The look a player picked is what everybody sees in the race: the car, the driver's hat, the small map, the heads,
## the results and the phone's color, never two cars of one color, and it is prepared while the player is still in the
## lobby.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const PartyRally := preload("res://scripts/party/party_rally.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Result := preload("res://scripts/party/party_result.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Head := preload("res://tests/flat_head.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")

const BIG := Vector2i(1280, 800)
const PHONE := Vector2i(844, 390)
const FRAME_MS := 100
## The card stands 3 s: 31 pictures of 100 ms are past it.
const CARD_PICTURES := 31
## A screen's picture at 60 a second, and more than the card's 3 s of them.
const SCREEN_MS := 16
const MOST_CARD_PICTURES := 195
## The engine's pictures on the lobby: more than the town's and one new look's pieces.
const LOBBY_PICTURES := 200
## Vertex colors are kept in 8 bits a channel.
const COLOR_SLACK := 0.01
## The picked look: a color and a hat that no seat of these tests starts with.
const COLOR := 7
const HAT := "bow"

var page: Page
var _port := 0
var _save := ""
var _heard: Array[Message] = []


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null
	_heard.clear()


func _open(kind: Page.Kind, size: Vector2i) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_looks_race.json")
	NetSavedJson.remove(HostPage.default_save_path)
	HeadPicture.forget()
	DriverMesh.forget()
	Scenery.forget()
	Poses.forget()
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	page.race_file = FakeRaceFile.new()
	# The lobby holds its pieces back after a join; these pictures pass in no time, so each look at the clock is later.
	var now_ms: Array[int] = [0]
	page.ahead.clock = func() -> int:
		now_ms[0] += page.ahead.HOLD_MS
		return now_ms[0]
	await mount(page, size)
	if kind == Page.Kind.BIG:
		page.title.main.pressed.emit()
	else:
		(page.title.find_child("Play", true, false) as Button).pressed.emit()
		await settle()
		(page.find_child("Done", true, false) as Button).pressed.emit()
	await settle()
	page.host.set_process(false)
	var rally: Array[int] = [Result.Game.RALLY]
	_party().offered = rally
	page.host.party_host.options.laps = 1


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


func _engine_pictures(count: int) -> void:
	for i in count:
		await tree.process_frame


## Setup's Start, then past the card.
func _to_race() -> void:
	if page.setup == null:
		page.lobby.refresh()
		(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
		await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(page.host.party_host.party)
	await settle()
	_pictures(CARD_PICTURES)
	await settle()
	check(page.rally != null, "the race is up")


func _has_color(car: Node3D, want: Color) -> bool:
	var mesh := (car as MeshInstance3D).mesh
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for color in colors:
		if absf(color.r - want.r) + absf(color.g - want.g) + absf(color.b - want.b) < COLOR_SLACK:
			return true
	return false


## Whether the car's driver is one of the poses of this color and hat.
func _drives_as(car: Node3D, color: int, hat: String) -> bool:
	var driver := car.get_node("Driver") as MeshInstance3D
	var meshes := DriverMesh.new(Kit.new(), [] as Array[CarLook])
	var look := CarLook.new("", color, hat)
	return range(DriverMesh.SLOTS).any(func(slot: int) -> bool: return meshes.mesh_in(look, slot) == driver.mesh)


func _faces_in(row: Node) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for found in row.find_children("*", "TextureRect", true, false):
		out.append((found as TextureRect).texture)
	return out


func test_the_lobby_prepares_the_picked_look_before_the_card() -> void:
	await _open(Page.Kind.BIG, BIG)
	_party().join(1, 1)
	check(_party().wish(1, PlayerLook.new(COLOR, HAT)), "the wish is taken")
	await _engine_pictures(LOBBY_PICTURES)
	var drivers := DriverMesh.kept()
	var meshes := DriverMesh.new(Kit.new(), [] as Array[CarLook])
	for slot in DriverMesh.SLOTS:
		meshes.mesh_in(CarLook.new("", COLOR, HAT), slot)
	eq(DriverMesh.kept(), drivers, "the picked driver was built in the lobby")
	var faces := HeadPicture.kept()
	Head.of(PlayerColors.of(COLOR), COLOR, HAT)
	Head.of(PlayerColors.of(COLOR), COLOR, HAT, true)
	eq(HeadPicture.kept(), faces, "the picked head was painted in the lobby")


func test_the_race_and_its_results_show_the_picked_look() -> void:
	await _open(Page.Kind.BIG, BIG)
	_party().join(1, 1)
	_party().wish(1, PlayerLook.new(COLOR, HAT))
	await _engine_pictures(LOBBY_PICTURES)
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(page.host.party_host.party)
	page.host.picture(0)
	await settle()
	# The card makes what is left, one piece a screen's picture, and the race nothing more.
	var built: Array[int] = []
	for i in MOST_CARD_PICTURES:
		built = [HeadPicture.kept(), DriverMesh.kept(), Poses.builds]
		page.host.picture(SCREEN_MS)
		if page.rally != null:
			break
	await settle()
	check(page.rally != null, "the race is up")
	eq([HeadPicture.kept(), DriverMesh.kept(), Poses.builds], built, "heads and drivers built by the change to the race")
	var car := page.rally.view.cars["s1"]
	check(_has_color(car, PlayerColors.of(COLOR)), "the car has the picked color")
	check(_drives_as(car, COLOR, HAT), "the driver has the picked color and hat")
	var head := Head.of(PlayerColors.of(COLOR), COLOR, HAT)
	check(_faces_in(page.rally.hud.ranking).has(head), "the ranking has the picked head")
	var result := Result.new()
	result.places = [1, 0, 0, 0]
	check(_party().game_done(result), "the game is done")
	_pictures(1)
	await settle()
	check(_faces_in(page.results_page).has(head), "the results have the picked head")


func test_play_here_shows_the_pick_on_the_car_and_the_map() -> void:
	await _open(Page.Kind.PHONE, PHONE)
	check(_party().wish(1, PlayerLook.new(COLOR, HAT)), "the wish is taken")
	await _to_race()
	var car := page.rally.world.cars["s1"]
	check(_has_color(car, PlayerColors.of(COLOR)), "the car has the picked color")
	check(_drives_as(car, COLOR, HAT), "the driver has the picked color and hat")
	var map := page.rally.race_hud.map
	eq(map.dot_color("s1"), PlayerColors.of(COLOR), "the map's dot")
	# The computer cars take the first colors the player has not: 0, 1 and 2.
	for i in 3:
		var id := "cpu%d" % (i + 1)
		eq(map.dot_color(id), PlayerColors.of(i), "the map's dot of " + id)
		check(_has_color(page.rally.world.cars[id], PlayerColors.of(i)), "the car of " + id)


## By color 0 to 7.
const ANIMALS: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]


## A party's race over these picks, by player number from 1: [color, hat] each.
func _race_of(party: Party, race: HostRace) -> void:
	check(PartyRally.new().start(race, Options.new(), 1, party.players), "the race starts")


func _lobby_of(picks: Array) -> Party:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var party := Party.new([Result.Game.RALLY], rng)
	for i in picks.size():
		party.join(i + 1, i + 1)
	# Twice, since one player's pick can still be held by another's starting color.
	for turn in 2:
		for i in picks.size():
			party.wish(i + 1, PlayerLook.read(picks[i][0], picks[i][1], null, null))
	for i in picks.size():
		var held := party.player(i + 1).look
		var color: int = picks[i][0]
		# The old "ears" is a bear with no hat; any other pick comes with the color's animal.
		var old_ears: bool = picks[i][1] == "ears"
		eq([held.color, held.hat, held.animal],
			[color, "none" if old_ears else picks[i][1], "bear" if old_ears else ANIMALS[color]], "the pick is taken")
	return party


func _send(_seat: int, message: Message) -> bool:
	_heard.append(message)
	return true


func test_no_two_cars_have_one_color() -> void:
	# Each mix: the players' picks, then every car's color and hat as they should be, sorted by color. A lone player
	# has three computer cars, in the first colors the player has not, each that color's animal with no hat. The cap is
	# worn to the side when seen from above; an old pick of "ears" is a bear with no hat.
	var mixes := [
		[[[0, "bow"]], ["0 bow", "1 none", "2 none", "3 none"]],
		[[[2, "tuft"]], ["0 none", "1 none", "2 tuft", "3 none"]],
		[[[7, "ears"]], ["0 none", "1 none", "2 none", "7 none"]],
		[[[3, "cap"], [0, "cap"]], ["0 cap_side", "3 cap_side"]],
		[[[4, "ears"], [5, "ears"], [6, "ears"], [7, "ears"]], ["4 none", "5 none", "6 none", "7 none"]],
		[[[7, "bow"], [2, "cap"], [5, "antenna"]], ["2 cap_side", "5 antenna", "7 bow"]],
	]
	for mix: Array in mixes:
		var race := HostRace.new(_send)
		_race_of(_lobby_of(mix[0]), race)
		var got: Array[String] = []
		for look in PartyView.looks_of(race.session):
			got.append("%d %s" % [look.color, look.hat])
		got.sort()
		var want: Array[String] = []
		want.assign(mix[1])
		eq(got, want, "cars of %s" % str(mix[0]))


func test_the_phone_is_told_the_picked_color() -> void:
	var race := HostRace.new(_send)
	race.joined(1, 1)
	_race_of(_lobby_of([[COLOR, HAT]]), race)
	race.step(FRAME_MS)
	check(not _heard.is_empty(), "the phone is told")
	if not _heard.is_empty():
		eq(_heard.back().color, COLOR, "the color on the phone")


func test_a_new_party_s_race_shows_the_new_looks() -> void:
	var race := HostRace.new(_send)
	var party := _lobby_of([[COLOR, HAT]])
	_race_of(party, race)
	party.start()
	party.end_party()
	party.fresh()
	check(party.wish(1, PlayerLook.new(4, "tuft")), "a new wish in the new lobby")
	party.start()
	_heard.clear()
	race.stop()
	race.joined(1, 1)
	_race_of(party, race)
	race.step(FRAME_MS)
	var mine := PartyView.looks_of(race.session).filter(func(l: CarLook) -> bool: return l.id == "s1")
	eq(["%d %s" % [mine[0].color, mine[0].hat]], ["4 tuft"], "the car")
	eq(_heard.back().color if not _heard.is_empty() else -1, 4, "the phone")
