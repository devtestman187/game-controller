## The big screen's end of a party is the town, through the real shell: everyone's trophy house with their toy on it and
## their name and points on its foundation, the title on its own card and the two buttons, and none of the page's card
## or buttons over a house, a toy or a writing.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const TownState := preload("res://tests/town_state.gd")

const TV: Array = [Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)]
const SMALL: Array = [Vector2i(844, 390), Rect2(0, 0, 844, 390)]
const PHONE: Array = [Vector2i(956, 440), Rect2(62, 0, 832, 419)]
const TABLET: Array = [Vector2i(1280, 800), Rect2(0, 0, 1280, 800)]
## The size a name had on the end page before the town, at TV, SMALL, PHONE, TABLET: it stays the floor.
const NAME_FLOOR_PX: Array[int] = [40, 17, 17, 27]
const FRAME_MS := 100
## Longer than the lawn's fade.
const FADE_LIMIT_S := 1.0
const NAMES: Array[String] = ["WWWWWWWWWW", "Ava", "Sam", "Mia"]
## Color 7 of the eight, picked with a hat that is not its own (the bow).
const GREEN := 7
const GREEN_INK := "#2a8448"
## A long party's games, so that a house is as tall as it gets.
const MANY_GAMES := 8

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


## A party that is over, `points` by seat. The town is not run: it builds as the pictures pass.
func _to_end(points: Array[int], screen: Array = TV) -> bool:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_end_town.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = screen[1]
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in points.size():
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = NAMES[i]
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().skip()
	await _picture()
	for i in points.size():
		_party().player(i + 1).points = points[i]
	_party().end_party()
	await _picture()
	check(page.ending != null, "an end page is there")
	return page.ending != null


func _party() -> Party:
	return page.host.party_host.party


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


func _stand() -> void:
	TownState.run(page.town.view)
	await settle()


func _built(path: String) -> Node3D:
	return page.town.view.get_node_or_null("Built/" + path) as Node3D


func _sign(path: String) -> Control:
	var found := page.town.view.signs.get_node_or_null(path) as Control
	return found if found != null and found.visible else null


func _named(called: String) -> Control:
	return page.ending.find_child(called, true, false) as Control


func _words(called: String) -> String:
	var label := _named(called) as Label
	return "" if label == null or not label.is_visible_in_tree() else label.text


func _house_and_toy(seat_index: int) -> bool:
	return _built("Lot%d/House" % seat_index) != null and _built("Lot%d/Toy" % seat_index) != null


# What a part of the town takes on the screen, as the camera sees its vertices.
func _on_screen(part: Node3D) -> Rect2:
	var camera: Camera3D = page.town.view.camera
	var meshes: Array[Node] = part.find_children("*", "MeshInstance3D", true, false)
	if part is MeshInstance3D:
		meshes.append(part)
	var out := Rect2()
	var first := true
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		# The painted shade on the ground is not the toy.
		if not mesh.is_visible_in_tree() or mesh.name == "Shade" or mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			for at: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var seen := camera.unproject_position(mesh.global_transform * at)
				out = Rect2(seen, Vector2.ZERO) if first else out.expand(seen)
				first = false
	return out


## Every seat has `games` games of 3 stars, so its house has that many floors.
func _give_houses(seats: int, games: int) -> void:
	for i in seats:
		var player := _party().player(i + 1)
		player.entries.clear()
		for game in games:
			player.entries.append(Entry.of("", 3))


func test_the_winner_is_named_over_everyones_house() -> void:
	if not await _to_end([2, 7, 3]):
		return
	await _stand()
	# Seat 2, with the most points.
	eq(_words("Title"), "Ava wins the party!", "title")
	check(_named("Row") == null, "no row of players")
	for i in 3:
		check(_house_and_toy(i), "seat %d has a house with the toy" % (i + 1))
	check(not (page.get_node("Paper") as ColorRect).visible, "no paper over the town")


## A party ended before its first game: no title, every house, and both buttons still there.
func test_a_party_without_points_has_no_title() -> void:
	if not await _to_end([0, 0, 0]):
		return
	await _stand()
	eq(_words("Title"), "", "title")
	for i in 3:
		check(_house_and_toy(i), "seat %d has a house with the toy" % (i + 1))
	check(page.ending.again.is_visible_in_tree(), "Play again")
	check(page.ending.new_party.is_visible_in_tree(), "New party")


