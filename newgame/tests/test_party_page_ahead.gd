## The pages before the sides' page, the card and the results make ahead what those would otherwise make in their
## first picture: the sides' large heads, and the glyphs of each page's text at its own sizes. Every page is mounted
## alone over a host that only steps when a test says so.
extends "res://tests/party_case.gd"

const GoalPage := preload("res://scripts/party/screens/goal_page.gd")
const TeamsPage := preload("res://scripts/party/screens/teams_page.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const ResultsPage := preload("res://scripts/party/screens/results_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const PageAhead := preload("res://scripts/party/screens/page_ahead.gd")
const SideResult := preload("res://scripts/party/party_side_result.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const PlayerHeads := preload("res://scripts/party/screens/player_heads.gd")

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 800)]
## Twice the 1.5 ms one picture's share may take on this PC.
const STEP_LIMIT_MS := 3.0
const MOST_PICTURES := 3000

var host: HostPage


func unmount() -> void:
	super()
	host = null


## A started party of `count` players whose games are a Rally and a Shape Race, on the sides dealt 0, 1, 0, 1.
func _hosted(count: int) -> void:
	host = HostPage.new()
	await mount(host, Vector2i(16, 16))
	check(host.start(), "hosting")
	host.open_party()
	host.set_process(false)
	var party := Party.new([RALLY, SHAPE] as Array[int], host.rng)
	host.party_host.party = party
	for i in count:
		party.join(i + 1, i + 1)
		party.player(i + 1).name = ["Abe", "Bo", "Cal", "Dee"][i]
	party.kinds = [SHAPE, RALLY] as Array[int]
	party._sides.in_order = PackedInt32Array([0, 1, 0, 1].slice(0, count))


func _full(page: Control, size: Vector2i) -> void:
	await mount(page, size)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)


func _goal(size: Vector2i) -> GoalPage:
	var page := GoalPage.new()
	await _full(page, size)
	page.lay_out(Rect2(Vector2.ZERO, Vector2(size)))
	page.show_host(host, null)
	return page


func _teams(size: Vector2i) -> TeamsPage:
	var page := TeamsPage.new()
	page.finger = true
	await _full(page, size)
	page.lay_out(Rect2(Vector2.ZERO, Vector2(size)))
	page.show_host(host)
	await settle()
	return page


## The words of every label and button that has any, each with its size and font file.
func _shown_texts(page: Control) -> Array[PageAhead.Text]:
	var out: Array[PageAhead.Text] = []
	for node: Node in page.find_children("*", "Control", true, false):
		var control := node as Control
		if not (control is Label or control is Button) or not control.is_visible_in_tree():
			continue
		var words: String = (control as Label).text if control is Label else (control as Button).text
		if words != "":
			out.append(PageAhead.Text.new(control.get_theme_font("font"),
				control.get_theme_font_size("font_size"), words))
	return out


## Whether every letter the page shows was made ahead in that font file at that size.
func _covered(page: Control, ahead: Array[PageAhead.Text], what: String) -> void:
	var made: Dictionary[String, String] = {}
	for text in ahead:
		var key := "%s %d" % [(text.font as FontVariation).base_font.resource_path, text.px]
		made[key] = made.get(key, "") + text.words
	var shown := _shown_texts(page)
	check(not shown.is_empty(), what + ": the page shows words")
	for text in shown:
		var key := "%s %d" % [(text.font as FontVariation).base_font.resource_path, text.px]
		var missing := ""
		for letter in text.words:
			if not str(made.get(key, "")).contains(letter):
				missing += letter
		eq(missing, "", "%s: '%s' at %d px, letters not made ahead" % [what, text.words, text.px])


func test_the_goal_makes_the_sides_heads_ahead() -> void:
	await _hosted(4)
	HeadPicture.forget()
	var goal := await _goal(SCREENS[0])
	var pictures := 0
	while goal.pages.left() > 0 and pictures < MOST_PICTURES:
		host.picture(1)
		pictures += 1
	eq(goal.pages.left(), 0, "all made")
	var before := HeadPicture.painted
	await _teams(SCREENS[0])
	eq(HeadPicture.painted - before, 0, "heads painted by the sides' page")


