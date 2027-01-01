## Who is away, on the big screen: a gray head and "<name> is away" for each in the race, on the get-ready card and on the
## Pause of a party that paused itself, clear of everything else there, and gone as soon as they are back.
extends "res://tests/case.gd"

const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Away := preload("res://scripts/party/screens/away_heads.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Readability := preload("res://tests/readability.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const FRAME_MS := 100
## The card lasts 3 s and the race's start count 3 s: 70 pictures of 100 ms are past both.
const DRIVING_PICTURES := 70
const LONG := "WWWWWWWWWW"
const SHORT: Array[String] = ["Abe", "Bo", "Cal", "Dee"]

var page: Page


func unmount() -> void:
	page = null
	super()


## A player of seat and number `seat`, away unless said otherwise.
func _player(seat: int, called: String, here := false) -> Player:
	var player := Player.new()
	player.number = seat
	player.seat = seat
	player.name = called
	player.here = here
	return player


## The view alone, laid out over a whole 1920x1080 screen.
func _view() -> Away:
	var view := Away.new()
	await mount(view, Vector2i(1920, 1080))
	view.lay_out(Rect2(0, 0, 1920, 1080), 1080.0)
	return view


## The visible entries under `root`'s away view, in order; none when there is no view or it is hidden.
func _chips(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	if root == null:
		return out
	var view := root if root is Away else root.find_child("Away", true, false)
	if view == null or not (view as Control).is_visible_in_tree():
		return out
	for child in view.get_children():
		if (child as Control).visible:
			out.append(child as Control)
	return out


func _lines(root: Node) -> Array[String]:
	var out: Array[String] = []
	for chip in _chips(root):
		var line := chip.find_child("AwayName", true, false) as Label
		if line.visible:
			out.append(line.text.replace("\n", " "))
	return out


## Signs and heads keep 2.5% of the screen's height from the safe area's edge: many TVs cut the outermost edge off.
func _check_margin(root: Node, screen: Array) -> void:
	var size: Vector2i = screen[0]
	var safe: Rect2 = screen[1]
	var inner := safe.grow(-size.y * 0.025 + 0.01)
	for chip in _chips(root):
		for part: Node in [chip, chip.find_child("AwayFace", true, false), chip.find_child("AwayBack", true, false)]:
			if part == null or not (part as Control).visible:
				continue
			var rect := (part as Control).get_global_rect()
			check(inner.encloses(rect), "margin at %s: %s in %s" % [size, rect, inner])


## The head is about 1.8 times as high as one line of its text, and stands out of its sign.
func _check_heads(root: Node, at: String) -> void:
	for chip in _chips(root):
		var line := chip.find_child("AwayName", true, false) as Label
		var face := chip.find_child("AwayFace", true, false) as Control
		var one := line.get_theme_font("font").get_height(line.get_theme_font_size("font_size"))
		var ratio := face.size.y / one
		check(ratio > 1.7 and ratio < 1.9, "head 1.8 lines high at %s: %.2f" % [at, ratio])
		var back := chip.find_child("AwayBack", true, false) as Control
		if back != null and back.visible:
			check(not back.get_global_rect().encloses(face.get_global_rect()), "head stands out at " + at)


## On the card and on Pause the text is about 1.5 times the race's: 3% of the safe height, at least 14 px.
func _check_large(root: Node, screen: Array) -> void:
	var safe: Rect2 = screen[1]
	var base := maxf(safe.size.y * 0.03, 14.0)
	for chip in _chips(root):
		var px := (chip.find_child("AwayName", true, false) as Label).get_theme_font_size("font_size")
		check(px / base > 1.2 and px / base < 1.6, "1.5 times at %s: %d over %.1f" % [screen[0], px, base])


func _faces(root: Node) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for chip in _chips(root):
		out.append((chip.find_child("AwayFace", true, false) as TextureRect).texture)
	return out


func test_one_away_player_has_a_gray_head_and_their_line() -> void:
	var view := await _view()
	view.show_players([_player(1, "Ada", true), _player(2, "Leo")] as Array[Player])
	eq(_lines(view), ["Leo is away"] as Array[String], "one line")
	# Leo's own hat, not their seat's: a player made by hand has the first look, seat 1's.
	eq(_faces(view), [Heads.of(1, true)] as Array[Texture2D], "their gray head")


func test_four_away_stand_side_by_side_and_no_fifth() -> void:
	var view := await _view()
	var players: Array[Player] = []
	for i in 4:
		players.append(_player(i + 1, SHORT[i]))
	players.append(_player(4, "Eve"))
	view.show_players(players)
	await settle()
	eq(_lines(view), ["Abe is away", "Bo is away", "Cal is away", "Dee is away"] as Array[String], "the four")
	var chips := _chips(view)
	for i in range(1, chips.size()):
		eq(chips[i].position.y, chips[0].position.y, "one row")
		check(chips[i].position.x >= chips[i - 1].get_rect().end.x, "side by side, not over each other")


func test_a_player_who_is_back_is_gone_at_once() -> void:
	var view := await _view()
	var players: Array[Player] = [_player(1, "Ada"), _player(2, "Leo")]
	view.show_players(players)
	eq(_lines(view).size(), 2, "both away")
	players[0].here = true
	view.show_players(players)
	eq(_lines(view), ["Leo is away"] as Array[String], "Ada is back")
	players[1].here = true
	view.show_players(players)
	eq(_lines(view), [] as Array[String], "all back")


func test_nothing_is_written_while_nothing_changes() -> void:
	var view := await _view()
	var players: Array[Player] = [_player(1, "Ada"), _player(2, "Leo", true)]
	view.show_players(players)
	var written := view.writes
	check(written > 0, "the first showing writes")
	for i in 5:
		view.show_players(players)
		view.lay_out(Rect2(0, 0, 1920, 1080), 1080.0)
	eq(view.writes, written, "no write without a change")
	players[1].here = false
	view.show_players(players)
	check(view.writes > written, "a change writes")


## The shell on a big touch screen, its lobby open with these players, under a host that only steps when told.
func _shell(names: Array[String], screen: Array = SCREENS[1]) -> void:
	# The screen before this one left its party saved.
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	await _press(page.title.main)
	page.host.set_process(false)
	for i in names.size():
		page.host.party_host.party.join(i + 1, i + 1)
		page.host.party_host.party.player(i + 1).name = names[i]
	page.host.party_host.options.laps = 1
	page.host.party_host.options.car_speed = 5.0
	page.lobby.refresh()
	await settle()


func _press(button: Control) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = button.get_global_rect().get_center()
		e.global_position = e.position
		e.pressed = down
		button.get_viewport().push_input(e)
	await settle()


func _start() -> void:
	await _press(page.lobby.find_child("Start", true, false) as Button)
	await _press(page.setup.find_child("Start", true, false) as Button)
	past_goal(page.host.party_host.party)
	await _run(1)


func _run(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)
	await settle()


func _to_game() -> void:
	await _start()
	await _run(DRIVING_PICTURES)
	eq(page.host.party_host.party.phase, Party.Phase.GAME, "in the game")


func _here(numbers: Array, here: bool) -> void:
	for number: int in numbers:
		page.host.party_host.party.set_here(number, here)
	await _run(1)


func _is_away_lines(names: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for called in names:
		out.append(called + " is away")
	return out


func test_the_race_says_who_is_away_and_stops_when_they_are_back() -> void:
	await _shell(["Ada", "Leo"])
	await _to_game()
	eq(_lines(page.rally), [] as Array[String], "all in")
	await _here([2], false)
	eq(_lines(page.rally), ["Leo is away"] as Array[String], "away")
	var view := page.rally.find_child("Away", true, false) as Away
	var written := 0 if view == null else view.writes
	await _run(20)
	eq(0 if view == null else view.writes, written, "no write in 20 pictures without a change")
	await _here([2], true)
	eq(_lines(page.rally), [] as Array[String], "back")


## Four of the longest names, 1 or 3 of them away while another drives on; then what each part of the picture takes.
func test_the_race_keeps_who_is_away_clear_of_the_track_ranking_pause_and_count() -> void:
	for screen: Array in SCREENS:
		for away: int in [1, 3]:
			await _race_with_away(screen, away)
			unmount()


func _race_with_away(screen: Array, away: int) -> void:
	var at := "%s with %d" % [screen[0], away]
	await _shell([LONG, LONG, LONG, LONG], screen)
	await _start()
	while page.host.party_host.party.phase != Party.Phase.GAME:
		await _run(1)
	# Where the cars stand on the start grid.
	var grid: Array[Rect2] = page.rally.view.car_boxes.duplicate()
	await _run(DRIVING_PICTURES)
	# All four away pauses the party; the race page's own heads are then under Pause, so one comes back.
	for number in away:
		await _here([number + 1], false)
	if away == 3:
		# A pause by itself needs all four: here nothing paused.
		check(page.pause == null, "not paused at " + at)
	await _press_pause_and_go_on()
	var chips := _chips(page.rally)
	eq(chips.size(), away, "a head each at " + at)
	# With 1 away their sign; with 3 away one sign, for the newest: the third to leave has the smallest time away.
	eq(_lines(page.rally), _is_away_lines([LONG]), "one sign at " + at)
	for chip in chips:
		if (chip.find_child("AwayName", true, false) as Label).visible:
			eq((chip.find_child("AwayFace", true, false) as TextureRect).texture, Heads.of(away, true), "newest " + at)
	_check_row(screen, grid, at)


## Clear of the road, the start grid, the ranking and the button, one row, inside the margin and readable.
func _check_row(screen: Array, grid: Array[Rect2], at: String) -> void:
	var safe: Rect2 = screen[1]
	var chips := _chips(page.rally)
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var eye := Frame.camera_at(track, Vector2(screen[0])).affine_inverse()
	var loop := Frame.box_seen(Vector2(screen[0]), eye * Frame.road(track, track.road_width / 2.0))
	var taken: Array[Rect2] = [loop, page.rally.hud.ranking.covered(), page.rally.corner.get_global_rect(),
		page.rally.hud.ranking.lap.get_global_rect(), page.rally.hud.count_chip.get_global_rect()]
	taken.append_array(grid)
	check(grid.size() == 4, "four cars on the grid at " + at)
	for i in chips.size():
		var rect := chips[i].get_global_rect()
		eq(rect.position.y, chips[0].get_global_rect().position.y, "one row at " + at)
		check(safe.grow(0.5).encloses(rect), "in the safe area at %s: %s" % [at, rect])
		for other in taken:
			check(not rect.intersects(other), "clear at %s: %s over %s" % [at, rect, other])
		for j in i:
			# Heads may overlap by the clear sides of their pictures, at most a half.
			var shared := rect.intersection(chips[j].get_global_rect()).size.x
			check(shared <= chips[j].get_global_rect().size.y * 0.5, "not on each other at %s: %.0f" % [at, shared])
	_check_margin(page.rally, screen)
	_check_heads(page.rally, at)
	var view := page.rally.find_child("Away", true, false) as Control
	var got := Readability.check(view, Vector2(screen[0]))
	eq(got.faults, [] as Array[String], "readable at " + at)
	eq(got.seen, 1, "one line looked at, at " + at)


## Nothing to do while nothing paused; a party that paused goes on.
func _press_pause_and_go_on() -> void:
	if page.pause != null:
		check(page.host.party_host.ask(Asks.What.GO_ON, page.host.party_host.party.turn), "goes on")
		await _run(1)


## Short names would fit three signs side by side on a big screen; with three away still only the newest has one.
func test_three_away_have_one_sign_even_where_three_would_fit() -> void:
	await _shell(SHORT, SCREENS[3])
	await _to_game()
	for number: int in [1, 2]:
		await _here([number], false)
	eq(_lines(page.rally), _is_away_lines(["Abe", "Bo"]), "two away keep their signs")
	await _here([3], false)
	eq(_chips(page.rally).size(), 3, "three heads")
	eq(_lines(page.rally), _is_away_lines(["Cal"]), "one sign, for the newest")


## Where a centered line's letters really are.
func _ink(label: Label) -> Rect2:
	var wide := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		label.get_theme_font_size("font_size")).x
	var box := label.get_global_rect()
	return Rect2(box.get_center().x - wide / 2.0, box.position.y, wide, box.size.y)


func test_the_card_says_who_is_away_while_the_party_stands_still_with_nobody_here() -> void:
	for screen: Array in SCREENS:
		var at := str(screen[0])
		await _shell([LONG, LONG, LONG, LONG], screen)
		await _start()
		await _here([1, 2, 3, 4], false)
		await _run(40)
		eq(page.host.party_host.party.phase, Party.Phase.CARD, "the card waits")
		eq(_lines(page.card), _is_away_lines([LONG, LONG, LONG, LONG]), "four lines at " + at)
		_check_nobody(screen, at)
		await _check_some(screen, at)
		unmount()


## What the card's words and pictures take, but for "Get ready!".
func _taken_on_card() -> Array[Rect2]:
	var taken: Array[Rect2] = [page.card.corner.get_global_rect()]
	for named: String in ["Game", "Kind"]:
		taken.append(_ink(page.card.find_child(named, true, false) as Label))
	# The two cars are 1.6 heights wide each with a quarter between; arrows and thumbs take 3.63 heights.
	for art: Array in [["Cars", 3.45], ["Controls", 3.63]]:
		var box := (page.card.find_child(art[0], true, false) as Control).get_global_rect()
		var wide: float = box.size.y * art[1]
		taken.append(Rect2(box.get_center().x - wide / 2.0, box.position.y, wide, box.size.y))
	return taken


## Nobody here: the heads stand in the middle, in the place of "Get ready!".
func _check_nobody(screen: Array, at: String) -> void:
	var safe: Rect2 = screen[1]
	var taken := _taken_on_card()
	check(not (page.card.find_child("GetReady", true, false) as Label).visible, "no Get ready! at " + at)
	var middle := Rect2()
	for chip in _chips(page.card):
		middle = chip.get_global_rect() if not middle.has_area() else middle.merge(chip.get_global_rect())
	check(absf(middle.get_center().x - safe.get_center().x) < safe.size.x * 0.02, "in the middle at " + at)
	var ready := (page.card.find_child("GetReady", true, false) as Label).get_global_rect()
	check(middle.intersects(ready), "in the place of Get ready! at %s: %s, %s" % [at, middle, ready])
	_check_margin(page.card, screen)
	_check_heads(page.card, at)
	_check_large(page.card, screen)
	for chip in _chips(page.card):
		var rect := chip.get_global_rect()
		check(safe.grow(0.5).encloses(rect), "in the safe area at %s: %s" % [at, rect])
		for other in taken:
			check(not rect.intersects(other), "clear at %s: %s over %s" % [at, rect, other])
	var view := page.card.find_child("Away", true, false)
	if view != null:
		var got := Readability.check(view, Vector2(screen[0]))
		eq(got.faults, [] as Array[String], "readable at " + at)


## One back: "Get ready!" returns, and the rest stand at the left, clear of everything.
func _check_some(screen: Array, at: String) -> void:
	var taken := _taken_on_card()
	await _here([1], true)
	check((page.card.find_child("GetReady", true, false) as Label).visible, "Get ready! is back at " + at)
	eq(_lines(page.card), _is_away_lines([LONG, LONG, LONG]), "three lines at " + at)
	_check_margin(page.card, screen)
	_check_heads(page.card, at)
	_check_large(page.card, screen)
	taken.append(_ink(page.card.find_child("GetReady", true, false) as Label))
	var some := _chips(page.card)
	for i in some.size():
		for other in taken:
			check(not some[i].get_global_rect().intersects(other), "some clear at %s: %s over %s" % [at,
				some[i].get_global_rect(), other])
		for j in i:
			check(not some[i].get_global_rect().intersects(some[j].get_global_rect()), "apart at " + at)
	var seen := Readability.check(page.card.find_child("Away", true, false), Vector2(screen[0]))
	eq(seen.faults, [] as Array[String], "readable with some away at " + at)
	await _here([1, 2, 3, 4], true)
	eq(_lines(page.card), [] as Array[String], "all back at " + at)


func test_a_phones_small_card_says_nobody_is_away() -> void:
	var card := CardPage.new()
	await mount(card, Vector2i(844, 390))
	card.lay_out(Rect2(0, 0, 844, 390))
	card.show_game(1, 3)
	card.refresh()
	eq(_lines(card), [] as Array[String], "no away heads")


func test_pause_with_everybody_away_shows_the_heads_and_no_name() -> void:
	for screen: Array in SCREENS:
		var at := str(screen[0])
		var safe: Rect2 = screen[1]
		await _shell([LONG, LONG, LONG, LONG], screen)
		await _to_game()
		await _here([1, 2, 3, 4], false)
		check(page.pause != null, "paused by itself")
		eq(_lines(page.pause), _is_away_lines([LONG, LONG, LONG, LONG]), "four lines at " + at)
		eq(page.pause.title.text, "Pause", "no name paused")
		# The race behind does not say it a second time.
		eq(_lines(page.rally), [] as Array[String], "none behind the pause")
		var card := page.pause.card.get_global_rect()
		# The ranking is still to be seen through the shade.
		var lap := page.rally.hud.ranking.lap.get_global_rect()
		var rows := page.rally.hud.ranking.covered()
		for chip in _chips(page.pause):
			var rect := chip.get_global_rect()
			check(safe.grow(0.5).encloses(rect), "in the safe area at %s: %s" % [at, rect])
			check(not rect.intersects(card), "clear of the card at %s: %s" % [at, rect])
			check(not rect.intersects(lap) and not rect.intersects(rows), "clear of the ranking at %s: %s" % [at, rect])
		_check_margin(page.pause, screen)
		_check_heads(page.pause, at)
		_check_large(page.pause, screen)
		var view := page.pause.find_child("Away", true, false)
		if view != null:
			var got := Readability.check(view, Vector2(screen[0]))
			eq(got.faults, [] as Array[String], "readable at " + at)
		await _here([1], true)
		eq(_lines(page.pause), _is_away_lines([LONG, LONG, LONG]), "one back at " + at)
		unmount()


func test_a_pause_somebody_asked_for_shows_no_away_heads() -> void:
	await _shell(["Ada", "Leo"])
	await _to_game()
	await _here([2], false)
	await _press(page.rally.corner)
	check(page.pause != null, "paused")
	eq(_lines(page.pause), [] as Array[String], "no heads on a pause that was asked for")


func test_a_card_under_pause_drops_the_away_line_when_the_player_is_back() -> void:
	await _shell(["Ada", "Leo"])
	await _start()
	await _here([2], false)
	await _press(page.card.corner)
	await _run(1)
	check(page.pause != null and page.pause.is_visible_in_tree(), "paused")
	eq(_lines(page.card), _is_away_lines(["Leo"]), "away, under the shade")
	await _here([2], true)
	eq(_lines(page.card), [] as Array[String], "back, under the shade")
