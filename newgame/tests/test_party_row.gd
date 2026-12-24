## The row of players: a face in the seat's color, the name and at most one mark, on 4 places in seat order, readable
## above the main button, and written only where something changed.
extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PlayerRow := preload("res://scripts/party/screens/player_row.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")

## Screens and their safe areas (956x440 loses 62 px at both sides and 21 at the bottom).
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## The longest name a player can have: ten of the widest letter.
const LONG_NAME := "WWWWWWWWWW"
## The colors of seats 1 to 4, from the style of the cars.
const SEAT_COLORS: Array[String] = ["#2e86de", "#f08a24", "#8e5cc9", "#1aa59a"]


## A page's paper with the row on it, laid out for this screen: a page's row, or the end page's, with room for crowns.
func _row(size: Vector2i, safe: Rect2, end := false) -> PlayerRow:
	var page := Control.new()
	var paper := Parts.paper()
	paper.size = Vector2(size)
	page.add_child(paper)
	var row := PlayerRow.new(end)
	page.add_child(row)
	await mount(page, size)
	row.lay_out(Parts.end_rect(safe) if end else Parts.players_rect(safe), safe)
	return row


func _player(seat: int, called: String, mark := RowPlayer.Mark.NONE) -> RowPlayer:
	var p := RowPlayer.new(seat, called, mark)
	p.points = 999
	p.gain = 2
	return p


func _players(count: int, mark: RowPlayer.Mark) -> Array[RowPlayer]:
	var out: Array[RowPlayer] = []
	for i in count:
		out.append(_player(i + 1, LONG_NAME, mark))
	return out


## A shown part of a place, or null. part "" is the place itself.
func _part(row: PlayerRow, place: int, part := "") -> Control:
	var path := "Place%d" % place if part == "" else "Place%d/%s" % [place, part]
	var found := row.get_node_or_null(path) as Control
	return found if found != null and found.is_visible_in_tree() else null


func _text(row: PlayerRow, place: int, part: String) -> String:
	var found := _part(row, place, part) as Label
	return "(none)" if found == null else found.text


## The color of the face's ring, at its left side, where no hat lies.
func _ring(row: PlayerRow, place: int) -> String:
	var face := _part(row, place, "Face") as TextureRect
	if face == null:
		return "(none)"
	var image := face.texture.get_image()
	# The race's head: its ring is between 36 and 46 from (64, 76).
	return "#" + image.get_pixel(23, 76).to_html(false)


func _shown_places(row: PlayerRow) -> int:
	var count := 0
	for i in 4:
		count += 0 if _part(row, i) == null else 1
	return count


func test_each_player_has_a_face_in_the_seats_color_and_a_name_in_the_given_order() -> void:
	var row := await _row(Vector2i(844, 390), SCREENS[1][1])
	var names: Array[String] = ["Leo", "Ava", "Sam", "Mia"]
	var players: Array[RowPlayer] = []
	for i in 4:
		players.append(_player(i + 1, names[i]))
	row.show_players(players, false)
	var before := -1.0
	for i in 4:
		eq(_text(row, i, "Name"), names[i], "name %d" % i)
		eq(_ring(row, i), SEAT_COLORS[i], "face %d" % i)
		var x := -2.0 if _part(row, i) == null else _part(row, i).position.x
		check(x > before, "place %d is right of the one before" % i)
		before = x


func test_each_mark_shows_only_its_own_thing() -> void:
	var row := await _row(Vector2i(844, 390), SCREENS[1][1])
	# mark, points text, gain text, drawn mark
	for want: Array in [
		[RowPlayer.Mark.NONE, "(none)", "(none)", false],
		[RowPlayer.Mark.READY, "(none)", "(none)", true],
		[RowPlayer.Mark.POINTS, "999", "(none)", false],
		[RowPlayer.Mark.GAIN, "999", "+2", false],
		# A champion keeps their points under the name, with the crown on their head.
		[RowPlayer.Mark.CROWN, "999", "(none)", true],
	]:
		row.show_players(_players(1, want[0]), false)
		var at := "mark %d" % want[0]
		eq(_text(row, 0, "Points"), want[1], "points, " + at)
		eq(_text(row, 0, "Gain"), want[2], "gain, " + at)
		eq(_part(row, 0, "Mark") != null, want[3], "drawn, " + at)
		if want[3] and _part(row, 0, "Mark") != null:
			eq(_part(row, 0, "Mark").get("mark"), want[0], "which is drawn, " + at)


func test_an_away_players_face_is_grey_and_comes_back() -> void:
	var row := await _row(Vector2i(844, 390), SCREENS[1][1])
	var p := _player(2, "Ava")
	p.away = true
	row.show_players([p] as Array[RowPlayer], false)
	eq(_ring(row, 0), "#a6a6a6", "grey while away")
	p.away = false
	row.show_players([p] as Array[RowPlayer], false)
	eq(_ring(row, 0), SEAT_COLORS[1], "seat 2's color again")


