## What the big screen's ranking says: the words of a row from a car's times, the flash after the line, and rows that
## are written only when their words or their order change.
extends "res://tests/case.gd"

const Words := preload("res://scripts/race/race_party_times.gd")
const CarTimes := preload("res://scripts/rally/rally_car_times.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const Style := preload("res://scripts/style.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Readability := preload("res://tests/readability.gd")

## The darkest and the usual pixel behind the rows in a rendered picture of loop_b at 1080: a tree's green and the grass.
const BEHIND: Array[Color] = [Color("#345835"), Color("#b1d49c")]
## The plan asks for about 85 percent; dark green on the tree's green needs 90 to reach 4.5 to 1.
const DRAWN := 0.9


# A car that has passed marks, with the given last lap, gap and lap start.
func _car(last_s := CarTimes.NO_TIME, gap_s := CarTimes.NO_TIME, began_s := 0.0, split: Variant = null) -> CarTimes:
	var car := CarTimes.new()
	car.next_mark = 1
	car.last_s = last_s
	car.gap_s = gap_s
	car.lap_began_s = began_s
	if split != null:
		car.has_split = true
		car.split_s = split
	return car


func _said(row: Words.Row) -> Array:
	return [row.text, row.split, row.tone]


func test_a_lap_time_is_minutes_seconds_and_tenths() -> void:
	eq(Words.lap_text(21.43), "0:21.4", "21.43 s")
	# 612.5 tenths round up to 613.
	eq(Words.lap_text(61.25), "1:01.3", "61.25 s")
	# 599.6 tenths round to 600, a whole minute.
	eq(Words.lap_text(59.96), "1:00.0", "59.96 s")
	eq(Words.lap_text(0.0), "0:00.0", "no time run")


func test_a_gap_is_seconds_and_tenths_behind() -> void:
	eq(Words.gap_text(1.24), "+1.2", "1.24 s")
	eq(Words.gap_text(75.06), "+75.1", "75.06 s")
	eq(Words.gap_text(0.0), "+0.0", "level")


func test_a_split_has_its_sign_and_its_tone_from_the_tenths_shown() -> void:
	for case: Array in [[0.31, "+0.3", Words.Tone.SLOWER], [-0.31, "-0.3", Words.Tone.FASTER],
			[0.04, "+0.0", Words.Tone.EQUAL], [-0.04, "+0.0", Words.Tone.EQUAL], [-12.5, "-12.5", Words.Tone.FASTER]]:
		eq([Words.split_text(case[0]), Words.tone_of(case[0])], [case[1], case[2]], "split %s" % case[0])


func test_first_place_shows_its_last_lap_and_nothing_before_it_has_one() -> void:
	var words := Words.new()
	eq(_said(words.row("a", 0, _car())), ["", "", Words.Tone.EQUAL], "first place with no lap")
	# A leader that has just taken the lead still has a gap from the last mark; first place shows its lap.
	eq(words.row("a", 0, _car(21.4, 0.2)).text, "0:21.4", "first place")


func test_the_others_show_their_time_behind_first() -> void:
	var words := Words.new()
	eq(words.row("b", 1, _car(22.0, 1.2)).text, "+1.2", "second")
	# First at the last mark, passed since: level with first.
	eq(words.row("b", 1, _car(22.0)).text, "+0.0", "second, first at its last mark")
	var waiting := CarTimes.new()
	eq(words.row("c", 2, waiting).text, "", "before the start line")


func test_crossing_the_line_shows_lap_and_split_for_three_seconds() -> void:
	var words := Words.new()
	eq(words.tick({"b": _car(CarTimes.NO_TIME, 1.0)}, 0.1), false, "first look")
	var crossed := _car(21.9, 1.0, 43.3, 0.3)
	eq(words.tick({"b": crossed}, 0.1), true, "the crossing")
	eq(_said(words.row("b", 1, crossed)), ["0:21.9", "+0.3", Words.Tone.SLOWER], "at the line")
	for i in 29:
		words.tick({"b": crossed}, 0.1)
	eq(words.row("b", 1, crossed).text, "0:21.9", "2.9 s on")
	eq(words.tick({"b": crossed}, 0.1), true, "3 s on the flash ends")
	eq(_said(words.row("b", 1, crossed)), ["+1.0", "", Words.Tone.EQUAL], "after the flash")
	eq(words.tick({"b": crossed}, 0.1), false, "nothing more")


func test_a_first_lap_has_no_split_and_first_place_flashes_too() -> void:
	var words := Words.new()
	words.tick({"a": _car()}, 0.1)
	var crossed := _car(23.0, CarTimes.NO_TIME, 23.0)
	words.tick({"a": crossed}, 0.1)
	eq(_said(words.row("a", 0, crossed)), ["0:23.0", "", Words.Tone.EQUAL], "first lap")


func test_a_new_race_forgets_the_flash() -> void:
	var words := Words.new()
	words.tick({"b": _car()}, 0.1)
	var crossed := _car(21.9, 1.0, 21.9)
	words.tick({"b": crossed}, 0.1)
	words.start()
	eq(words.row("b", 1, crossed).text, "+1.0", "after start()")


func _session() -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in 4:
		players.append(RacePlayer.new("s%d" % color, color))
	var options := Options.new()
	options.laps = 3
	var session := RaceSession.new(options, 5, players)
	for player in players:
		session.set_away(player.id, true)
	return session


func _hud() -> Hud:
	var hud := Hud.new()
	await mount(hud, Vector2i(1920, 1080))
	hud.lay_out(Rect2(0, 0, 1920, 1080))
	return hud


func test_rows_are_written_only_when_words_or_order_change() -> void:
	var session := _session()
	var hud := await _hud()
	hud.refresh(session, 0.0)
	var first := hud.ranking.writes
	check(first >= 4, "%d writes for the first picture of 4 cars" % first)
	# The count: nothing about the cars changes, however many pictures pass.
	for i in 20:
		hud.refresh(session, 0.1)
	eq(hud.ranking.writes, first, "writes after 20 pictures with nothing new")
	var order := session.places()
	for i in 1800:
		session.run_for(0.1)
		if session.places() != order:
			break
	hud.refresh(session, 1.0)
	check(hud.ranking.writes > first, "no write after the order changed")


func test_a_row_shows_the_lap_the_car_has_just_run() -> void:
	var session := _session()
	var hud := await _hud()
	hud.refresh(session, 0.0)
	for i in 1800:
		session.run_for(0.1)
		hud.refresh(session, 0.1)
		if session.lap_of(session.places()[0]) == 2:
			break
	var row := hud.ranking.rows[0]
	var car := session.times_of(row.car)
	eq(row.car, session.places()[0], "first row's car")
	eq([row.time_label.text, row.split_label.text], [Words.lap_text(car.last_s), ""], "the first lap's row")


func test_the_split_is_dark_red_when_slower_and_dark_green_when_faster() -> void:
	check(Hud.Ranking.SPLIT_INK[Words.Tone.EQUAL] == Style.INK, "equal is not ink")
	var slower: Color = Hud.Ranking.SPLIT_INK[Words.Tone.SLOWER]
	var faster: Color = Hud.Ranking.SPLIT_INK[Words.Tone.FASTER]
	check(slower.r > 2.0 * slower.g and slower.v < 0.7, "slower is %s, not dark red" % slower)
	check(faster.g > 2.0 * faster.r and faster.v < 0.7, "faster is %s, not dark green" % faster)


func _letters(hud: Hud) -> Array[Label]:
	var out: Array[Label] = [hud.ranking.lap]
	for row in hud.ranking.rows:
		out.append_array([row.place_label, row.time_label, row.split_label])
	return out


func _contrast(a: Color, b: Color) -> float:
	var la := Readability._lum(a)
	var lb := Readability._lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func test_the_ranking_and_its_faces_are_drawn_a_little_see_through() -> void:
	var hud := await _hud()
	eq(snappedf(hud.ranking.modulate.a, 0.01), DRAWN, "opacity of the ranking")
	for row in hud.ranking.rows:
		eq([row.modulate.a, row.face.modulate.a], [1.0, 1.0], "a row faded a second time")


func test_every_letter_has_a_soft_light_edge() -> void:
	var hud := await _hud()
	for label in _letters(hud):
		var edge := label.get_theme_color("font_outline_color")
		var wide := label.get_theme_constant("outline_size")
		# 43 px text at 1080: an edge of at least 6 px of outline size shows 3 px round each letter.
		check(wide >= 6 and wide <= 12, "%s: outline size %d, want 6 to 12" % [label.name, wide])
		check(edge.get_luminance() > 0.85 and edge.a < 1.0, "%s: edge %s is not light and soft" % [label.name, edge])


# The edge is what is right round a letter: it lies on the picture, and the ink lies on it, both see-through.
func test_every_ink_reads_on_the_worst_background_behind_it() -> void:
	var hud := await _hud()
	var alpha := hud.ranking.modulate.a
	var label := hud.ranking.rows[0].time_label
	var edge := label.get_theme_color("font_outline_color")
	if label.get_theme_constant("outline_size") <= 0:
		edge.a = 0.0
	edge.a *= alpha
	for behind in BEHIND:
		for ink: Color in [label.get_theme_color("font_color"), Hud.Ranking.SPLIT_INK[Words.Tone.SLOWER],
				Hud.Ranking.SPLIT_INK[Words.Tone.FASTER]]:
			var back := behind.blend(edge)
			var ratio := _contrast(back.blend(Color(ink, alpha)), back)
			check(ratio >= 4.5, "ink #%s over #%s: contrast %.2f, want 4.5" % [ink.to_html(false),
				behind.to_html(false), ratio])
