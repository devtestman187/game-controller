## What the Rally's ending shows: its steps follow the results page's order, as the phones are told it, and in the race
## for one it hides the race's things and gives everything back.
extends "res://tests/case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const ResultsPage := preload("res://scripts/party/screens/results_page.gd")
const PodiumView := preload("res://scripts/race/race_podium_view.gd")
const Cast := preload("res://scripts/race/race_podium_cast.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Party := preload("res://scripts/party/party.gd")
const Told := preload("res://scripts/party/party_told.gd")
const Result := preload("res://scripts/party/party_result.gd")

const SIZE := Vector2i(1280, 720)
const MOST_PICTURES := RACE_MOST_PICTURES
const NAMES: Array[String] = ["Ada", "Ben", "Cyd", "Dee"]

var _view: SubViewport
var _host: HostPage
var _page: RallyPage


func _open(host: HostPage, count: int) -> void:
	_host = host
	_host.bind_address = "127.0.0.1"
	_host.save_path = run_path("podium_seen") + ".json"
	_view = await mount(_host, SIZE)
	# The same race every run.
	_host.rng.seed = 1
	check(_host.start(), "hosting")
	_host.open_party()
	_host.set_process(false)
	var party: Party = _host.party_host.party
	for i in count:
		# The race for one has its player already.
		if party.player(i + 1) == null:
			party.join(i + 1, i + 1)
		party.player(i + 1).name = NAMES[i]
	_host.party_host.options.laps = 1
	_host.party_host.options.car_speed = 5.0


# Into the race, with its page up.
func _race() -> void:
	var party: Party = _host.party_host.party
	_host.party_host.ask(Asks.What.START, party.turn)
	past_goal(party)
	for i in MOST_PICTURES:
		if party.phase == Party.Phase.GAME:
			break
		_host.picture(100)
	_page = RallyPage.new()
	_page.graphics = Graphics.new(FakeGraphicsFile.new())
	_page.finger = true
	_view.add_child(_page)
	_page.lay_out(Rect2(Vector2.ZERO, SIZE))
	_page.show_host(_host)


# Pictures of 100 ms until the ending is `ms` in.
func _to_ending(ms: int) -> bool:
	for i in MOST_PICTURES:
		var clock := _host.party_host.podium
		if clock != null and clock.at_ms >= ms:
			return true
		_host.picture(100)
	check(false, "no ending")
	return false


func _ending() -> PodiumView:
	return _page.find_children("PodiumView", "", true, false)[0] as PodiumView


# The players' names down the results page for this result, "" for a computer car.
func _rows_of(result: Result) -> Array[String]:
	var party: Party = _host.party_host.party
	var was := party.phase
	party.phase = Party.Phase.RESULTS
	party.last_result = result
	var results := ResultsPage.new()
	_view.add_child(results)
	results.lay_out(Rect2(Vector2.ZERO, SIZE), 0.0)
	results.show_host(_host)
	var out: Array[String] = []
	for i in result.places.size():
		out.append((results.find_child("Name%d" % i, true, false) as Label).text)
	_view.remove_child(results)
	results.free()
	party.phase = was
	party.last_result = null
	return out


# The same result's names up the podium, first place first.
func _steps_of(result: Result) -> Array[String]:
	var party: Party = _host.party_host.party
	party.ending = result
	var of_car: Dictionary[String, String] = {}
	for player in party.players:
		of_car[_host.party_host.race.car_of(player.number)] = player.name
	var out: Array[String] = []
	for id in _page.standing_now():
		out.append(of_car.get(id, ""))
	return out


static func _orders(items: Array[int]) -> Array:
	if items.size() < 2:
		return [items.duplicate()]
	var out: Array = []
	for i in items.size():
		var rest := items.duplicate()
		rest.remove_at(i)
		for order: Array in _orders(rest):
			order.push_front(items[i])
			out.append(order)
	return out


# The podium's names, the results page's and each phone's place, for one order and these players away.
func _agree(places: Array[int], away: Array[int]) -> void:
	var result := Result.new()
	result.places.assign(places)
	result.away.assign(away)
	var what := "places %s, away %s" % [places, away]
	var steps := _steps_of(result)
	var rows := _rows_of(result)
	eq(steps, rows, what + ": podium and results")
	var party: Party = _host.party_host.party
	party.phase = Party.Phase.RESULTS
	party.last_result = result
	for player in party.players:
		var place: int = Told.value("place", party, player)
		var want := 0 if away.has(player.number) else steps.find(player.name) + 1
		eq(place, want, what + ": %s's phone" % player.name)
	party.phase = Party.Phase.GAME
	party.last_result = null


func test_the_podium_the_results_and_the_phones_give_one_order() -> void:
	await _open(HostPage.new(), 4)
	_race()
	if not _to_ending(100):
		return
	var kept := _host.party_host.party.ending
	var aways: Array = [[], [1], [3], [2, 4], [4, 1]]
	for order: Array in _orders([1, 2, 3, 4] as Array[int]):
		for away: Array in aways:
			_agree(Array(order, TYPE_INT, "", null) as Array[int], Array(away, TYPE_INT, "", null) as Array[int])
		if failures.size() > 0:
			break
	_host.party_host.party.ending = kept


## The same through the ending's own picture: a player who was away at the finish stands after those who were here.
func test_a_player_away_at_the_finish_stands_where_the_results_list_them() -> void:
	await _open(HostPage.new(), 3)
	_race()
	var party: Party = _host.party_host.party
	var session := _host.party_host.race.session
	# Away all through the race, so judged so at their finish.
	party.set_here(2, false)
	if not _to_ending(1500):
		return
	var result := party.ending
	check(result != null and not result.away.is_empty(), "somebody was away")
	if result == null or result.away.is_empty():
		return
	# Else the race's own order would give the same, and the test would show nothing.
	check(session.places()[-1] != _host.party_host.race.car_of(2), "the away car is not last: %s" % [session.places()])
	var rows := _rows_of(result)
	eq(rows[-1], NAMES[1], "the results list them last")
	party.ending = result
	var stage := _ending().stage
	var got: Array[String] = []
	for toy in stage.toys:
		for player in party.players:
			if toy.get_parent() == stage.holder_of(_host.party_host.race.car_of(player.number)):
				got.append(player.name)
	eq(got, rows, "the podium's steps and the results, away %s" % [result.away])


# The race for one's overlay and its cars with what belongs to them.
func _race_things() -> Array[Node]:
	var world := _page.world
	var out: Array[Node] = [_page.race_hud, world.wheels, world.get_node("Keys")]
	for id: String in world.cars:
		out.append_array([world.cars[id], world.shadows[id]])
	return out


func _shown(nodes: Array[Node]) -> Array:
	return nodes.map(func(node: Node) -> bool: return bool(node.get("visible")))


func test_in_the_race_for_one_the_cars_and_signs_are_hidden_and_all_is_given_back() -> void:
	await _open(AloneHost.new(), 1)
	_race()
	check(_page.world != null and _page.view == null, "the race for one")
	if _page.world == null:
		return
	for i in 60:
		_host.picture(100)
	var things := _race_things()
	var before := _shown(things)
	var camera := _page.world.camera
	var trees := _page.world.find_child("Trees", true, false) as MultiMeshInstance3D
	var all := trees.multimesh
	if not _to_ending(3000):
		return
	eq(_view.get_camera_3d() == camera, false, "the pond's camera")
	for i in things.size():
		check(things[i].get("visible") == false, "hidden: %s" % things[i].name)
	check(trees.multimesh != all, "fewer trees")
	for i in MOST_PICTURES:
		if _host.party_host.party.phase != Party.Phase.GAME:
			break
		_host.picture(100)
	_host.picture(100)
	check(_view.get_camera_3d() == camera, "the race's camera again")
	check(trees.multimesh == all, "all the trees again")
	# Under the results the race's overlay stays away by itself.
	eq(_shown(things.slice(1)), before.slice(1), "as before")
