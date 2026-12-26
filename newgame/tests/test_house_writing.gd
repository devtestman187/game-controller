## Where the names and star counts stand on the trophy houses' page: nothing of them covers a prize or a floor's
## stars, another writing or the flat button, and each name stands under its own house, large. Foundations are worked
## out here from house_sizes.gd and the camera, not read from the writing's own places.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Writing := preload("res://scripts/house/house_writing.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The screen, its safe area, then the least name size with up to 4 players and with more players of 10 wide letters.
## 40, 27 and 17 are the end page's name sizes from before the houses. Six or eight names of 10 wide letters (9.5 times
## the text's size) can't stand in two rows under their own houses at those: there the floor is the readability one,
## 2.5% of the height. On a phone two such houses take about 105 px together, and 10 wide letters are 9.5 times the
## size: 12 px.
const SCREENS: Array = [
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080), 40, 27],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800), 27, 20],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419), 17, 12],
]
const PLAYERS: Array[int] = [1, 2, 4, 6, 8]
const LONG := "WWWWWWWWWW"
const EIGHT_REAL: Array[String] = ["Sam", "Mia", "Leo", "Ava", "Max", "Zoe", "Ben", "Christophe"]
## Rounding of places and sizes to whole px.
const SLACK := 1.0


func test_a_name_plate_is_round_with_room_beside_the_text_and_no_wider_than_the_foundation() -> void:
	# Players, then whether the party has not played yet (names alone, stacked over the foundations).
	for case: Array in [[4, true], [4, false], [8, false]]:
		var players: int = case[0]
		var lots := _lots(EIGHT_REAL.slice(0, players), 0 if case[1] else 1)
		for lot in lots:
			lot.unplayed = case[1]
		var town := HouseTown.new()
		await mount(town, SCREENS[0][0])
		await _show(town, SCREENS[0], lots)
		var half := Vector3((Sizes.width(players) + Sizes.BASE_MORE) * 0.5, 0, Sizes.DEEP * 0.5)
		var wide := town.camera.unproject_position(half).x
		wide -= town.camera.unproject_position(half * Vector3(-1, 1, 1)).x
		for i in players:
			var writing := town.writing_of(i)
			var plate := writing.get_node("Plate") as Panel
			var named := writing.get_node("Name") as Label
			var what := "%s, %s" % [lots[i].name, case]
			var round_px := (plate.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_top_left
			eq(round_px, roundi(plate.size.y / 3.0), "%s: corners, a third of %s" % [what, plate.size.y])
			var room := roundi(named.get_theme_font_size("font_size") * 0.2)
			# A name about as wide as its foundation, or wider, keeps only the least room.
			var fits := named.size.x + 2.0 * room <= wide
			if fits:
				check(named.position.x - plate.position.x >= room, "%s: room left, %s in %s" % [what, named, plate])
				check(plate.get_rect().end.x - named.get_rect().end.x >= room, "%s: room right, %s in %s"
					% [what, named.get_rect(), plate.get_rect()])
			var most := wide if fits else named.size.x + room
			check(plate.size.x <= most + SLACK, "%s: %.0f wide, at most %.0f" % [what, plate.size.x, most])
		unmount()


func _lots(names: Array[String], games: int) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in names.size():
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.name = names[i]
		lot.look = PlayerLook.of_color(i)
		lot.points = 99
		lot.here = i != 1
		for game in games:
			lot.entries.append(Entry.of_text("-3"))
		out.append(lot)
	return out


# The page as the board asks for it: the room over the flat button is kept, the houses stand beside it.
func _show(town: HouseTown, screen: Array, lots: Array[ViewLot]) -> void:
	var view := Vector2(screen[0])
	var area: Rect2 = screen[1]
	town.signs.sides = Vector2(area.position.x, view.x - area.end.x)
	town.show_town(lots, 0.0, view.y - Parts.flat_rect(area).position.y)
	await settle()


# The foundation's front as seen: its foot's middle and its height.
func _foundation(town: HouseTown, houses: int, index: int) -> Rect2:
	var at := Layout.places(houses)[index] + Vector3(0, 0, Sizes.DEEP * 0.5)
	var foot := town.camera.unproject_position(at)
	var top := town.camera.unproject_position(at + Vector3(0, Sizes.BASE_HIGH, 0))
	return Rect2(foot.x, top.y, 0, foot.y - top.y)


func _seen(writing: Writing) -> Array[Control]:
	var out: Array[Control] = []
	for part: Control in writing.get_children():
		if part.visible:
			out.append(part)
	return out


func _check_page(town: HouseTown, screen: Array, lots: Array[ViewLot], floor_px: int) -> void:
	var area: Rect2 = screen[1]
	var button := Parts.flat_rect(area)
	var taken: Array[Rect2] = []
	var owner: Array[int] = []
	for i in lots.size():
		var writing := town.writing_of(i)
		if writing == null:
			check(false, "no writing %d" % i)
			return
		var at := "%s, %d players, %d games, writing %d" % [screen[0], lots.size(), lots[i].entries.size(), i]
		var base := _foundation(town, lots.size(), i)
		var name := writing.get_node("Name") as Label
		var px := name.get_theme_font_size("font_size")
		check(px >= floor_px, "%s: the name is %d px, floor %d" % [at, px, floor_px])
		check(name.size.x >= name.get_minimum_size().x, at + ": the name is clipped")
		var said := name.get_global_rect()
		check(said.position.x < base.position.x and said.end.x > base.position.x,
			"%s: not under its house: %s, foot at %.0f" % [at, said, base.position.x])
		for part in _seen(writing):
			var rect := part.get_global_rect()
			var called := "%s %s %s" % [at, part.name, rect]
			check(rect.position.y >= base.position.y - SLACK, "%s over the foundation's top %.0f" % [called, base.position.y])
			check(area.grow(SLACK).encloses(rect), called + " leaves the safe area")
			check(not rect.grow(-0.5).intersects(button), "%s on the button %s" % [called, button])
			for n in taken.size():
				check(owner[n] == i or not rect.grow(-0.5).intersects(taken[n]),
					"%s on writing %d %s" % [called, owner[n], taken[n]])
			taken.append(rect)
			owner.append(i)


func test_long_names_never_cover_a_prize_another_writing_or_the_button() -> void:
	for screen: Array in SCREENS:
		var town := HouseTown.new()
		await mount(town, screen[0])
		for players: int in PLAYERS:
			for games: int in [1, 7]:
				var names: Array[String] = []
				names.resize(players)
				names.fill(LONG)
				var lots := _lots(names, games)
				await _show(town, screen, lots)
				_check_page(town, screen, lots, screen[3] if players > 4 else screen[2])
		unmount()


func test_eight_real_names_are_as_large_as_the_old_pages_name() -> void:
	for screen: Array in SCREENS:
		var town := HouseTown.new()
		await mount(town, screen[0])
		for games: int in [1, 7]:
			var lots := _lots(EIGHT_REAL, games)
			await _show(town, screen, lots)
			_check_page(town, screen, lots, screen[2])
		unmount()


func test_a_short_name_and_its_count_stand_side_by_side_on_the_foundation() -> void:
	var town := HouseTown.new()
	await mount(town, SCREENS[0][0])
	await _show(town, SCREENS[0], _lots(["Mia"] as Array[String], 1))
	var writing := town.writing_of(0)
	var base := _foundation(town, 1, 0)
	var name := (writing.get_node("Name") as Label).get_global_rect()
	var count := (writing.get_node("Count") as Label).get_global_rect()
	check(count.position.x >= name.end.x, "count beside the name: %s %s" % [name, count])
	var plate := (writing.get_node("Plate") as Control).get_global_rect()
	check(plate.position.y >= base.position.y - SLACK and plate.end.y <= base.end.y + SLACK,
		"the plate %s stays on the foundation %.0f to %.0f" % [plate, base.position.y, base.end.y])


func test_a_long_name_stands_below_and_the_count_stays_on_the_foundation() -> void:
	var town := HouseTown.new()
	await mount(town, SCREENS[0][0])
	var names: Array[String] = [LONG, LONG, LONG, LONG]
	await _show(town, SCREENS[0], _lots(names, 7))
	for i in 4:
		var writing := town.writing_of(i)
		var base := _foundation(town, 4, i)
		var name := (writing.get_node("Name") as Label).get_global_rect()
		check(name.position.y >= base.end.y - SLACK, "name %d below the foundation: %s, foot %.0f" % [i, name, base.end.y])
		# Seat 2 is away: the words stand where the count stands.
		var mark := (writing.get_node("Away" if i == 1 else "Count") as Label).get_global_rect()
		var mid := mark.get_center()
		check(mid.y > base.position.y and mid.y < base.end.y, "mark %d on the foundation: %s, %s" % [i, mark, base])
		check(absf(name.get_center().x - base.position.x) < name.size.x * 0.5, "name %d under its house" % i)


# The sizing tries many text sizes; laying the labels out anew for each made the "writing" step too long.
func test_asking_how_large_a_writing_would_be_changes_nothing_on_it() -> void:
	var writing := Writing.new()
	await mount(writing, SCREENS[0][0])
	writing.say(_lots(["Mia"] as Array[String], 1)[0])
	writing.arrange(20, false)
	var labels: Array[Node] = [writing.get_node("Name"), writing.get_node("Count"), writing.get_node("Away")]
	var was := labels.map(func(one: Label) -> Array: return [one.get_theme_font_size("font_size"), one.size])
	var row := writing.row_size(40)
	var mark := writing.mark_size(40)
	eq(labels.map(func(one: Label) -> Array: return [one.get_theme_font_size("font_size"), one.size]), was, "labels")
	# And the answer is what laying it out then takes.
	writing.arrange(40, false)
	eq(row.x, writing.size.x, "a row's width")
	check(mark.x > 0.0 and mark.y >= (writing.get_node("Count") as Label).size.y, "the count's plate %s" % mark)
