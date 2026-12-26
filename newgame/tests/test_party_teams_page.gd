## The big screen's teams page: two boards with the heads of who stands where, and Start. The page is mounted alone
## over a host that only steps when a test says so. The sides are told to the party by its own "sides" (the stand-in
## below holds them while party.gd has none). Times and places are sums by hand: a hop takes 0.3 s.
extends "res://tests/party_case.gd"

const TeamsPage := preload("res://scripts/party/screens/teams_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Readability := preload("res://tests/readability.gd")

const TV: Vector2i = Vector2i(1920, 1080)
const TABLET: Vector2i = Vector2i(1280, 800)


## A party that keeps "sides" where party.gd does not yet. Once it does, these two are never asked.
class SidedParty extends Party:
	var _told := PackedInt32Array()

	func _get(property: StringName) -> Variant:
		return _told if property == &"sides" else null

	func _set(property: StringName, value: Variant) -> bool:
		if property != &"sides":
			return false
		_told = value
		return true


var page: TeamsPage
var host: HostPage
var _chosen: Array[int] = []


func unmount() -> void:
	super()
	page = null
	host = null


## The page over a lobby with one player per name in `sides`, each on the side told.
func _show(sides: Array, size := TV, names: Array[String] = []) -> void:
	host = HostPage.new()
	await mount(host, Vector2i(16, 16))
	check(host.start(), "hosting")
	host.open_party()
	host.set_process(false)
	host.party_host.party = SidedParty.new([RALLY, SHAPE] as Array[int], host.rng)
	for i in sides.size():
		_now().join(i + 1, i + 1)
		_now().player(i + 1).name = "P%d" % (i + 1) if names.is_empty() else names[i]
	_tell(sides)
	page = TeamsPage.new()
	page.finger = true
	_chosen = []
	page.start_chosen.connect(func(turn: int) -> void: _chosen.append(turn))
	await mount(page, size)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.lay_out(Rect2(Vector2.ZERO, Vector2(size)))
	page.show_host(host)
	await settle()


func _now() -> Party:
	return host.party_host.party


func _tell(sides: Array) -> void:
	_now().set(&"sides", PackedInt32Array(sides))


## `count` pictures of 50 ms.
func _pictures(count: int) -> void:
	for i in count:
		host.picture(50)


func _node(path: String) -> Control:
	var found := page.find_child(path, true, false) as Control
	check(found != null, "%s is there" % path)
	return found


func _head(seat: int) -> Control:
	return _node("Head%d" % seat)


func _part(seat: int, called: String) -> Control:
	var head := _head(seat)
	if head == null:
		return null
	var found := head.find_child(called, true, false) as Control
	check(found != null, "%s of seat %d is there" % [called, seat])
	return found


func _middle(on: Control) -> Vector2:
	return on.get_global_rect().get_center()


## The seats whose head stands, shown, on this board.
func _on_board(board_name: String) -> Array[int]:
	var out: Array[int] = []
	var board := _node(board_name)
	for seat in range(1, 9):
		var head := page.find_child("Head%d" % seat, true, false) as Control
		if board != null and head != null and head.visible and board.get_global_rect().has_point(_middle(head)):
			out.append(seat)
	return out


func test_the_title_and_the_two_boards_say_their_words() -> void:
	await _show([0, 1])
	var words: Array = []
	for called: String in ["Title", "LeftWord", "RightWord"]:
		var line := _node(called) as Label
		words.append("" if line == null else line.text)
	eq(words, ["Pick a side!", "Left", "Right"], "words")
	var left := _node("BoardLeft")
	var right := _node("BoardRight")
	if left == null or right == null:
		return
	check(left.get_global_rect().end.x < right.get_global_rect().position.x, "side by side")
	eq(left.size, right.size, "one size")


func test_each_head_stands_on_its_players_board_with_the_name() -> void:
	await _show([0, 1, 0, 1], TABLET, ["Abe", "Bo", "Cal", "Dee"] as Array[String])
	eq(_on_board("BoardLeft"), [1, 3] as Array[int], "left")
	eq(_on_board("BoardRight"), [2, 4] as Array[int], "right")
	var names: Array = []
	for seat in range(1, 5):
		var line := _part(seat, "Name") as Label
		names.append("" if line == null else line.text)
	eq(names, ["Abe", "Bo", "Cal", "Dee"], "names")


func test_a_ready_player_has_the_tick_and_one_away_is_gray() -> void:
	await _show([0, 1])
	_now().set_ready(2, true)
	_now().set_here(1, false)
	_pictures(1)
	var ticks: Array = []
	for seat: int in [1, 2]:
		var tick := _part(seat, "Tick")
		ticks.append(tick != null and tick.is_visible_in_tree())
	eq(ticks, [false, true], "ticks")
	var faces: Array = []
	for seat: int in [1, 2]:
		var face := _part(seat, "Face") as TextureRect
		var look := _now().player(seat).look
		faces.append(face != null and face.texture == Heads.for_look(look, seat == 1, 2))
	eq(faces, [true, true], "seat 1 gray, seat 2 in its color")
	_now().set_here(1, true)
	_pictures(1)
	var back := _part(1, "Face") as TextureRect
	if back != null:
		check(back.texture == Heads.for_look(_now().player(1).look, false, 2), "back in color")


func test_a_still_page_writes_nothing() -> void:
	await _show([0, 1])
	var writes := page.writes
	_pictures(5)
	eq(page.writes, writes, "written again")


## Seat 1 goes from Left to Right: seen in one picture, then 0.3 s to get there, half of it done after 0.15 s.
func test_a_head_hops_to_the_other_board_in_three_tenths_of_a_second() -> void:
	await _show([0, 1])
	var head := _head(1)
	if head == null:
		return
	var from := _middle(head)
	var nodes := page.find_children("*", "", true, false).size()
	_tell([1, 1])
	_pictures(1)
	eq(_middle(head), from, "the picture that sees it")
	_pictures(3)
	var half := _middle(head)
	_pictures(3)
	var to := _middle(head)
	eq(_on_board("BoardRight"), [1, 2] as Array[int], "landed beside the other")
	check(to.x > from.x, "to the right: %s from %s" % [to, from])
	check(absf(half.x - (from.x + to.x) / 2.0) < 2.0, "halfway: %s between %s and %s" % [half, from, to])
	check(half.y < minf(from.y, to.y) - TV.y * 0.05, "over the line, a hop: %s" % half)
	_pictures(4)
	eq(_middle(head), to, "there it stays")
	eq(page.find_children("*", "", true, false).size(), nodes, "nothing built anew")
	check(_head(1) == head, "the same head")


func test_the_other_heads_make_room_without_a_hop() -> void:
	await _show([0, 1])
	var other := _head(2)
	if other == null:
		return
	var from := _middle(other)
	_tell([1, 1])
	_pictures(4)
	var half := _middle(other)
	_pictures(3)
	var to := _middle(other)
	check(to.x != from.x, "moved over")
	check(absf(half.x - (from.x + to.x) / 2.0) < 2.0, "halfway: %s between %s and %s" % [half, from, to])
	check(absf(half.y - from.y) < 1.0, "on the ground: %s from %s" % [half, from])


func test_start_takes_no_press_in_the_first_half_second() -> void:
	await _show([0, 1])
	eq(page.start.text, "Start", "words")
	# 0.4 s: inside the 0.5 s.
	_pictures(8)
	page.start.pressed.emit()
	eq(_chosen, [] as Array[int], "too soon")
	# 0.4 s more: past the 0.5 s and past the 0.3 s of quiet after the swallowed press.
	_pictures(8)
	var turn := _now().turn
	page.start.pressed.emit()
	eq(_chosen, [turn] as Array[int], "with the turn on screen")
	eq([_now().phase, _now().turn], [Party.Phase.LOBBY, turn], "the page changes nothing in the party")


func test_start_has_the_focus_and_ok_presses_it() -> void:
	await _show([0, 1])
	eq(page.get_viewport().gui_get_focus_owner(), page.start, "focus")
	_pictures(12)
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.physical_keycode = KEY_ENTER
		key.pressed = down
		page.get_viewport().push_input(key)
	await settle()
	eq(_chosen.size(), 1, "OK on the remote")


func test_long_names_read_whole_on_both_screens() -> void:
	var long: Array[String] = []
	for i in 8:
		long.append("W".repeat(10))
	for size: Vector2i in [TV, TABLET]:
		for sides: Array in [[0, 1], [0, 1, 0], [0, 1, 0, 1], [0, 0, 0, 0, 1, 1, 1, 1]]:
			await _show(sides, size, long)
			_now().set_ready(1, true)
			_pictures(12)
			await settle()
			_check_reads(sides.size(), size)
			unmount()


func _check_reads(count: int, size: Vector2i) -> void:
	var at := "%d players at %s" % [count, size]
	var got := Readability.check(page, Vector2(size))
	eq(got.faults, [] as Array[String], "readable, " + at)
	# The title, two words, the two buttons and one name each.
	eq(got.seen, 5 + count, "texts looked at, " + at)
	var taken: Array[Rect2] = [page.start.get_global_rect(), page.corner.get_global_rect()]
	for called: String in ["Title", "LeftWord", "RightWord"]:
		var line := _node(called)
		if line != null:
			taken.append(line.get_global_rect())
	for seat in range(1, count + 1):
		for part: String in ["Face", "Name"]:
			var found := _part(seat, part)
			if found == null:
				continue
			var rect := found.get_global_rect()
			var on_board := false
			for board: String in ["BoardLeft", "BoardRight"]:
				var under := _node(board)
				on_board = on_board or (under != null and under.get_global_rect().encloses(rect))
			check(on_board, "%s of %d on its board, %s: %s" % [part, seat, at, rect])
			for other in taken:
				check(not rect.grow(-0.5).intersects(other), "%s of %d overlaps, %s: %s %s" % [part, seat, at, rect, other])
			taken.append(rect)