func test_the_goal_makes_nothing_under_pause() -> void:
	await _hosted(4)
	HeadPicture.forget()
	var goal := await _goal(SCREENS[0])
	var queued := goal.pages.left()
	check(queued > 0, "something is queued")
	goal.covered = true
	for i in 5:
		host.picture(1)
	eq(goal.pages.left(), queued, "left after pictures under Pause")


func test_a_party_alone_queues_no_sides_heads() -> void:
	await _hosted(1)
	HeadPicture.forget()
	var before := HeadPicture.painted
	var goal := await _goal(SCREENS[0])
	while goal.pages.left() > 0:
		host.picture(1)
	eq(HeadPicture.painted - before, 0, "heads painted for one player")


func test_no_picture_of_the_goal_takes_long_for_it() -> void:
	await _hosted(4)
	var goal := await _goal(SCREENS[0])
	var measure := func() -> Array[float]:
		HeadPicture.forget()
		var fresh := PageAhead.new()
		TeamsPage.ahead(fresh, host.party_host.party, Rect2(Vector2.ZERO, Vector2(SCREENS[0])))
		var worst := 0.0
		while fresh.left() > 0:
			var from := Time.get_ticks_usec()
			fresh.step()
			worst = maxf(worst, (Time.get_ticks_usec() - from) / 1000.0)
		return [worst] as Array[float]
	var took := await smallest(measure, STEP_LIMIT_MS)
	check(took[0] > 0.0 and took[0] <= STEP_LIMIT_MS, "the longest share: %.2f ms" % took[0])
	check(goal != null, "the goal stands")


func test_the_sides_page_shows_only_letters_made_ahead() -> void:
	for size in SCREENS:
		await _hosted(4)
		var texts := TeamsPage.ahead_texts(host.party_host.party, Rect2(Vector2.ZERO, Vector2(size)))
		var page := await _teams(size)
		_covered(page, texts, "sides %s" % size)
		unmount()


func test_the_card_shows_only_letters_made_ahead() -> void:
	for size in SCREENS:
		await _hosted(4)
		var area := Rect2(Vector2.ZERO, Vector2(size))
		var texts := CardPage.ahead_texts(host.party_host.party, area)
		var page := CardPage.new()
		page.finger = true
		await _full(page, size)
		page.lay_out(area)
		page.show_host(host)
		await settle()
		_covered(page, texts, "card %s" % size)
		unmount()


func test_the_card_makes_the_results_heads_ahead() -> void:
	await _hosted(4)
	var area := Rect2(Vector2.ZERO, Vector2(SCREENS[0]))
	var page := CardPage.new()
	await _full(page, SCREENS[0])
	page.lay_out(area)
	HeadPicture.forget()
	page.show_host(host)
	for i in 400:
		host.picture(1)
	# Four players, a head each at its own size.
	var before := HeadPicture.painted
	for player in host.party_host.party.players:
		PlayerHeads.for_look(player.look)
	eq(HeadPicture.painted - before, 0, "heads the results would still paint")


func test_the_results_of_two_sides_show_only_letters_made_ahead() -> void:
	for size in SCREENS:
		await _hosted(4)
		var area := Rect2(Vector2.ZERO, Vector2(size))
		var party := host.party_host.party
		var texts := ResultsPage.ahead_texts(party, area, 0.0)
		var result := SideResult.new()
		result.kind = Result.Game.SHAPE_RACE
		result.teams = Result.Teams.SIDES
		result.sides = [PackedInt32Array([1, 3]), PackedInt32Array([2, 4])] as Array[PackedInt32Array]
		result.winner = 1
		result.pieces = 9
		result.placed = PackedInt32Array([7, 9])
		party.last_result = result
		party.gains = {1: 1, 2: 3, 3: 1, 4: 3}
		party.games_played = 1
		party.phase = Party.Phase.RESULTS
		var page := ResultsPage.new()
		await _full(page, size)
		page.lay_out(area, 0.0)
		page.show_host(host)
		await settle()
		_covered(page, texts, "results %s" % size)
		unmount()
