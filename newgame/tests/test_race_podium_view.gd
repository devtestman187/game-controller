## The Rally's ending on the party's race page: who stands where, the skipping press, and nothing left behind.
extends "res://tests/case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const PodiumView := preload("res://scripts/race/race_podium_view.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Party := preload("res://scripts/party/party.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Table := preload("res://scripts/vehicles/vehicle_table.gd")

const SIZE := Vector2i(1280, 720)
const MOST_PICTURES := RACE_MOST_PICTURES

var _view: SubViewport
var _host: HostPage
var _page: RallyPage


func _open(count: int) -> void:
	_host = HostPage.new()
	_host.bind_address = "127.0.0.1"
	_host.save_path = run_path("podium_view") + ".json"
	_view = await mount(_host, SIZE)
	check(_host.start(), "hosting")
	_host.open_party()
	_host.set_process(false)
	var party: Party = _host.party_host.party
	for i in count:
		party.join(i + 1, i + 1)
	_host.party_host.options.laps = 1
	_host.party_host.options.car_speed = 5.0


# From the lobby or the board into a race.
func _to_game() -> void:
	var party: Party = _host.party_host.party
	if party.phase == Party.Phase.LOBBY:
		_host.party_host.ask(Asks.What.START, party.turn)
	past_goal(party)
	while party.phase == Party.Phase.BOARD:
		party.next_step()
	for i in MOST_PICTURES:
		if party.phase == Party.Phase.GAME:
			break
		past_goal(party)
		_host.picture(100)


# The same with its page up.
func _race() -> void:
	_to_game()
	_page = RallyPage.new()
	_page.graphics = Graphics.new(FakeGraphicsFile.new())
	_page.finger = true
	_view.add_child(_page)
	_page.lay_out(Rect2(Vector2.ZERO, SIZE))
	_page.show_host(_host)


func _close_race() -> void:
	_view.remove_child(_page)
	_page.queue_free()
	_page = null


# Pictures of 100 ms until the ending is `ms` in.
func _to_ending(ms: int) -> bool:
	for i in MOST_PICTURES:
		var clock := _host.party_host.podium
		if clock != null and clock.at_ms >= ms:
			return true
		_host.picture(100)
	check(false, "no ending")
	return false


func _out_of_game() -> void:
	for i in MOST_PICTURES:
		if _host.party_host.party.phase != Party.Phase.GAME:
			return
		_host.picture(100)


func _ending() -> PodiumView:
	var found := _page.find_children("PodiumView", "", true, false)
	return null if found.is_empty() else found[0] as PodiumView


# Every player's place is the race's: the step it stands on, or the pad. Returns the podium's stage.
func _stands(count: int, on_steps: int, on_pad: int) -> void:
	await _open(count)
	_race()
	if not _to_ending(1500):
		return
	var ending := _ending()
	check(ending != null and ending.showing, "shown, %d players" % count)
	if ending == null or ending.stage == null:
		return
	var stage := ending.stage
	eq(stage.toys.size(), on_steps + on_pad, "toys, %d players" % count)
	eq(stage.raft.find_children("Number*", "Label3D", false, false).size(), on_steps, "numbers, %d players" % count)
	eq(stage.pad.visible, on_pad > 0, "the pad, %d players" % count)
	if stage.toys.size() < 2:
		return
	var first := stage.toys[0].get_parent() as Node3D
	var second := stage.toys[1].get_parent() as Node3D
	check(first.position.y > second.position.y, "first stands higher than second")
	check(second.position.x < first.position.x, "second is at the left")
	var session := _host.party_host.race.session
	var humans := session.places().filter(func(id: String) -> bool: return count == 1 or id.begins_with("s"))
	check(stage.toys[0].get_parent() == stage.holder_of(humans[0]), "the winner is on 1, %d players" % count)


## Else a test that waits for its race's end would take the rules' own stop, 150 s after the count, for a finish.
func test_a_race_in_which_no_car_gets_home_outlasts_the_wait_for_one() -> void:
	await _open(2)
	_to_game()
	var session := _host.party_host.race.session
	var start := {}
	for id: String in session.sim.cars:
		var car := session.sim.cars[id]
		start[id] = Vector2(car.x, car.y)
	for i in MOST_PICTURES:
		_host.picture(100)
		for id: String in start:
			var at: Vector2 = start[id]
			session.sim.cars[id].x = at.x
			session.sim.cars[id].y = at.y
	eq(session.sim.finish_ticks.size(), 0, "no car is home")
	check(not session.race_over(), "the race is still on after %d pictures" % MOST_PICTURES)


## A test that waits for a race's end is as long in every run: the same party has the same race.
func test_the_same_party_races_for_as_many_pictures_every_time() -> void:
	var lengths: Array[int] = []
	for go in 2:
		await _open(2)
		_race()
		var race := _host.party_host.race.session
		var pictures := 0
		while not race.race_over() and pictures < MOST_PICTURES:
			_host.picture(100)
			pictures += 1
		lengths.append(pictures)
		unmount()
	check(lengths[0] > 0 and lengths[0] < MOST_PICTURES, "the race ends: %d pictures" % lengths[0])
	eq(lengths[1], lengths[0], "pictures of the second race")


