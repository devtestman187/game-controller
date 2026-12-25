## The big screen's end of a party is the town, through the real shell: the champions large on the street with their
## crowns, everyone else at home, the title on its own card and the two buttons, and none of the page's card or
## buttons over a champion, a face, a name card or a newest reward.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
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
const AWAY := "#a6a6a6"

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


func _champions() -> Array[int]:
	var out: Array[int] = []
	for i in 4:
		if _built("Champ%d" % i) != null:
			out.append(i)
	return out


func _crowned(path: String) -> bool:
	var at := _built(path)
	var crown: Node3D = null if at == null else at.find_child("Crown", true, false) as Node3D
	return crown != null and crown.visible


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
		if not mesh.is_visible_in_tree() or mesh.name == "Shade":
			continue
		for surface in mesh.mesh.get_surface_count():
			for at: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var seen := camera.unproject_position(mesh.global_transform * at)
				out = Rect2(seen, Vector2.ZERO) if first else out.expand(seen)
				first = false
	return out


func test_one_champion_stands_crowned_on_the_street_and_the_others_at_home() -> void:
	if not await _to_end([2, 7, 3]):
		return
	await _stand()
	# Seat 2, with the most points.
	eq(_words("Title"), "Ava wins the party!", "title")
	check(_named("Row") == null, "no row of players")
	eq(_champions(), [1] as Array[int], "seat 2 alone")
	check(_crowned("Champ1"), "with a crown")
	for i: int in [0, 2]:
		check(_built("Lot%d/Toy" % i) != null and not _crowned("Lot%d" % i), "seat %d at home, no crown" % (i + 1))
	check(not (page.get_node("Paper") as ColorRect).visible, "no paper over the town")


## A party ended before its first game: no title, no champion, and both buttons still there.
func test_a_party_without_points_has_no_champion_on_the_street() -> void:
	if not await _to_end([0, 0, 0]):
		return
	await _stand()
	eq(_words("Title"), "", "title")
	eq(_champions(), [] as Array[int], "nobody on the street")
	for i in 3:
		check(_built("Lot%d/Toy" % i) != null and not _crowned("Lot%d" % i), "seat %d at home, no crown" % (i + 1))
	check(page.ending.again.is_visible_in_tree(), "Play again")
	check(page.ending.new_party.is_visible_in_tree(), "New party")


func test_each_champion_of_a_tie_stands_crowned() -> void:
	if not await _to_end([6, 6, 1, 6]):
		return
	await _stand()
	eq(_words("Title"), "It's a tie!", "title")
	eq(_champions(), [0, 1, 3] as Array[int], "seats 1, 2 and 4")
	for i: int in [0, 1, 3]:
		check(_crowned("Champ%d" % i), "crown on seat %d" % (i + 1))


func test_every_name_card_is_by_seat_with_the_points_under_the_name() -> void:
	if not await _to_end([2, 7, 3]):
		return
	await _stand()
	for i in 3:
		var card := _sign("Card%d" % i)
		if card == null:
			check(false, "no card %d" % i)
			continue
		var called := card.get_node("Name") as Label
		var points := card.get_node("Points") as Label
		eq([called.text, points.text], [NAMES[i], ["2", "7", "3"][i]], "seat %d" % (i + 1))
		check(points.position.y >= called.get_rect().end.y - 0.5, "points under the name %d" % i)


func test_the_champion_wears_the_picked_color_and_hat_and_follows_a_new_pick() -> void:
	if not await _to_end([5, 1]):
		return
	check(Looks.wish(_party().players, _party().player(1), GREEN, "antenna"), "a wish is taken at the end")
	await _picture()
	await _stand()
	var made: Array = _built("Champ0").get_meta("made_from")
	eq(made.slice(0, 3), ["0:%d" % GREEN, "antenna", true], "green with the antenna, here")
	_party().player(1).look.hat = "ears"
	_party().player(1).here = false
	await _picture()
	await _stand()
	made = _built("Champ0").get_meta("made_from")
	eq(made.slice(0, 3), ["0:%d" % GREEN, "ears", false], "the new hat, gray while away")


func test_an_away_players_card_has_a_gray_head_with_their_own_hat() -> void:
	if not await _to_end([5, 1]):
		return
	_party().player(2).look.color = GREEN
	_party().player(2).look.hat = "antenna"
	_party().set_here(2, false)
	await _picture()
	await _stand()
	var card := _sign("Card1")
	if card == null:
		check(false, "no card")
		return
	var face := card.get_node("AwayFace") as TextureRect
	check(face.visible and face.texture == Face.paint(Color(AWAY), "antenna"), "gray, with the antenna")
	check((card.get_node("AwayWords") as Control).visible, "said to be away")
	_party().player(2).look.hat = "ears"
	await _picture()
	await _stand()
	check(face.texture == Face.paint(Color(AWAY), "ears"), "the new hat")
	eq((card.get_theme_stylebox("panel") as StyleBoxFlat).border_color, Color(GREEN_INK), "their color's edge")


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


