## The big screen's Shape Race built before its page is up, while sides are picked and on the card: in small steps, one a
## picture, started over when the game's plan changes, and freed whole.
extends "res://tests/shape_page_case.gd"

const Ahead := preload("res://scripts/party/screens/shape_page_ahead.gd")
const AheadTimes := preload("res://tests/ahead_times.gd")
const KeptState := preload("res://tests/kept_state.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The longest one step of the building may take on this PC.
const MOST_STEP_MS := 8.0
const ROUNDS := 10
## More seeds than it takes to draw a named picture.
const SEEDS := 200

var ahead: Ahead


func unmount() -> void:
	if ahead != null:
		ahead.drop()
	ahead = null
	super()


## The game has picked a picture, as on the card; nothing is started. With `id`, that picture.
func plan_picture(id := "") -> void:
	for game_seed in range(5, SEEDS):
		shape.drop_ahead()
		shape.ahead(host.party_host.party.players, func() -> int: return game_seed)
		if id == "" or shape.planned_puzzle() == id:
			return
	check(false, "no seed draws " + id)


## Every step, with the model's load waited for; each step's time in ms (ahead_times.gd).
func build_all() -> Array[float]:
	var took := AheadTimes.of(ahead, host, 2, MOST_WAITS)
	check(ahead.built() and ahead.left() == 0, "all built")
	return took


# One go: the picture built anew by a new builder from the stores as they were, each step's time in ms.
func _step_ms(id: String, stores: KeptState) -> Array[float]:
	stores.restore()
	plan_picture(id)
	ahead = Ahead.new()
	var took := build_all()
	ahead.drop()
	return took


func meshes_of_pieces() -> int:
	var out := 0
	for node in ahead.view.boards:
		out += node.pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.mesh != null).size()
	return out


func test_it_is_all_there_before_the_match() -> void:
	await open_host([0, 1, 0, 1])
	plan_picture("windmill")
	ahead = Ahead.new()
	ahead.follow(host)
	check(not ahead.built(), "one step a picture, not all at once")
	build_all()
	check(ahead.built(), "built")
	eq(shape.game_match, null, "no match yet")
	# The windmill's 11 pieces on each of the two boards.
	eq(meshes_of_pieces(), 22, "pieces")
	eq(ahead.view.hands.size(), 4, "hands")
	var data: Resource = ahead.celebration.job.ready_data()
	check(data != null and data.get("_mesh") != null, "the winner's model is made")


func test_no_step_takes_longer_than_8_ms() -> void:
	await open_host([0, 1, 0, 1])
	for id: String in ["windmill", "lighthouse"]:
		var best := await smallest(_step_ms.bind(id, KeptState.new()), MOST_STEP_MS)
		var longest: float = best.max()
		check(longest <= MOST_STEP_MS, "%s: longest step %.2f ms" % [id, longest])


## A page that comes up early shows what is built so far: it must not give the finished picture away.
func test_no_piece_shows_while_it_is_being_built() -> void:
	await open_host([0, 1])
	plan_picture()
	ahead = Ahead.new()
	for i in MOST_WAITS:
		ahead.follow(host)
		if ahead.built():
			break
		if ahead.view == null:
			continue
		for node in ahead.view.boards:
			var seen := node.pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.visible)
			if not seen.is_empty():
				check(false, "%d pieces show with %d steps left" % [seen.size(), ahead.left()])
				return
	check(ahead.built(), "built")


func test_the_page_takes_it_over_and_stands_it_as_one_built_fresh() -> void:
	await open_host([0, 1, 0, 1])
	plan_picture()
	# Fresh: the page comes up over a match that is laid already, so nothing is built for a stand-in.
	check(shape.start(host.party_host.party.players, 5), "started")
	for i in MOST_WAITS:
		if shape.game_match != null:
			break
		OS.delay_msec(5)
		shape.step(0, 0.0)
	await put_up()
	built()
	var fresh := _placed(page.ahead)
	unmount()
	await open_host([0, 1, 0, 1])
	plan_picture()
	ahead = Ahead.new()
	build_all()
	var made := ahead.view
	await put_up(TV, false, ahead)
	if start() == null:
		return
	picture()
	check(page.ahead.view == made, "the one built ahead")
	eq(_placed(page.ahead), fresh, "camera, boards and trays")
	var shown := made.boards[0].pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.visible)
	eq(shown.size(), made.boards[0].pieces.size(), "the pieces show")


