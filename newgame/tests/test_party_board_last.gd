## The board before the last game, through the real shell: the tall golden floor to come rises once over every house
## with the toy on top, a shine runs up it now and then, and the page after it finds nothing of it. Times are sums by
## hand: a picture is 0.1 s, the floor begins 0.4 s after the town is seen and takes 1.4 s; it is 3.936 high.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const RewardAhead := preload("res://scripts/party/screens/reward_ahead.gd")
const TownState := preload("res://tests/town_state.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const KeptState := preload("res://tests/kept_state.gd")

const STEP_MOST_MS := 8.0
const TV: Array = [Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)]
const PHONE: Array = [Vector2i(956, 440), Rect2(62, 0, 832, 419)]
const FRAME_MS := 100
## One plain floor's height, where the shine is halfway up, and the tall floor's.
const HIGH := 1.968
const TALL := 3.936
const NEAR := 0.01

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


func test_every_house_gets_the_tall_golden_floor_and_a_free_lot_none() -> void:
	if not await _to_board(3):
		return
	var want: Array = [[1, true], [1, true], [1, true], [0, false]]
	eq(BoardPage.lots_of(_party()).map(_pale_said), want, "the board's lots")
	var ahead := RewardAhead.new()
	ahead.follow(page.town, _party(), TV[1])
	eq(ahead.lots.map(_pale_said), want, "the moment before the board builds the same")
	for i in 4:
		eq(page.town.view.pale_of(i) != null, i < 3, "floors on lot %d" % i)


func test_before_another_game_no_house_gets_floors() -> void:
	if not await _to_board(2, TV, 3):
		return
	eq(BoardPage.lots_of(_party()).map(_pale_said), [[0, false], [0, false], [0, false], [0, false]], "lots")
	_pictures(30)
	check(page.town.view.pale_of(0) == null, "nothing built")
	_toys_over_roofs(2, 0.0)


func test_the_tall_floor_rises_slowly_once_with_the_toy_on_top() -> void:
	if not await _to_board(2):
		return
	# Seconds after the town is seen, floors standing.
	var told := 0
	for row: Array in [[4, 0.0], [11, 0.5], [18, 1.0], [40, 1.0], [90, 1.0]]:
		_pictures(row[0] - told)
		told = row[0]
		_grown_is(2, row[1], "after %d pictures" % told)
		_toys_over_roofs(2, row[1] * TALL)


func test_they_wait_until_the_town_is_seen() -> void:
	if not await _to_board(2, TV, 4, false):
		return
	check(page.town.view.ahead.left() > 0, "still building")
	for i in 30:
		page.host.picture(FRAME_MS)
	await _stand()
	_pictures(4)
	_grown_is(2, 0.0, "not begun under the lawn")
	_pictures(7)
	_grown_is(2, 0.5, "half way up")


func test_then_a_shine_runs_up_them_now_and_then() -> void:
	if not await _to_board(2):
		return
	# A shine starts at 2.4 s and every 3 s after, takes 1 s and is halfway up, at one floor's height, after half of it.
	var told := 0
	for row: Array in [[20, false], [29, true], [40, false], [59, true]]:
		_pictures(row[0] - told)
		told = row[0]
		for i in 2:
			var at := _uniform(i, "glint")
			if row[1]:
				check(absf(at - HIGH) < NEAR, "lot %d after %d pictures: shine at %s" % [i, told, at])
			else:
				check(at < -HIGH, "lot %d after %d pictures: no shine, got %s" % [i, told, at])


func test_under_pause_they_stand_still() -> void:
	if not await _to_board(1):
		return
	_pictures(11)
	_party().pause(Party.SCREEN)
	await _picture()
	_pictures(20)
	_grown_is(1, 0.5, "as they were")
	_party().go_on()
	await _picture()
	_pictures(7)
	_grown_is(1, 1.0, "going on")


func test_the_next_page_finds_nothing_of_them() -> void:
	if not await _to_board(2):
		return
	_pictures(29)
	_grown_is(2, 1.0, "up")
	page.board.next.pressed.emit()
	await settle()
	eq(_party().phase, Party.Phase.CARD, "get ready")
	_grown_is(2, 0.0, "told away")
	_toys_over_roofs(2, 0.0)
	for i in 2:
		check(_uniform(i, "glint") < -HIGH, "no shine left")


