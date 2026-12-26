## The big screen's results of a Shape Race between teams or of one team, and the moment after it with several winners.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const SideResult := preload("res://scripts/party/party_side_result.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)],
]
const NAMES: Array[String] = ["Abe", "Bo", "Cal", "Dee"]
const FRAME_MS := 100
## Ten wide letters, the longest name the rules take.
const LONG_NAME := "WWWWWWWWWW"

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


## A Rally's page stands under a Shape Race's results here: the host of this worktree starts no other game.
func _to_game(players: int, screen: Array = SCREENS[3]) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_sides.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = NAMES[i]
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	_pictures(31)
	await settle()
	eq(_party().phase, Party.Phase.GAME, "phase")


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


static func _sides_of(sides: Array) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	for side: Array in sides:
		out.append(PackedInt32Array(side))
	return out


## Teams of 9 pieces; `placed` in the order of the sides.
static func _race(sides: Array, winner: int, placed: Array) -> SideResult:
	var result := SideResult.new()
	result.kind = Result.Game.SHAPE_RACE
	result.teams = Result.Teams.SIDES
	result.sides = _sides_of(sides)
	result.winner = winner
	result.placed = PackedInt32Array(placed)
	result.pieces = 9
	result.puzzle = "house"
	return result


static func _together(numbers: Array, finished: bool, placed: int) -> SideResult:
	var result := _race([numbers], Result.DRAW, [placed])
	result.teams = Result.Teams.TOGETHER
	result.finished = finished
	return result


func _finish(result: Result) -> bool:
	check(_party().game_done(result), "the game is done")
	_pictures(1)
	await settle()
	check(page.results_page != null, "a results page is there")
	return page.results_page != null


## The words a named node shows; "" when it is not shown.
func _words(node_name: String) -> String:
	var node := page.results_page.find_child(node_name, true, false) as Control
	if node == null or not node.is_visible_in_tree():
		return ""
	return node.get("text")


func _column(prefix: String, half: int) -> Array[String]:
	var out: Array[String] = []
	for i in 4:
		var said := _words("%s%d_%d" % [prefix, half, i])
		if said != "":
			out.append(said)
	return out


func _box(node_name: String) -> Rect2:
	var node := page.results_page.find_child(node_name, true, false) as Control
	if node == null or not node.is_visible_in_tree():
		return Rect2()
	return node.get_global_rect()


func test_the_right_side_won_each_half_has_its_count_heads_and_stars() -> void:
	await _to_game(4)
	if not await _finish(_race([[1, 3], [2, 4]], 1, [7, 9])):
		return
	eq(_words("Title"), "Right wins!", "title")
	eq([_words("SideWord0"), _words("SideWord1")], ["Left", "Right"], "the halves' words")
	eq([_words("Count0"), _words("Count1")], ["7/9", "9/9"], "counts")
	eq(_column("Name", 0), ["Abe", "Cal"] as Array[String], "left")
	eq(_column("Name", 1), ["Bo", "Dee"] as Array[String], "right")
	# The winning side 3 stars each, the other 1.
	eq(_column("Gain", 0), ["+1", "+1"] as Array[String], "left gains")
	eq(_column("Gain", 1), ["+3", "+3"] as Array[String], "right gains")
	check(page.results_page.find_child("Face1_0", true, false) != null, "a head")
	check(_box("Half0").end.x <= _box("Half1").position.x, "left of right: %s %s" % [_box("Half0"), _box("Half1")])
	check(_box("Title").end.y <= _box("Count0").position.y, "the title above the halves")
	var writes := page.results_page.writes
	_pictures(10)
	eq(page.results_page.writes, writes, "nothing written again")


func test_the_left_side_winning_says_so() -> void:
	await _to_game(2)
	if not await _finish(_race([[1], [2]], 0, [9, 4])):
		return
	eq(_words("Title"), "Left wins!", "title")
	eq([_words("Count0"), _words("Count1")], ["9/9", "4/9"], "counts")


func test_the_same_number_is_a_draw() -> void:
	await _to_game(3)
	if not await _finish(_race([[1, 2], [3]], Result.DRAW, [5, 5])):
		return
	eq(_words("Title"), "Draw!", "title")
	# A draw is 2 stars each.
	eq(_column("Gain", 0) + _column("Gain", 1), ["+2", "+2", "+2"] as Array[String], "gains")


func test_one_team_finished_stands_in_the_middle_and_did_it() -> void:
	await _to_game(3)
	if not await _finish(_together([1, 2, 3], true, 9)):
		return
	eq(_words("Title"), "You did it!", "title")
	eq(_words("Count0"), "9/9", "count")
	eq(_column("Name", 0), ["Abe", "Bo", "Cal"] as Array[String], "names")
	eq(_column("Gain", 0), ["+3", "+3", "+3"] as Array[String], "gains")
	eq(_box("Half1"), Rect2(), "no second half")
	eq(_words("SideWord0"), "", "no side's word")
	var middle: float = (SCREENS[3][1] as Rect2).get_center().x
	check(absf(_box("Half0").get_center().x - middle) < 1.0, "in the middle: %s" % _box("Half0"))


