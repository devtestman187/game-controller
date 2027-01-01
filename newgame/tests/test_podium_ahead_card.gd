## The Rally's ending on a screen that builds the race on the get-ready card: it is built there too, after the race,
## whatever does not fit goes on after "Go", one piece a picture, and its first drawings keep out of the count's end.
extends "res://tests/case.gd"

const Race := preload("res://tests/test_party_race_page.gd")
const Ahead := preload("res://scripts/party/screens/rally_page_ahead.gd")
const PodiumView := preload("res://scripts/race/race_podium_view.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Result := preload("res://scripts/party/party_result.gd")

const SCREEN_MS := 16
const MOST_PICTURES := 800
## The last half second of the count, in which nothing is first drawn.
const QUIET_S := 0.5
## Ten seconds of race: far less than a first lap.
const AFTER_GO_PICTURES := 600

var _run: Race
var _view: SubViewport
var _host: AloneHost


func unmount() -> void:
	if _run != null:
		_run.unmount()
		_run = null
	super()


# A big screen's party on the goal, with this many players.
func _start(count: int) -> Page:
	_run = Race.new()
	_run.tree = tree
	var page := await _run._lobby(Race.SCREENS[1])
	page.host.party_host.options.laps = 3
	page.host.party_host.options.car_speed = 1.0
	for seat in range(2, count + 1):
		page.host.party_host.party.join(seat, seat)
	if count > 1:
		page.host.party_host.party.offered = [Result.Game.RALLY] as Array[int]
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	return page


func _gate_ahead(page: Page) -> Ahead:
	var gate: Object = page.get("_game")
	return gate.get("ahead")


# Pictures of `picture_ms` to the race page, with the lobby's own pieces made on the way when `lobby_too`. Returns the
# ending as the card last held it.
func _through_card(page: Page, lobby_too: bool, picture_ms := SCREEN_MS) -> RefCounted:
	var built: RefCounted = null
	var now: Array[int] = [0]
	page.ahead.clock = func() -> int: return now[0]
	for i in MOST_PICTURES:
		if page.rally != null:
			break
		if page.card == null and lobby_too:
			page.ahead.follow(page.host.party_host.party.players)
			page.ahead.step()
		var ahead := _gate_ahead(page)
		if ahead != null and ahead.podium != null:
			built = ahead.podium
		page.host.picture(picture_ms)
		now[0] += picture_ms
	check(page.rally != null, "the race page is up")
	return built


func _ending(page: Node) -> PodiumView:
	return page.find_children("PodiumView", "", true, false)[0] as PodiumView


func test_the_card_builds_the_ending_and_the_race_page_takes_it_over() -> void:
	var page := await _start(2)
	var podium := _through_card(page, true)
	if page.rally == null:
		return
	check(podium != null, "the card began the ending")
	if podium == null:
		return
	var stage: Node3D = podium.get("stage")
	check(stage != null, "its stage was made on the card")
	page.host.picture(SCREEN_MS)
	check(_ending(page).stage == stage, "the race page holds the very stage of the card")
	await settle()


func test_a_card_with_no_room_leaves_the_rest_for_after_go_one_piece_a_picture() -> void:
	var page := await _start(1)
	# Long pictures, as a slow device draws: the card ends before the race is built, let alone the ending.
	check(_through_card(page, false, 100) == null, "the card had no room for any of it")
	if page.rally == null:
		return
	var session := page.host.party_host.race.session
	var ending := _ending(page)
	page.host.picture(SCREEN_MS)
	var at_open := ending.pieces_left()
	check(at_open > 0, "the card had no room for all of it: %d left" % at_open)
	# Up to the last picture of the count: the one that ends it is "Go"'s.
	while session.countdown_left_s() > 0.1:
		page.host.picture(SCREEN_MS)
	eq(ending.pieces_left(), at_open, "nothing built during the count")
	while session.countdown_left_s() > 0.0:
		page.host.picture(SCREEN_MS)
	var before := ending.pieces_left()
	var most := 0
	for i in AFTER_GO_PICTURES:
		page.host.picture(SCREEN_MS)
		var now := ending.pieces_left()
		most = maxi(most, before - now)
		before = now
	eq(most, 1, "pieces a picture")
	eq(ending.pieces_left(), 0, "all done ten seconds into the race")
	var car: Object = session.sim.cars.values()[0]
	eq(car.get("laps_completed"), 0, "laps, ten seconds in")
	await settle()


# The party's race for one, on a screen that holds no card-built race: the ending is built over the count and after.
func _alone_race() -> RallyPage:
	_host = AloneHost.new()
	_host.bind_address = "127.0.0.1"
	_host.save_path = run_path("podium_card_alone") + ".json"
	_view = await mount(_host, Vector2i(1280, 720))
	check(_host.start(), "hosting")
	_host.open_party()
	_host.set_process(false)
	var party: Party = _host.party_host.party
	_host.party_host.options.laps = 3
	_host.party_host.ask(Asks.What.START, party.turn)
	past_goal(party)
	for i in MOST_PICTURES:
		if party.phase == Party.Phase.GAME:
			break
		_host.picture(100)
	var page := RallyPage.new()
	page.graphics = Graphics.new(FakeGraphicsFile.new())
	page.finger = true
	_view.add_child(page)
	page.lay_out(Rect2(Vector2.ZERO, Vector2(1280, 720)))
	page.show_host(_host)
	return page


func test_nothing_is_first_drawn_in_the_last_half_second_of_the_count() -> void:
	var page := await _alone_race()
	var session := _host.party_host.race.session
	var ending := _ending(page)
	# Into the last half second in long pictures, so that little is built yet.
	while session.countdown_left_s() > QUIET_S - 0.05:
		_host.picture(100)
	var before := ending.drawn()
	# Pictures that take no time: the count stands while the ending gets all the pictures it could want.
	for i in AFTER_GO_PICTURES:
		_host.picture(0)
	check(session.countdown_left_s() > 0.0, "the count still runs")
	eq(ending.drawn() - before, 0, "things first drawn in the last half second")
	check(ending.pieces_left() > 0, "the first drawings wait: %d pieces" % ending.pieces_left())
	for i in AFTER_GO_PICTURES:
		_host.picture(16)
	check(ending.drawn() > 0 and ending.pieces_left() == 0, "all drawn and done: %d drawn" % ending.drawn())


## A letter is drawn up the first time it is shown, and the steps' figures are large: the card's hidden picture shows
## them, one a picture.
func test_the_card_draws_the_steps_figures_unseen_one_a_picture() -> void:
	Ahead.warmed = false
	var page := await _start(2)
	var now: Array[int] = [0]
	page.ahead.clock = func() -> int: return now[0]
	var shown: Array[String] = []
	var most := 0
	var before := 0
	for i in MOST_PICTURES:
		if page.rally != null:
			break
		page.ahead.follow(page.host.party_host.party.players)
		page.ahead.step()
		var warm := page.find_child("DirtFirstDraw", true, false)
		if warm != null:
			var figures := warm.find_children("*", "Label3D", true, false)
			most = maxi(most, figures.size() - before)
			before = figures.size()
			for figure: Label3D in figures:
				if not shown.has(figure.text):
					shown.append(figure.text)
		page.host.picture(SCREEN_MS)
		now[0] += SCREEN_MS
	shown.sort()
	eq(shown, ["1", "2", "3"] as Array[String], "figures drawn on the card")
	eq(most, 1, "figures more a picture")
	await settle()


func test_a_race_skipped_on_the_card_leaves_nothing_of_the_ending() -> void:
	var page := await _start(2)
	var now: Array[int] = [0]
	page.ahead.clock = func() -> int: return now[0]
	var podium: RefCounted = null
	for i in MOST_PICTURES:
		page.ahead.follow(page.host.party_host.party.players)
		page.ahead.step()
		var ahead := _gate_ahead(page)
		if ahead != null and ahead.podium != null and ahead.podium.get("camera") != null:
			podium = ahead.podium
			break
		page.host.picture(SCREEN_MS)
		now[0] += SCREEN_MS
	check(podium != null, "the ending is being built on the card, as far as its camera")
	if podium == null:
		return
	var stage: Node = podium.get("stage")
	var camera: Node = podium.get("camera")
	check(page.host.party_host.ask(Asks.What.SKIP, page.host.party_host.party.turn), "skipped")
	page.host.picture(SCREEN_MS)
	await settle()
	check(not is_instance_valid(stage), "the stage is freed")
	check(not is_instance_valid(camera), "the camera is freed")