func _placed(of_ahead: Ahead) -> Array:
	var view := of_ahead.view
	var out: Array = [snappedf(view.camera.size, 0.001), view.camera.position.snapped(Vector3.ONE * 0.001)]
	for node in view.boards:
		out.append(node.position.snapped(Vector3.ONE * 0.001))
		var box := node.tray.mesh.get_aabb()
		out.append([box.position.snapped(Vector3.ONE * 0.001), box.size.snapped(Vector3.ONE * 0.001)])
	return out


func test_a_new_plan_starts_over() -> void:
	await open_host([0, 1])
	plan_picture("windmill")
	ahead = Ahead.new()
	build_all()
	var first := ahead.view
	plan_picture("lighthouse")
	ahead.follow(host)
	check(not ahead.built(), "started over")
	build_all()
	check(ahead.view != first, "another picture")
	await settle()
	check(not is_instance_valid(first), "the old one is freed")


## Four steps are known before the view is planned (puzzle, room, match, view), and a picture that starts over runs one.
func test_each_thing_it_is_built_for_starts_it_over_and_nothing_else_does() -> void:
	await open_host([0, 1, 0, 1])
	plan_picture("windmill")
	ahead = Ahead.new()
	ahead.follow(host)
	var party := host.party_host.party
	var look := party.player(1).look
	var changes: Dictionary[String, Callable] = {
		"a hat": func() -> void: look.hat = "cap" if look.hat != "cap" else "bow",
		"an animal": func() -> void: look.animal = party.player(2).look.animal,
		"a face": func() -> void: look.face = PlayerLook.FACES[1] if look.face != PlayerLook.FACES[1] else PlayerLook.FACES[0],
		"a color": func() -> void: look.color = 7,
		"the color set": func() -> void: PlayerColors.use(1),
		"the sides": func() -> void: party._sides.in_order = PackedInt32Array([1, 0, 1, 0]),
		"one team": func() -> void: shape.one_team = true,
		"the screen": func() -> void: shape.view = Vector2(1280, 800),
		"its safe area": func() -> void: shape.safe = Rect2(10, 10, 1200, 700),
		"a phone's screen": func() -> void: shape.phone = true,
		"who is in": func() -> void: party.players.pop_back(),
	}
	for what in changes:
		ahead.follow(host)
		eq(ahead.left(), 2, what + ": the picture before goes on")
		changes[what].call()
		ahead.follow(host)
		eq(ahead.left(), 3, what + " starts it over")


func test_without_a_plan_nothing_is_kept() -> void:
	await open_host([0, 1])
	plan_picture()
	ahead = Ahead.new()
	build_all()
	shape.drop_ahead()
	ahead.follow(host)
	eq([ahead.view, ahead.celebration, ahead.left()], [null, null, 0], "nothing")


## Ten rounds, each leaving at another step of the building: with the page up and away, and by the builder alone.
func test_leaving_at_any_step_leaves_no_node_behind() -> void:
	await open_host([0, 1, 0, 1])
	plan_picture("windmill")
	ahead = Ahead.new()
	build_all()
	var steps := ahead.view.boards[0].pieces.size() * 2 + 20
	ahead.drop()
	await settle()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for stop_at in steps:
		ahead = Ahead.new()
		for i in stop_at:
			ahead.follow(host)
		ahead.drop()
	await settle()
	eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), orphans, "no orphan")
	eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes, "no node")
	for stop_at in ROUNDS:
		await put_up()
		pictures(stop_at * 5)
		var shell := page.get_parent()
		shell.remove_child(page)
		page.free()
		shell.queue_free()
		_mounted.erase(shell)
	await settle()
	eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), orphans, "no orphan after the pages")
	eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes, "no node after the pages")