## All is built while the count runs and drawn once under the ground, where the race's camera looks: the ending then
## builds and compiles nothing.
func test_all_is_built_and_drawn_once_during_the_count() -> void:
	await _open(2)
	_race()
	var session := _host.party_host.race.session
	var ending: PodiumView = _ending()
	var drawn := 0
	# One step a picture, in the host's pictures of a sixtieth: the count is 3 s.
	for i in 150:
		_host.picture(16)
		if ending.stage != null and ending.stage.visible:
			drawn += 1
			var at := ending.stage.global_position
			check(at.y < 0.0, "under the ground: %s" % at)
			var on_screen := _view.get_camera_3d().unproject_position(at)
			check(Rect2(Vector2.ZERO, Vector2(SIZE)).has_point(on_screen), "where the camera looks: %s" % on_screen)
	check(session.countdown_left_s() > 0.0, "the count still runs")
	check(drawn >= 2, "drawn %d pictures" % drawn)
	var stage := ending.stage
	check(stage != null and stage.left() == 0 and not stage.visible, "built, and hidden again")
	var built := ending.get_child_count()
	if not _to_ending(1500):
		return
	check(ending.stage == stage, "the same stage")
	# The camera and its sky were there too; nothing new.
	eq(ending.get_child_count(), built, "no new node at the ending")


func test_in_the_ending_the_show_light_and_the_windows_are_on_and_afterwards_off() -> void:
	await _open(2)
	_race()
	var houses := _page.view.find_child("Houses0", true, false) as MultiMeshInstance3D
	check(houses != null and houses.material_override == null, "the race's houses")
	if not _to_ending(3000):
		return
	var paint := _ending().stage.paint as Material
	check(paint is ShaderMaterial and float((paint as ShaderMaterial).get_shader_parameter("show")) > 0.9,
		"the show light")
	var lit := houses.material_override as ShaderMaterial
	check(lit != null and float(lit.get_shader_parameter("show")) > 0.9, "windows lit")
	_out_of_game()
	_host.picture(100)
	check(houses.material_override == null, "the houses as before")


## At the pond the camera sees only part of the woods: the rest is not drawn, and is back afterwards.
func test_trees_out_of_the_ponds_sight_are_left_out_and_come_back() -> void:
	await _open(2)
	_race()
	var trees := _page.view.find_child("Trees", true, false) as MultiMeshInstance3D
	var all := trees.multimesh
	if not _to_ending(3000):
		return
	var shown := trees.multimesh.visible_instance_count
	check(shown > 0 and shown < all.instance_count, "%d of %d trees" % [shown, all.instance_count])
	_out_of_game()
	_host.picture(100)
	check(trees.multimesh == all, "all the trees again")


## Each racer's own vehicle is parked at the pond, in the color set in use, and its wheels are on the ground (the
## fountain's y 0).
func test_the_parked_vehicles_are_the_racers_own_and_stand_on_the_ground() -> void:
	await _open(4)
	var animals: Dictionary[String, bool] = {}
	for set_number: int in [PlayerColors.EVERYONE, PlayerColors.RED_GREEN, PlayerColors.BLUE_YELLOW]:
		PlayerColors.use(set_number)
		_race()
		if not _to_ending(1500):
			break
		var stage := _ending().stage
		# The vehicles have no public name: the stage only shows them.
		var parked: Dictionary[String, Node3D] = stage._vehicles
		var shown := 0
		for id: String in parked:
			var car := parked[id]
			if not car.visible:
				continue
			shown += 1
			var body := car.get_child(0) as MeshInstance3D
			eq(body.mesh, (_page.view.cars[id] as MeshInstance3D).mesh, "%s's own, set %d" % [id, set_number])
			var low := _lowest(car.get_child(1) as MultiMeshInstance3D, id)
			check(absf((car.transform * Vector3(0, low, 0)).y) < 0.01, "%s's wheels, set %d: %f" % [id, set_number, low])
		eq(shown, 4, "four parked, set %d" % set_number)
		for player in _host.party_host.race.session.players:
			animals[player.animal] = true
		_out_of_game()
		_close_race()
		_host.party_host.ask(Asks.What.NEXT, _host.party_host.party.turn)
		_host.picture(8000)
	PlayerColors.use(PlayerColors.EVERYONE)
	check(animals.size() > 1, "more than one kind of vehicle: %s" % [animals.keys()])


# How far down the wheels reach, in the car's own units. The renderer of the tests keeps no instance places, so they
# are the ones of the racer's vehicle.
func _lowest(wheels: MultiMeshInstance3D, id: String) -> float:
	var out := INF
	var box := wheels.multimesh.mesh.get_aabb()
	var players := _host.party_host.race.session.players
	var animal: String = players.filter(func(player: Object) -> bool: return player.get("id") == id)[0].animal
	var places := Table.of(animal).wheels
	eq(wheels.multimesh.instance_count, places.size(), "%s's wheels" % id)
	for at in places:
		out = minf(out, (at * box).position.y)
	return out