func test_no_card_or_button_covers_a_champion_a_face_a_name_card_or_a_newest_reward() -> void:
	for screen: Array in [TV, SMALL, PHONE, TABLET]:
		for points: Array[int] in [[999, 1, 1, 1] as Array[int], [999, 999, 1, 1] as Array[int]]:
			if await _to_end(points, screen):
				await _check_clear(points, screen)
			page.get_parent().remove_child(page)
			page.free()
			unmount()


func _check_clear(points: Array[int], screen: Array) -> void:
	for i in points.size():
		_party().player(i + 1).rewards = [Reward.new(Message.REWARD_CUP), Reward.new(Message.REWARD_CAR)]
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
		var name_card := _sign("Card%d" % i)
		if name_card == null:
			check(false, "no name card %d at %s" % [i, at])
			return
		parts["name card %d" % i] = name_card.get_global_rect()
		parts["newest reward %d" % i] = _on_screen(_built("Lot%d/Reward0" % i))
		var champion := _built("Champ%d" % i)
		parts["toy %d" % i] = _on_screen(champion if champion != null else _built("Lot%d/Toy" % i))
	eq(_champions().size(), points.count(999), "champions at " + at)
	for part: String in parts:
		check(parts[part].has_area(), "%s is seen at %s" % [part, at])
		for cover in covers:
			check(not parts[part].intersects(cover), "%s %s under %s at %s" % [part, parts[part], cover, at])
	eq(Readability.check(page, Vector2(screen[0])).faults, [] as Array[String], "readable at " + at)


## With two champions, the two players at home keep their cards by their own lot, level with each other.
func test_the_cards_of_those_at_home_are_level_and_by_their_own_lot() -> void:
	for screen: Array in [TV, SMALL]:
		if await _to_end([12, 12, 5, 6], screen):
			await _check_level(screen)
		page.get_parent().remove_child(page)
		page.free()
		unmount()


func _check_level(screen: Array) -> void:
	for i in 4:
		_party().player(i + 1).name = ["Leo", "Ava", "Maximilian", "Mia"][i]
		_party().player(i + 1).rewards = [Reward.new(Message.REWARD_CUP), Reward.new(Message.REWARD_CAR)]
	await _picture()
	await _stand()
	var cards: Array[Rect2] = []
	for i in 4:
		var card := _sign("Card%d" % i)
		if card == null:
			check(false, "no card %d at %s" % [i, screen[0]])
			return
		cards.append(card.get_global_rect())
	check(absf(cards[2].position.y - cards[3].position.y) <= 1.0, "level at %s: %s %s" % [screen[0], cards[2], cards[3]])
	for i: int in [2, 3]:
		var toy := _on_screen(_built("Lot%d/Toy" % i))
		check(absf(cards[i].get_center().x - toy.get_center().x) <= cards[i].size.x,
			"card %d by its lot at %s: %s %s" % [i, screen[0], cards[i], toy])
		for other in 4:
			var champion := _built("Champ%d" % other)
			var at := "card %d at %s: %s" % [i, screen[0], cards[i]]
			if champion != null:
				check(not cards[i].intersects(_on_screen(champion)), "champion %d under %s" % [other, at])
			else:
				# The head: the upper half of a standing toy.
				var head := _on_screen(_built("Lot%d/Toy" % other))
				head.size.y *= 0.5
				check(not cards[i].intersects(head), "face %d under %s" % [other, at])
			check(not cards[i].intersects(_on_screen(_built("Lot%d/Reward0" % other))), "reward %d under %s" % [other, at])
			check(other == i or not cards[i].intersects(cards[other]), "card %d under %s" % [other, at])


func test_a_name_on_a_card_is_no_smaller_than_the_old_pages_name() -> void:
	var screens: Array = [TV, SMALL, PHONE, TABLET]
	for n in screens.size():
		if await _to_end([999, 999, 999, 999], screens[n]):
			await _stand()
			for i in 4:
				var card := _sign("Card%d" % i)
				var px := 0 if card == null else (card.get_node("Name") as Label).get_theme_font_size("font_size")
				check(px >= NAME_FLOOR_PX[n], "name %d is %d px at %s, floor %d" % [i, px, screens[n][0], NAME_FLOOR_PX[n]])
		page.get_parent().remove_child(page)
		page.free()
		unmount()