## The town's limit for one step is 8 ms, with nothing made before.
func test_no_step_of_the_golden_floors_takes_long() -> void:
	if not await _to_board(8, TV, 4, false):
		return
	HouseCups._built.clear()
	HouseStatue._data.clear()
	var kinds: Array[String] = []
	var best := await smallest(_golden_ms.bind(KeptState.new(), kinds), STEP_MOST_MS)
	for i in best.size():
		check(best[i] < STEP_MOST_MS, "%s took %.1f ms" % [kinds[i], best[i]])
	eq(kinds.count("pale floor"), 8, "one floor on each of eight")


# One go: a new board over an unbuilt town, all its steps run from the stores as they were; the times in ms of those of
# the pale floors.
func _golden_ms(stores: KeptState, kinds: Array[String]) -> Array[float]:
	_leave_page()
	kinds.clear()
	var took: Array[float] = []
	if not await _to_board(8, TV, 4, false):
		return took
	stores.restore()
	var view := page.town.view
	view.ahead.cancel()
	var room := BoardPage.room_of(TV[1], TV[0].y)
	for step in view.steps(BoardPage.lots_of(_party()), room.x, room.y):
		var from := Time.get_ticks_usec()
		step.run.call()
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		if step.kind.begins_with("pale"):
			took.append(ms)
			kinds.append(step.kind)
	return took


func _leave_page() -> void:
	page.get_parent().remove_child(page)
	page.free()
	unmount()


func test_the_floors_and_toys_stay_clear_of_the_card_and_the_buttons() -> void:
	for screen: Array in [TV, PHONE]:
		for players: int in [2, 4, 8]:
			if await _to_board(players, screen):
				_pictures(20)
				_check_clear(players, screen)
			_leave_page()


func _check_clear(players: int, screen: Array) -> void:
	var covers: Array[Rect2] = [(page.board.find_child("NextCard", true, false) as Control).get_global_rect(),
		page.board.next.get_global_rect(), page.board.corner.get_global_rect()]
	var whole := Rect2(Vector2.ZERO, Vector2(screen[0]))
	for i in players:
		var pale := page.town.view.pale_of(i)
		var toy := page.town.view.toy_of(i)
		if pale == null or toy == null:
			check(false, "no floors or toy on lot %d" % i)
			return
		for part: Rect2 in [_on_screen(pale), _on_screen(toy)]:
			var what := "%s with %d, lot %d: %s" % [screen[0], players, i, part]
			check(whole.encloses(part), what + " leaves the screen")
			for cover in covers:
				check(not part.intersects(cover), "%s under %s" % [what, cover])


# What the camera sees of a part and all under it.
func _on_screen(part: Node3D) -> Rect2:
	var camera: Camera3D = page.town.view.camera
	var meshes: Array[Node] = part.find_children("*", "MeshInstance3D", true, false)
	if part is MeshInstance3D:
		meshes.append(part)
	var out := Rect2()
	var first := true
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		var box := mesh.get_aabb()
		for i in 8:
			var at := camera.unproject_position(mesh.global_transform * box.get_endpoint(i))
			out = Rect2(at, Vector2.ZERO) if first else out.expand(at)
			first = false
	return out


func _pale_said(lot: RefCounted) -> Array:
	return [lot.get("pale"), lot.get("pale_golden")]


func _uniform(index: int, called: String) -> float:
	var pale := page.town.view.pale_of(index)
	if pale == null:
		return 0.0
	var value: Variant = (pale.material_override as ShaderMaterial).get_shader_parameter(called)
	return 0.0 if value == null else float(value)


func _grown_is(players: int, want: float, what: String) -> void:
	for i in players:
		check(page.town.view.pale_of(i) != null, "%s: floors on lot %d" % [what, i])
		var got := _uniform(i, "grown")
		check(absf(got - want) < NEAR, "%s: lot %d has %s floors, want %s" % [what, i, got, want])


func _toys_over_roofs(players: int, want: float) -> void:
	for i in players:
		var got: float = page.town.view.toy_of(i).position.y - page.town.view.house_of(i).toy_spot().y
		check(absf(got - want) < NEAR, "toy %d is %s over its roof, want %s" % [i, got, want])


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


func _stand() -> void:
	TownState.run(page.town.view)
	await settle()


func _party() -> Party:
	return page.host.party_host.party


## To the board of a five-game party after `played` of its games, the town standing unless `stands` is false. The games
## are skipped, so no race runs; no picture has passed over the standing town yet.
func _to_board(players: int, screen: Array = TV, played := 4, stands := true) -> bool:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_board_last.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = screen[1]
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = "P%d" % (i + 1)
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().games_played = played - 1
	_party().skip()
	# No picture of the board yet: the first one is the test's.
	page.host.picture(0)
	await settle()
	check(page.board != null, "a board page is there")
	if page.board != null and stands:
		await _stand()
	return page.board != null