## Counts how often the race's whole scene is searched for its fountain.
class Counted extends PodiumView:
	var searches := 0

	func _has_fountain(whole: Node3D) -> bool:
		searches += 1
		return super(whole)


func test_the_race_is_searched_once_for_its_fountain_and_not_in_every_picture() -> void:
	await _open(2)
	_race()
	var ending := Counted.new(_page)
	_page.add_child(ending)
	for i in 60:
		_host.picture(16)
		ending.follow()
	check(ending.stage != null, "the ending is being built")
	eq(ending.searches, 1, "searches in 60 pictures")


## The next race may be on a track with no fountain, in the same picture node.
func test_the_next_race_is_searched_for_its_own_fountain() -> void:
	await _open(2)
	_race()
	var ending := Counted.new(_page)
	_page.add_child(ending)
	_host.picture(16)
	ending.follow()
	eq(ending.searches, 1, "searches in the first race")
	var first := _page.view
	_to_ending(100)
	_out_of_game()
	_host.party_host.ask(Asks.What.NEXT, _host.party_host.party.turn)
	_host.picture(8000)
	_to_game()
	for i in 3:
		_host.picture(16)
		ending.follow()
	check(_page.view == first and _page.race_now() != null, "another race in the same picture")
	eq(ending.searches, 2, "searches after the second race began")


func test_two_players_get_two_steps() -> void:
	await _stands(2, 2, 0)


func test_three_players_get_three_steps_and_no_pad() -> void:
	await _stands(3, 3, 0)


func test_four_players_get_three_steps_and_the_fourth_the_pad() -> void:
	await _stands(4, 3, 1)


func test_a_lone_player_stands_with_the_computers() -> void:
	await _stands(1, 3, 1)


func _press(at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	_view.push_input(press, true)


func test_a_press_skips_after_1200_ms_but_not_on_the_pause_button() -> void:
	await _open(2)
	_race()
	if not _to_ending(500):
		return
	_press(Vector2(SIZE) * 0.5)
	check(not _host.party_host.podium.over(), "0.5 s: nothing")
	_to_ending(1500)
	_press(_page.corner.get_global_rect().get_center())
	check(not _host.party_host.podium.over(), "a press on Pause is Pause's")
	_press(Vector2(SIZE) * 0.5)
	check(_host.party_host.podium.over(), "1.5 s: skipped")
	_host.picture(100)
	eq(_host.party_host.party.phase, Party.Phase.RESULTS, "the results")


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var press := InputEventJoypadButton.new()
		press.button_index = button
		press.pressed = down
		_view.push_input(press, true)


## Before 1.2 s, when nothing skips, and after it.
func test_a_pads_start_asks_for_pause_and_its_a_skips() -> void:
	await _open(2)
	_race()
	var asked: Array[int] = [0]
	_page.pause.connect(func() -> void: asked[0] += 1)
	for at_ms: int in [500, 1500]:
		if not _to_ending(at_ms):
			return
		asked[0] = 0
		_pad(JOY_BUTTON_START)
		eq(asked[0], 1, "Start at %d ms asks once" % at_ms)
		check(not _host.party_host.podium.over(), "nothing skipped at %d ms" % at_ms)
	_pad(JOY_BUTTON_A)
	check(_host.party_host.podium.over(), "A skips")


# What the ending borrows from the race's picture: what is shown, its camera and its light.
func _state() -> Array:
	var parts: Array[Node] = _page.view.get_children()
	parts.append_array(_page.view.find_child("Fountain", true, false).get_children())
	parts.append(_page.hud)
	var shown := parts.map(func(node: Node) -> bool: return node.get("visible") != false)
	var sun := _page.view.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D
	var world := _page.view.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	return [shown, _view.get_camera_3d() == _page.view.camera, sun.basis.is_equal_approx(Basis.looking_at(
		preload("res://scripts/speed_view.gd").SUN.normalized())), world.environment.ambient_light_energy,
		world.environment.background_color, _page.find_children("Podium", "", true, false).size(),
		_ending().get_child_count()]


func test_after_three_races_in_a_row_nothing_is_left_behind() -> void:
	await _open(4)
	var counts: Array[int] = []
	for game in 3:
		_race()
		# Well into the race, past what the start itself shows and hides.
		for i in 60:
			_host.picture(100)
		var before := _state()
		if not _to_ending(3000):
			return
		_out_of_game()
		_host.picture(100)
		eq(_state(), before, "race %d: as before the ending" % (game + 1))
		counts.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) as int)
		_close_race()
		var party: Party = _host.party_host.party
		_host.party_host.ask(Asks.What.NEXT, party.turn)
		_host.picture(8000)
	check(counts.size() == 3 and counts[2] <= counts[1], "no more nodes after the third race: %s" % [counts])
