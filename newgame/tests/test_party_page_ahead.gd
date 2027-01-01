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
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PartyRally := preload("res://scripts/party/party_rally.gd")
const Options := preload("res://scripts/race/race_options.gd")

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


## The Rally's results have a row for each place and the winner's name at title size, which the two sides' do not.
func test_the_results_of_a_rally_show_only_letters_made_ahead() -> void:
	for size in SCREENS:
		await _hosted(4)
		var area := Rect2(Vector2.ZERO, Vector2(size))
		var party := host.party_host.party
		party.kinds = [RALLY, SHAPE] as Array[int]
		var texts := ResultsPage.ahead_texts(party, area, 0.0)
		var result := Result.new()
		result.kind = Result.Game.RALLY
		result.places = [1, 2, 3, 4] as Array[int]
		party.last_result = result
		party.gains = {1: 4, 2: 3, 3: 2, 4: 1}
		party.games_played = 1
		party.phase = Party.Phase.RESULTS
		# The Rally's results read their cars from the race that was run.
		check(PartyRally.new().start(host.party_host.race, Options.new(), 0, party.players), "a race")
		var page := ResultsPage.new()
		await _full(page, size)
		page.lay_out(area, 0.0)
		page.show_host(host)
		await settle()
		var shown := _shown_texts(page).map(func(text: PageAhead.Text) -> String: return text.words)
		check(shown.has("4th") and shown.has("Abe wins!"), "the places and the winner show: %s" % str(shown))
		_covered(page, texts, "rally results %s" % size)
		unmount()


## Passes pictures until a head is partly painted.
func _until_half_painted() -> void:
	for i in MOST_PICTURES:
		if HeadPicture.half_painted() > 0:
			break
		host.picture(1)
	check(HeadPicture.half_painted() > 0, "a head is half painted")


## A goal left early hands on the head it was painting: the next page needs that very one and only paints the rest.
func test_the_sides_page_finishes_the_head_the_goal_began() -> void:
	await _hosted(4)
	HeadPicture.forget()
	var goal := await _goal(SCREENS[0])
	_until_half_painted()
	# As the party goes on to its sides.
	host.party_host.party.phase = Party.Phase.TEAMS
	# Not unmount(), which takes the host as well.
	goal.queue_free()
	await settle()
	eq(HeadPicture.half_painted(), 1, "half painted once the goal is gone")
	await _teams(SCREENS[0])
	eq(HeadPicture.half_painted(), 0, "half painted once the sides show")


## Before a Rally's card, or as the party ends on the goal, no page comes that shows the large head.
func test_the_goal_leaves_no_half_painted_head_where_no_sides_page_comes() -> void:
	for phase: Party.Phase in [Party.Phase.CARD, Party.Phase.LOBBY]:
		await _hosted(4)
		host.party_host.party.kinds = [RALLY, SHAPE] as Array[int]
		HeadPicture.forget()
		var goal := await _goal(SCREENS[0])
		_until_half_painted()
		host.party_host.party.phase = phase
		goal.queue_free()
		await settle()
		eq(HeadPicture.half_painted(), 0, "half painted, left for phase %d" % phase)
		unmount()


func test_the_card_going_abandons_its_half_painted_heads() -> void:
	# A Shape Race's card: the Rally's would paint the faces for its race first.
	await _hosted(4)
	var page := CardPage.new()
	await _full(page, SCREENS[0])
	page.lay_out(Rect2(Vector2.ZERO, Vector2(SCREENS[0])))
	HeadPicture.forget()
	page.show_host(host)
	_until_half_painted()
	unmount()
	eq(HeadPicture.half_painted(), 0, "half painted once the card is gone")


## The bands painted of the one head half painted, read from the store itself: nothing else tells which they are.
func _bands_painted(look: PlayerLook) -> Array[int]:
	var key := HeadPicture._key(look.ink(), HeadLook.new(look.animal, look.face, look.hat), false, 1)
	var out: Array[int] = []
	var bands: Array[Image] = HeadPicture._jobs[key]._bands
	for i in bands.size():
		if bands[i] != null:
			out.append(i)
	return out


## Reads the head's job (_bands_painted): which band comes first after a drop is what matters.
func test_a_head_dropped_under_a_builder_in_pieces_starts_again_at_its_first_band() -> void:
	var look := PlayerLook.of_seat(2)
	HeadPicture.forget()
	for piece in 3:
		PlayerHeads.paint_piece(look, false, piece)
	eq(_bands_painted(look), [0, 1, 2] as Array[int], "before the drop")
	HeadPicture.abandon(look.ink(), HeadLook.new(look.animal, look.face, look.hat))
	PlayerHeads.paint_piece(look, false, 3)
	eq(_bands_painted(look), [0] as Array[int], "after the drop")


func test_a_piece_finishes_a_head_begun_with_fewer_bands() -> void:
	var look := PlayerLook.of_seat(3)
	var drawn := HeadLook.new(look.animal, look.face, look.hat)
	for asked: int in [PlayerHeads.OWN_PIECES - 1, 3]:
		HeadPicture.forget()
		# Another builder began it in two bands, so the job has three steps and none at place 3 or 5.
		HeadPicture.steps(look.ink(), drawn, false, 1, 2)
		for piece: int in [0, 1, asked, PlayerHeads.OWN_PIECES - 1]:
			PlayerHeads.paint_piece(look, false, piece)
		check(HeadPicture.has(look.ink(), drawn), "painted after piece %d" % asked)
		eq(HeadPicture.half_painted(), 0, "nothing half painted after piece %d" % asked)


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