func test_one_team_not_finished_has_only_the_count() -> void:
	await _to_game(2)
	if not await _finish(_together([1, 2], false, 6)):
		return
	eq(_words("Title"), "", "no title")
	eq(_words("Count0"), "6/9", "count")
	eq(_column("Gain", 0), ["+1", "+1"] as Array[String], "gains")


func test_somebody_away_stands_with_their_side_and_one_star() -> void:
	await _to_game(3)
	var result := _race([[1, 3], [2]], 0, [9, 2])
	result.away = [3]
	if not await _finish(result):
		return
	eq(_column("Name", 0), ["Abe", "Cal"] as Array[String], "left")
	# The away point is 1.
	eq(_column("Gain", 0), ["+3", "+1"] as Array[String], "gains")


func test_a_result_of_teams_without_counts_shows_the_heads_and_no_count() -> void:
	await _to_game(2)
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.teams = Result.Teams.SIDES
	result.sides = _sides_of([[1], [2]])
	result.winner = 0
	if not await _finish(result):
		return
	eq(_words("Title"), "Left wins!", "title")
	eq([_words("Count0"), _words("Count1")], ["", ""], "no count")
	eq(_column("Name", 1), ["Bo"] as Array[String], "right")


func test_the_results_with_sides_read_at_every_screen_with_the_longest_names() -> void:
	var endings: Array[SideResult] = [_race([[1, 3], [2, 4]], 1, [7, 9]), _race([[1, 2, 3], [4]], -1, [5, 5]),
		_together([1, 2, 3, 4], true, 9)]
	for screen: Array in SCREENS:
		for i in endings.size():
			await _to_game(4, screen)
			for number in 4:
				_party().player(number + 1).name = LONG_NAME
			if await _finish(endings[i]):
				await settle()
				_check_reads(screen, "%s, ending %d" % [screen[0], i])
			unmount()


func _check_reads(screen: Array, at: String) -> void:
	var on := page.results_page
	# The stars pop in as they come, and are measured at rest: Pause over the page brings them there.
	on.covered = true
	var got := Readability.check(on, Vector2(screen[0]))
	eq(got.faults, [] as Array[String], "readable: " + at)
	check(got.seen >= 8, "its words were looked at: %d, %s" % [got.seen, at])
	var safe: Rect2 = screen[1]
	var card := (on.find_child("ResultCard", true, false) as Control).get_global_rect()
	check(not card.intersects(page.rally.corner.get_global_rect()), "Pause in sight: " + at)
	check(card.end.y <= on.next.get_global_rect().position.y, "clear of the button: " + at)
	var rects: Array[Rect2] = []
	for node: Node in on.find_children("*", "Control", true, false):
		var c := node as Control
		if not c.is_visible_in_tree() or not (c is Label or c is Button or c is TextureRect):
			continue
		var rect := c.get_global_rect()
		check(safe.grow(0.5).encloses(rect), "%s inside the safe area: %s %s" % [c.name, at, rect])
		check(c is Button or card.grow(0.5).encloses(rect), "%s on the card: %s" % [c.name, at])
		for other in rects:
			check(not rect.grow(-0.5).intersects(other), "%s overlaps %s: %s %s" % [c.name, other, at, rect])
		rects.append(rect)


## Two, three or four winners: the moment's card names every one of them.
func test_the_moment_names_two_three_and_four_winners() -> void:
	var endings: Array[SideResult] = [_race([[1, 2], [3, 4]], 0, [9, 3]), _race([[1, 2, 3], [4]], 0, [9, 3]),
		_together([1, 2, 3, 4], true, 9)]
	for i in endings.size():
		await _to_game(4)
		if await _finish(endings[i]):
			_party().next_step()
			# A second before the moment's 8 s end, when everything in it has happened.
			_party().step(7000)
			_pictures(1)
			await settle()
			eq(_party().phase, Party.Phase.REWARD, "the moment")
			for frame in 200:
				var card := page.find_child("WonCard", true, false) as Control
				if card != null and card.is_visible_in_tree():
					break
				_pictures(1)
				await tree.process_frame
			var said := ""
			for node: Node in page.find_child("WonCard", true, false).get_children():
				said += (node as Label).text.replace("\n", " ") + ";"
			# i + 2 winners, in seat order.
			for number in i + 2:
				check(said.contains(NAMES[number] + " won a statue!"), "winner %d of %d: %s" % [number + 1, i + 2, said])
			eq(said.count("won"), i + 2, "no more: " + said)
		unmount()
