## The party's race built on the get-ready card, a short piece a picture: the race page takes it over and builds
## nothing anew, it shows what a page built at once shows, and it is dropped when the party goes elsewhere.
extends "res://tests/case.gd"

const Race := preload("res://tests/test_party_race_page.gd")
const Ahead := preload("res://scripts/party/screens/rally_page_ahead.gd")
const PartyPicture := preload("res://scripts/race/race_party_picture.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Result := preload("res://scripts/party/party_result.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Player := preload("res://scripts/party/party_player.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")

## The longest a step may take on this PC with the stores warm, about twice what was measured.
const MOST_STEP_MS := 6.0

## A screen's picture at 60 a second; the card's 3 s are about 190 of them.
const SCREEN_MS := 16
## A picture at 30 a second: the card's 3 s are about 90 of them.
const SLOW_MS := 33
const MOST_PICTURES := 400
## A view built in pieces has at least this many of them: board, field, each car's outline, effects and dirt.
const LEAST_STEPS := 10

var _run: Race


func unmount() -> void:
	if _run != null:
		_run.unmount()
		_run = null
	super()


func _players(ids: Array[String]) -> Array[RacePlayer]:
	var out: Array[RacePlayer] = []
	for i in ids.size():
		out.append(RacePlayer.new(ids[i], i))
	return out


func _session(ids: Array[String], seed_no: int, scores: Dictionary[String, float] = {}) -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	return RaceSession.new(options, seed_no, _players(ids), scores)


# Every node of the view's picture as a line: path, mesh and place. The engine's own names for unnamed nodes are left
# out of the path.
func _picture_of(view: View) -> Array[String]:
	var out: Array[String] = []
	for node: Node in view.find_children("*", "Node3D", true, false):
		var path := ""
		var at := node
		var place := Transform3D.IDENTITY
		while at != view:
			var part := str(at.name)
			path = ("?" if part.begins_with("@") else part) + "/" + path
			place = (at as Node3D).transform * place
			at = at.get_parent()
		var mesh: Mesh = null
		var held := PackedFloat32Array()
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is MultiMeshInstance3D:
			var many := (node as MultiMeshInstance3D).multimesh
			mesh = many.mesh
			held = many.buffer
		var corners := 0 if mesh == null else (mesh as ArrayMesh).surface_get_array_len(0)
		out.append("%s %s %s %d %d" % [path, node.get_class(), place, corners, hash(held)])
	return out


func _build(view: View) -> int:
	var steps := 0
	while view.left() > 0 and steps < MOST_PICTURES:
		view.step()
		steps += 1
	return steps


func test_a_view_built_in_pieces_shows_what_one_built_at_once_shows() -> void:
	var fresh := View.new()
	await mount(fresh, Vector2i(1920, 1080))
	# s1 has the points, so they start in front, whatever seat they hold.
	var real := _session(["s0", "s1", "s2"], 7, {"s1": 5.0})
	fresh.show_session(real)
	var ahead := View.new(false)
	ahead.plan(_session(["s0", "s1", "s2"], 0))
	var steps := _build(ahead)
	check(steps >= LEAST_STEPS, "%d steps" % steps)
	var made: Array[Node] = []
	made.assign(ahead.cars.values())
	eq(made.size(), 4 - 1, "the cars stand before the race is there")
	await mount(ahead, Vector2i(1920, 1080))
	ahead.show_session(_session(["s0", "s1", "s2"], 7, {"s1": 5.0}))
	var after: Array[Node] = []
	after.assign(ahead.cars.values())
	check(after == made, "the very cars built before")
	eq(_picture_of(ahead), _picture_of(fresh), "the picture")
	eq(str(ahead.car_boxes), str(fresh.car_boxes), "where the cars show")
	check(ahead.cars["s1"].position != ahead.cars["s0"].position, "they start in rows")
	# The drivers answer to the race shown, not to the stand-in they were built for: a car that is home wins.
	var race := _session(["s0", "s1", "s2"], 7)
	ahead.plan(_session(["s0", "s1", "s2"], 0))
	_build(ahead)
	ahead.show_session(race)
	race.sim.cars["s0"].finished = true
	ahead.update(0.1)
	eq(ahead.reaction_of("s0").kind, DriverState.Kind.WIN, "the winner's pose")


func test_a_race_with_other_cars_than_planned_is_built_as_it_is() -> void:
	var view := View.new(false)
	view.plan(_session(["s0", "s1"], 0))
	_build(view)
	await mount(view, Vector2i(1920, 1080))
	view.show_session(_session(["s0", "s3"], 1))
	eq(view.cars.keys(), ["s0", "s3"], "the race's cars")


func test_a_view_shown_before_its_steps_are_done_is_whole() -> void:
	var fresh := View.new()
	await mount(fresh, Vector2i(1920, 1080))
	fresh.show_session(_session(["s0", "s1"], 3))
	var half := View.new(false)
	half.plan(_session(["s0", "s1"], 0))
	half.step()
	half.step()
	await mount(half, Vector2i(1920, 1080))
	half.show_session(_session(["s0", "s1"], 3))
	eq(half.left(), 0, "nothing left")
	eq(_picture_of(half), _picture_of(fresh), "the picture")


# A big screen's party in its lobby with `count` players, the race's Start pressed: the party is on the goal. With more
# than one player only the Rally is offered, so that no sides' page comes first.
func _party_on_its_way(count := 1) -> Page:
	var page := await _start_pressed(count)
	for i in MOST_PICTURES:
		if page.card != null:
			break
		page.host.picture(SCREEN_MS)
	check(page.card != null, "on the card")
	return page


# The same, stopped on the goal.
func _start_pressed(count: int) -> Page:
	_run = Race.new()
	_run.tree = tree
	var page := await _run._lobby(Race.SCREENS[1])
	for seat in range(2, count + 1):
		page.host.party_host.party.join(seat, seat)
	if count > 1:
		page.host.party_host.party.offered = [Result.Game.RALLY] as Array[int]
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	return page


## The shell keeps its gate to itself; what is built ahead has no other way out.
func _ahead_of(page: Page) -> Ahead:
	var gate: Object = page.get("_game")
	return gate.get("ahead")


func test_the_card_builds_the_race_and_its_page_takes_it_over() -> void:
	var page := await _party_on_its_way()
	var view: View = null
	var hud: Node = null
	for i in MOST_PICTURES:
		if page.rally != null:
			break
		var ahead := _ahead_of(page)
		if ahead != null and ahead.view != null:
			view = ahead.view
			hud = ahead.hud
			if ahead.left() == 0 and ahead.hud != null:
				Kept.builds = 0
		page.host.picture(SCREEN_MS)
	check(page.rally != null, "the race page is up")
	check(view != null and page.rally.view == view, "the view built on the card")
	check(hud != null and page.rally.hud == hud, "the overlay built on the card")
	eq(Kept.builds, 0, "meshes made as the race opens")
	eq(_ahead_of(page), null, "nothing is held for the race that runs")
	check(page.rally.hud.visible and page.rally.hud.ranking.rows[0].visible, "the ranking shows")
	await settle()


## The color set can change over the card, from Pause; nothing built in the old colors may show.
func test_another_color_set_on_the_card_starts_it_over() -> void:
	var page := await _party_on_its_way()
	for i in MOST_PICTURES:
		var building := _ahead_of(page)
		if building != null and building.view != null:
			break
		page.host.picture(SCREEN_MS)
	var before := _ahead_of(page)
	check(before != null and before.view != null, "building")
	var first := before.view
	PlayerColors.use(1)
	for i in MOST_PICTURES:
		if page.rally != null:
			break
		page.host.picture(SCREEN_MS)
	await settle()
	check(page.rally.view != first, "built anew")
	check(not is_instance_valid(first), "the first is freed")
	eq(page.rally.view.cars.size(), 4, "cars")
	# The one player sits in seat 1.
	var body: MeshInstance3D = page.rally.view.cars["s1"]
	var look: PlayerLook = page.host.party_host.party.players[0].look
	check(body.mesh == Meshes.body_mesh(look.animal, PlayerColors.of(look.color)), "the new set's body")
	PlayerColors.use(0)


# The times of each step for these players, the stores as warm as a party's second race finds them.
func _step_ms(shell: Control, players: Array[Player]) -> Array[float]:
	var ahead := Ahead.new()
	var took: Array[float] = []
	for i in MOST_PICTURES:
		var began := Time.get_ticks_usec()
		ahead.follow(shell, players, Rect2(0, 0, 1920, 1080))
		took.append((Time.get_ticks_usec() - began) / 1000.0)
		if ahead.left() == 0:
			break
	ahead.drop()
	return took


func _four() -> Array[Player]:
	var players: Array[Player] = []
	for i in 4:
		var player := Player.new()
		player.number = i + 1
		player.seat = i + 1
		player.look.color = i
		player.look.dress(PlayerLook.of_color(i))
		players.append(player)
	return players


## A slow device's card may end with only a part built: whatever there is by then, the race opens with it.
func test_the_race_may_open_after_any_step_of_the_overlay() -> void:
	var shell := Control.new()
	await mount(shell, Vector2i(1920, 1080))
	var players := _four()
	var past_hud := 0
	var left := 1
	while left > 0:
		var ahead := Ahead.new()
		var past := 0
		while past <= past_hud:
			ahead.follow(shell, players, Rect2(0, 0, 1920, 1080))
			past += 1 if ahead.hud != null else 0
		left = ahead.left()
		past_hud += 1
		var hud := ahead.hud
		var picture := PartyPicture.new(shell)
		ahead.hand_over(picture)
		picture.open(Rect2(0, 0, 1920, 1080))
		check(hud != null and picture.hud == hud and hud.get_parent() == shell, "%d steps past it" % (past_hud - 1))
		picture.close()
		await settle()
	check(past_hud > 5, "%d places to stop" % past_hud)


func test_no_step_on_the_card_takes_longer_than_6_ms() -> void:
	var shell := Control.new()
	await mount(shell, Vector2i(1920, 1080))
	var players := _four()
	_step_ms(shell, players)
	var best := await smallest(_step_ms.bind(shell, players), MOST_STEP_MS)
	check(best.size() >= LEAST_STEPS, "%d steps" % best.size())
	var longest: float = best.max()
	check(longest <= MOST_STEP_MS, "longest step %.2f ms" % longest)
	await settle()


## To the race page, counting the meshes made as it opens. Returns what was built on the card.
func _through_the_card(page: Page) -> View:
	var view: View = null
	for i in MOST_PICTURES:
		if page.rally != null:
			break
		var ahead := _ahead_of(page)
		if ahead != null and ahead.view != null:
			view = ahead.view
		# The pages between two games stand for seconds: they pass in longer pictures.
		page.host.picture(SCREEN_MS if page.card != null else Race.FRAME_MS)
		# The board of houses waits for a press.
		var party := page.host.party_host.party
		if party.phase == Party.Phase.BOARD and i % 40 == 0:
			page.host.party_host.ask(Asks.What.NEXT, party.turn)
	return view


func test_a_second_race_in_the_same_party_is_built_on_its_card_too() -> void:
	var page := await _party_on_its_way()
	var rally_only: Array[int] = [Result.Game.RALLY]
	page.host.party_host.party.offered = rally_only
	var first := _through_the_card(page)
	check(page.rally != null and page.rally.view == first, "the first race's")
	check(await _run._to_phase(Party.Phase.RESULTS), "the first race ends")
	check(page.host.party_host.ask(Asks.What.NEXT, page.host.party_host.party.turn), "next game")
	# The first race stays under its results until the next picture.
	page.host.picture(SCREEN_MS)
	eq(page.rally, null, "the first race's page is gone")
	Kept.builds = 0
	var second := _through_the_card(page)
	check(second != null and second != first, "built anew on the second card")
	check(page.rally != null and page.rally.view == second, "and taken over")
	eq(Kept.builds, 0, "meshes made for the second race")
	await settle()


## A first draw of the dirt's shapes waits for the graphics driver, so the card draws them in a small picture of its
## own that nobody sees, one more in each picture, and drops it.
func test_the_card_draws_the_dirt_unseen_one_shape_a_picture() -> void:
	Ahead.warmed = false
	var page := await _party_on_its_way()
	var most := 0
	var shown: Array[int] = []
	var seen := false
	for i in MOST_PICTURES:
		if page.rally != null:
			break
		var warm := page.find_child("DirtFirstDraw", true, false) as SubViewport
		if warm != null:
			var pieces := warm.find_children("*", "MultiMeshInstance3D", true, false)
			most = maxi(most, pieces.size())
			shown.append(pieces.filter(func(p: Node) -> bool: return (p as Node3D).visible).size())
			# The viewport hangs under a hidden page: no screen shows it.
			seen = seen or (warm.get_parent() as CanvasItem).is_visible_in_tree()
		page.host.picture(SCREEN_MS)
	# Clods, dust, wheel marks, the hedge's leaves, skid marks, smoke, blue and orange sparks and the flame.
	eq(most, 9, "shapes")
	for i in range(1, shown.size()):
		check(shown[i] - shown[i - 1] <= 1, "one more a picture: %s" % str(shown))
	check(shown.has(9), "all nine drawn: %s" % str(shown))
	check(not seen, "unseen")
	await settle()
	check(page.find_child("DirtFirstDraw", true, false) == null, "gone")


## Passes pictures on the way to the race until its overlay is being built on the card.
func _until_building(page: Page) -> Ahead:
	for i in MOST_PICTURES:
		var building := _ahead_of(page)
		if building != null and building.hud != null:
			return building
		page.host.picture(SCREEN_MS)
	return null


## Reads the gate's `ahead` (_ahead_of): nothing else tells whether it was dropped.
func test_the_card_left_for_another_phase_drops_what_is_built() -> void:
	var page := await _party_on_its_way()
	var building := _until_building(page)
	check(building != null, "building")
	var view := building.view
	var hud := building.hud
	# "Skip game" takes the party from the card to the board.
	check(page.host.party_host.ask(Asks.What.SKIP, page.host.party_host.party.turn), "skipped")
	page.host.picture(SCREEN_MS)
	await settle()
	eq(page.host.party_host.party.phase, Party.Phase.BOARD, "phase")
	eq(_ahead_of(page), null, "nothing is held")
	check(not is_instance_valid(view), "the view is freed")
	check(not is_instance_valid(hud), "the overlay is freed")


## Reads the gate's `ahead` (_ahead_of) to know the race is being built when the player goes.
func test_a_player_who_leaves_on_the_card_is_not_in_the_race_that_opens() -> void:
	var page := await _party_on_its_way(3)
	var building := _until_building(page)
	check(building != null, "building")
	var first := building.view
	# No phone's way out takes a player off the card today, so the roster is changed directly.
	page.host.party_host.party.players.remove_at(1)
	for i in MOST_PICTURES:
		if page.rally != null:
			break
		page.host.picture(SCREEN_MS)
	await settle()
	check(page.rally.view != first, "built anew")
	var cars: Array = page.rally.view.cars.keys()
	cars.sort()
	# With more than one player the race has their cars only.
	eq(cars, ["s1", "s3"], "the race's cars")
	var rows: Array = page.rally.hud.ranking.rows.map(func(row: Object) -> String: return row.get("car"))
	# A row without a car is not used.
	rows = rows.filter(func(id: String) -> bool: return id != "")
	rows.sort()
	eq(rows, cars, "the ranking's cars")


## The builds that are counted: drivers, towns, pose meshes, kept meshes and heads painted.
func _builds() -> Array[int]:
	return [DriverMesh.builds, Scenery.builds, Poses.builds, Kept.builds, HeadPicture.painted]


## The shortest way to a first race, every store empty: all four join, Start is pressed at once, the goal stands its
## 5 s and the card its 3 s, in pictures `picture_ms` long. No engine frame passes here, so the piece the shell makes a
## picture while no game is on (party_page._process) is made by hand. Returns the pieces still to do when the race
## opened (-1 where nothing was begun), and checks that the view built on the card opens whole; with `whole`, also that
## the overlay is that one and that opening made nothing.
func _left_when_the_race_opens(picture_ms: int, whole: bool) -> int:
	Scenery.forget()
	Poses.forget()
	DriverMesh.forget()
	HeadPicture.forget()
	Kept.forget()
	Ahead.warmed = false
	var page := await _start_pressed(4)
	var now: Array[int] = [0]
	page.ahead.clock = func() -> int: return now[0]
	var left := -1
	var view: View = null
	var hud: Node = null
	var before := _builds()
	# The goal and the card together are more pictures than one page's wait.
	for i in MOST_PICTURES * 2:
		if page.rally != null:
			break
		if page.card == null:
			page.ahead.follow(page.host.party_host.party.players)
			page.ahead.step()
		var building := _ahead_of(page)
		if building != null:
			left = building.left()
			view = building.view
			hud = building.hud
		before = _builds()
		page.host.picture(picture_ms)
		now[0] += picture_ms
	check(page.rally != null, "the race page is up")
	check(view != null and page.rally.view == view, "the view built on the card")
	if whole:
		check(hud != null and page.rally.hud == hud, "the overlay built on the card")
		eq(_builds(), before, "drivers, towns, poses, meshes and heads made as the race opens")
	_check_whole_race(page)
	await settle()
	return left


# The race of four that has just opened: nothing left to build, and the ranking shows its cars.
func _check_whole_race(page: Page) -> void:
	eq(page.rally.view.left(), 0, "the view is whole")
	eq(page.rally.view.cars.size(), 4, "cars")
	check(page.rally.hud.visible and page.rally.hud.ranking.rows[0].visible, "the ranking shows")
	var cars: Array = page.rally.view.cars.keys()
	var rows: Array = page.rally.hud.ranking.rows.map(func(row: Object) -> String: return row.get("car"))
	cars.sort()
	rows.sort()
	eq(rows, cars, "the ranking's cars")


## Reads the gate's `ahead` (_ahead_of): the pieces left are known nowhere else.
func test_the_race_is_built_within_the_cards_time_at_60_pictures_a_second() -> void:
	eq(await _left_when_the_race_opens(SCREEN_MS, true), 0, "pieces left when the race opens")


## Reads the gate's `ahead` (_ahead_of). A TV that manages 30 pictures a second has half as many pieces in the card, and
## not all of them are done by its end: the race page makes the rest itself.
func test_at_30_pictures_a_second_the_race_opens_whole() -> void:
	check(await _left_when_the_race_opens(SLOW_MS, false) >= 0, "the race was being built on the card")


func test_the_party_leaving_the_card_drops_what_is_built() -> void:
	var page := await _party_on_its_way()
	for i in 20:
		page.host.picture(SCREEN_MS)
	var ahead := _ahead_of(page)
	check(ahead != null and ahead.view != null, "building")
	var view := ahead.view
	var hud := ahead.hud
	# The party goes elsewhere: here the shell itself goes.
	unmount()
	await settle()
	check(not is_instance_valid(view), "the view is freed")
	check(hud == null or not is_instance_valid(hud), "the overlay is freed")