func test_free_places_show_only_in_the_lobby_and_have_no_word() -> void:
	var row := await _row(Vector2i(844, 390), SCREENS[1][1])
	row.show_players(_players(2, RowPlayer.Mark.READY), false)
	eq(_shown_places(row), 2, "places outside the lobby")
	row.show_players(_players(2, RowPlayer.Mark.READY), true)
	eq(_shown_places(row), 4, "places in the lobby")
	for i: int in [2, 3]:
		for part: String in ["Face", "Name", "Points", "Gain", "Mark"]:
			check(_part(row, i, part) == null, "free place %d shows %s" % [i, part])
	eq(Readability.check(row, Vector2(844, 390)).seen, 2, "texts: the two names")


func test_the_places_keep_their_size_and_a_short_row_is_centered() -> void:
	var safe: Rect2 = SCREENS[0][1]
	var row := await _row(SCREENS[0][0], safe)
	row.show_players(_players(4, RowPlayer.Mark.NONE), false)
	var four := Vector2.ZERO if _part(row, 0) == null else _part(row, 0).size
	row.show_players(_players(1, RowPlayer.Mark.NONE), false)
	var one := _part(row, 0)
	if one == null:
		check(false, "no place for one player")
		return
	eq(one.size, four, "same size alone")
	check(absf(one.get_global_rect().get_center().x - safe.get_center().x) < 1.0, "alone in the middle")


func test_the_row_reads_and_fits_above_the_main_button_at_four_screens() -> void:
	for screen: Array in SCREENS:
		var size: Vector2i = screen[0]
		var safe: Rect2 = screen[1]
		for count: int in [1, 4]:
			for mark: RowPlayer.Mark in [RowPlayer.Mark.READY, RowPlayer.Mark.GAIN, RowPlayer.Mark.CROWN]:
				var crowned := mark == RowPlayer.Mark.CROWN
				var row := await _row(size, safe, crowned)
				row.show_players(_players(count, mark), false)
				var at := "%d players, mark %d at %s" % [count, mark, size]
				var r: Dictionary = Readability.check(row.get_parent(), Vector2(size))
				eq(r.faults, [] as Array[String], "readability " + at)
				var texts := 3 if mark == RowPlayer.Mark.GAIN else (2 if crowned else 1)
				eq(r.seen, count * texts, "texts seen " + at)
				_check_boxes(row, safe, count, at)
				unmount()


## The places are inside the safe area, between the corner and the main button, apart from each other; what is in a
## place is inside it and nothing in it overlaps.
func _check_boxes(row: PlayerRow, safe: Rect2, count: int, at: String) -> void:
	var places: Array[Rect2] = []
	for i in count:
		var place := _part(row, i)
		if place == null:
			check(false, "no place %d %s" % [i, at])
			return
		var box := place.get_global_rect()
		check(safe.grow(0.5).encloses(box), "place %d %s outside the safe area %s" % [i, box, at])
		check(box.end.y < Parts.main_rect(safe).position.y, "place %d reaches the main button %s" % [i, at])
		check(box.position.y > Parts.corner_rect(safe).end.y, "place %d reaches the corner button %s" % [i, at])
		for other in places:
			check(not box.intersects(other), "places overlap %s" % at)
		places.append(box)
		var inside: Array[Rect2] = []
		for part: String in ["Face", "Name", "Points", "Gain", "Mark"]:
			var c := _part(row, i, part)
			if c == null:
				continue
			var r := c.get_global_rect()
			check(box.grow(0.5).encloses(r), "%s %s leaves its place %s %s" % [part, r, box, at])
			check(r.has_area(), "%s has no size %s" % [part, at])
			# A crown lies on the head, so it is meant to overlap the face.
			if part == "Mark" and c.get("mark") == RowPlayer.Mark.CROWN:
				continue
			for other in inside:
				check(not r.intersects(other), "%s overlaps %s" % [part, at])
			inside.append(r)


func test_only_what_changed_is_written() -> void:
	var row := await _row(Vector2i(844, 390), SCREENS[1][1])
	var players := _players(4, RowPlayer.Mark.GAIN)
	row.show_players(players, false)
	var full := row.writes
	check(full > 0, "the first values are written")
	row.show_players(_players(4, RowPlayer.Mark.GAIN), false)
	row.lay_out(Parts.players_rect(SCREENS[1][1]), SCREENS[1][1])
	eq(row.writes, full, "the same again")
	# One number changed is one write: seat 3's points.
	players[2].points = 5
	row.show_players(players, false)
	eq(row.writes, full + 1, "one player's points")
	eq(_text(row, 2, "Points"), "5", "the new points")
	players[0].player_name = "Leo"
	row.show_players(players, false)
	eq(row.writes, full + 2, "one player's name")