func test_a_tie_is_said_so() -> void:
	if not await _to_end([6, 6, 1, 6]):
		return
	await _stand()
	eq(_words("Title"), "It's a tie!", "title")
	for i in 4:
		check(_house_and_toy(i), "seat %d has a house with the toy" % (i + 1))


func test_every_writing_is_by_seat_with_the_name_and_the_points() -> void:
	if not await _to_end([2, 7, 3]):
		return
	await _stand()
	for i in 3:
		var writing := _sign("Writing%d" % i)
		if writing == null:
			check(false, "no writing %d" % i)
			continue
		var called := writing.get_node("Name") as Label
		var count := writing.get_node("Count") as Label
		eq([called.text, count.text], [NAMES[i], ["2", "7", "3"][i]], "seat %d" % (i + 1))
		check((writing.get_node("Star") as Control).visible, "a gold star by the count %d" % i)


func test_a_toy_wears_the_picked_color_and_hat_and_follows_a_new_pick() -> void:
	if not await _to_end([5, 1]):
		return
	check(Looks.wish(_party().players, _party().player(1), GREEN, "antenna"), "a wish is taken at the end")
	await _picture()
	await _stand()
	var made: Array = _built("Lot0").get_meta("toy_for")
	eq(made.slice(0, 3), ["0:%d" % GREEN, "antenna", true], "green with the antenna, here")
	_party().player(1).look.hat = "ears"
	_party().player(1).here = false
	await _picture()
	await _stand()
	made = _built("Lot0").get_meta("toy_for")
	eq(made.slice(0, 3), ["0:%d" % GREEN, "ears", false], "the new hat, gray while away")


func test_an_away_player_is_said_to_be_away_on_their_house() -> void:
	if not await _to_end([5, 1]):
		return
	_party().player(2).look.color = GREEN
	_party().set_here(2, false)
	await _picture()
	await _stand()
	var writing := _sign("Writing1")
	if writing == null:
		check(false, "no writing")
		return
	var away := writing.get_node("Away") as Label
	check(away.visible and away.text.contains("away"), "said to be away: %s" % away.text)
	check(not (writing.get_node("Count") as Control).visible, "no count while away")
	var made: Array = _built("Lot1").get_meta("toy_for")
	eq(made[2], false, "the toy is gray")
	var plate := (writing.get_node("Plate") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	check(absf(plate.bg_color.h - Color(GREEN_INK).h) < 0.01, "their color's plate")


func test_while_the_town_builds_the_title_and_buttons_stand_on_plain_lawn() -> void:
	if not await _to_end([5, 1]):
		return
	var lawn := _named("Lawn") as ColorRect
	if lawn == null:
		check(false, "no lawn")
		return
	check(page.town.view.ahead.left() > 0, "still building")
	check(lawn.is_visible_in_tree() and lawn.modulate.a == 1.0, "plain lawn over the half built town")
	eq(lawn.color, Kit.GRASS, "the lawn's color")
	eq(page.town.view.signs.modulate.a, 0.0, "no sign before the town")
	eq(_words("Title"), "WWWWWWWWWW wins the party!", "the title is there")
	check(page.ending.again.is_visible_in_tree() and page.ending.new_party.is_visible_in_tree(), "both buttons")
	await _stand()
	await tree.create_timer(FADE_LIMIT_S).timeout
	eq([lawn.modulate.a, page.town.view.signs.modulate.a], [0.0, 1.0], "the town fades in")


func test_leaving_the_end_puts_the_town_away_and_new_party_brings_it_to_the_lobby() -> void:
	if not await _to_end([5, 1]):
		return
	await _stand()
	page.ending.visible = false
	check(not page.town.view.is_inside_tree(), "away with the page hidden")
	page.ending.visible = true
	await settle()
	check(page.town.view.is_inside_tree(), "back")


func test_no_card_or_button_covers_a_house_a_toy_or_a_writing() -> void:
	for screen: Array in [TV, SMALL, PHONE, TABLET]:
		for points: Array[int] in [[999, 1, 1, 1] as Array[int], [999, 999, 1, 1] as Array[int]]:
			if await _to_end(points, screen):
				await _check_clear(points, screen)
			page.get_parent().remove_child(page)
			page.free()
			unmount()


func _check_clear(points: Array[int], screen: Array) -> void:
	_give_houses(points.size(), MANY_GAMES)
	await _picture()
	await _stand()
	await tree.create_timer(FADE_LIMIT_S).timeout
	var at := "%s with %s" % [screen[0], points]
	var card := _named("TitleCard")
	if card == null:
		check(false, "no card at " + at)
		return
	var covers: Array[Rect2] = [card.get_global_rect(), page.ending.again.get_global_rect(),
		page.ending.new_party.get_global_rect()]
	check(not covers[0].intersects(covers[2]), "title card %s under New party %s at %s" % [covers[0], covers[2], at])
	var parts: Dictionary[String, Rect2] = {}
	for i in points.size():
		var writing := _sign("Writing%d" % i)
		if writing == null or not _house_and_toy(i):
			check(false, "no house or writing %d at %s" % [i, at])
			return
		parts["writing %d" % i] = writing.get_global_rect()
		parts["house %d" % i] = _on_screen(_built("Lot%d/House" % i))
		parts["toy %d" % i] = _on_screen(_built("Lot%d/Toy" % i))
	for part: String in parts:
		check(parts[part].has_area(), "%s is seen at %s" % [part, at])
		for cover in covers:
			check(not parts[part].intersects(cover), "%s %s under %s at %s" % [part, parts[part], cover, at])
	eq(Readability.check(page, Vector2(screen[0])).faults, [] as Array[String], "readable at " + at)


## The writings stand level, or every other one higher where names are too close, each by its own house and none over
## a toy, a newest floor or another writing.
func test_the_writings_are_level_in_pairs_and_by_their_own_house() -> void:
	for screen: Array in [TV, SMALL]:
		if await _to_end([12, 12, 5, 6], screen):
			await _check_level(screen)
		page.get_parent().remove_child(page)
		page.free()
		unmount()


func _check_level(screen: Array) -> void:
	for i in 4:
		_party().player(i + 1).name = ["Leo", "Ava", "Maximilian", "Mia"][i]
	_give_houses(4, 2)
	await _picture()
	await _stand()
	var rects: Array[Rect2] = []
	for i in 4:
		var writing := _sign("Writing%d" % i)
		if writing == null:
			check(false, "no writing %d at %s" % [i, screen[0]])
			return
		rects.append(writing.get_global_rect())
	for i in 2:
		check(absf(rects[i].end.y - rects[i + 2].end.y) <= 1.0,
			"%d and %d level at %s: %s %s" % [i, i + 2, screen[0], rects[i], rects[i + 2]])
	for i in 4:
		var toy := _on_screen(_built("Lot%d/Toy" % i))
		var at := "writing %d at %s: %s" % [i, screen[0], rects[i]]
		check(absf(rects[i].get_center().x - toy.get_center().x) <= rects[i].size.x, "by its house, %s, %s" % [at, toy])
		for other in 4:
			check(not rects[i].intersects(_on_screen(_built("Lot%d/Toy" % other))), "toy %d under %s" % [other, at])
			check(not rects[i].intersects(_on_screen(_built("Lot%d/House/Newest" % other))),
				"newest floor %d under %s" % [other, at])
			check(other == i or not rects[i].intersects(rects[other]), "writing %d under %s" % [other, at])


func test_a_name_on_a_house_is_no_smaller_than_the_old_pages_name() -> void:
	var screens: Array = [TV, SMALL, PHONE, TABLET]
	for n in screens.size():
		if await _to_end([999, 999, 999, 999], screens[n]):
			await _stand()
			for i in 4:
				var writing := _sign("Writing%d" % i)
				var px := 0 if writing == null else (writing.get_node("Name") as Label).get_theme_font_size("font_size")
				check(px >= NAME_FLOOR_PX[n], "name %d is %d px at %s, floor %d" % [i, px, screens[n][0], NAME_FLOOR_PX[n]])
		page.get_parent().remove_child(page)
		page.free()
		unmount()
