## The big screen's lobby shows the town in place of a row of players, through the real shell: who joined stands on
## their lot, the page is never empty while the town builds, nothing covers a toy, and nothing of the town is in the
## tree once a game is near.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Colors := preload("res://scripts/player_colors.gd")
const TownState := preload("res://tests/town_state.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")

const TV: Array = [Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)]
const PHONE: Array = [Vector2i(956, 440), Rect2(62, 0, 832, 419)]
## A phone with a wider cut at both sides, which reaches where the outer lots' cards would stand.
const DEEP_CUT: Array = [Vector2i(956, 440), Rect2(160, 0, 636, 419)]
## The least a toy may be of the screen's height with four lots on a TV.
const TOY_LEAST_SHARE := 0.14
## Long enough for the lawn's fade, which takes well under a second.
const FADE_LIMIT_S := 1.0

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


## The shell with its lobby open, under a host that only steps when a test says so.
func _open(screen: Array, names: Array[String] = [], kind := Page.Kind.TV) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_lobby_town.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	await mount(page, screen[0])
	if kind != Page.Kind.TV:
		page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in names.size():
		_join(i + 1, names[i])
	await settle()


func _join(seat: int, called: String) -> void:
	var player := _party().join(seat, seat)
	player.name = called
	page.lobby.refresh()


func _party() -> Party:
	return page.host.party_host.party


# The race's drivers and faces stay kept from one test to the next: a test that counts what is left makes them anew.
func _forget_the_race() -> void:
	DriverMesh.forget()
	Poses.forget()
	HeadPicture.forget()


func _stand() -> void:
	TownState.run(page.town.view)
	await settle()


func _lot(index: int) -> Node3D:
	return page.town.view.get_node_or_null("Built/Lot%d" % index) as Node3D


func _sign(path: String) -> Control:
	var found := page.town.view.signs.get_node_or_null(path) as Control
	return found if found != null and found.visible else null


func _lawn() -> ColorRect:
	return page.lobby.get_node_or_null("Lawn") as ColorRect


func _button(called: String) -> Button:
	return page.lobby.find_child(called, true, false) as Button


func _card() -> Control:
	return page.lobby.find_child("JoinCard", true, false) as Control


# The toy's own vertices as the camera sees them.
func _toy_on_screen(index: int) -> Rect2:
	var camera: Camera3D = page.town.view.camera
	var toy := _lot(index).get_node("Toy") as Node3D
	var out := Rect2()
	var first := true
	for node: Node in toy.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if not part.is_visible_in_tree():
			continue
		for surface in part.mesh.get_surface_count():
			for at: Vector3 in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var seen := camera.unproject_position(part.global_transform * at)
				out = Rect2(seen, Vector2.ZERO) if first else out.expand(seen)
				first = false
	return out


func test_the_lobby_shows_the_town_with_the_players_on_their_lots_in_seat_order() -> void:
	await _open(TV)
	_join(3, "Sam")
	_join(1, "Leo")
	await _stand()
	check(page.lobby.find_child("Row", true, false) == null, "no row of players")
	check(page.town.view.is_inside_tree(), "the town is in the tree")
	# Seats 1 and 3 are taken; the places of 2 and 4 stay empty.
	for i: int in [0, 2]:
		check(_lot(i) != null and _lot(i).has_node("House") and _lot(i).has_node("Toy"), "a house and toy %d" % i)
	for i: int in [1, 3]:
		check(_lot(i) == null and _sign("Writing%d" % i) == null, "place %d is empty" % i)
	var leo := _sign("Writing0")
	var sam := _sign("Writing2")
	if leo == null or sam == null:
		check(false, "no writings")
		return
	eq(leo.get_node("Name").get("text"), "Leo", "seat 1's writing")
	eq(sam.get_node("Name").get("text"), "Sam", "seat 3's writing")
	check(leo.position.x < sam.position.x, "seat 1 stands left of seat 3")


func test_a_ready_player_has_a_check_and_an_away_one_is_said_to_be_away() -> void:
	await _open(TV, ["Leo", "Ava"])
	_party().player(1).ready = true
	_party().set_here(2, false)
	page.lobby.refresh()
	await _stand()
	var leo := _sign("Writing0")
	var ava := _sign("Writing1")
	if leo == null or ava == null:
		check(false, "no writings")
		return
	check((leo.get_node("Tick") as Control).visible, "Leo is ready")
	check(not (ava.get_node("Tick") as Control).visible, "Ava is not")
	check((ava.get_node("Away") as Control).visible, "Ava is away")
	check(not (ava.get_node("Count") as Control).visible, "so no star count")


func test_each_foundation_is_painted_in_its_players_color() -> void:
	await _open(TV, ["Leo", "Ava"])
	_party().player(1).look.color = 5
	_party().player(2).look.color = 2
	page.lobby.refresh()
	await _stand()
	for i in 2:
		if _lot(i) == null:
			check(false, "no house %d" % i)
			return
		var body := _lot(i).get_node("House/Body")
		# The foundation's front is a shade darker than the player's color.
		check(TownState.painted(body, Colors.of([5, 2][i]).darkened(0.12)), "house %d in its color" % i)
		check(not TownState.painted(body, Colors.of([2, 5][i]).darkened(0.12)), "house %d not in the other" % i)


func test_while_the_town_builds_the_words_and_buttons_stand_on_plain_lawn() -> void:
	await _open(TV, ["Leo"])
	var lawn := _lawn()
	if lawn == null:
		check(false, "no lawn")
		return
	check(page.town.view.ahead.left() > 0, "still building")
	check(lawn.is_visible_in_tree() and lawn.modulate.a == 1.0, "plain lawn over the half built town")
	eq(lawn.color, Kit.GRASS, "the lawn's color")
	eq(lawn.size, Vector2(1920, 1080), "the whole screen")
	eq(page.town.view.signs.modulate.a, 0.0, "no sign before the town")
	check(_card().is_visible_in_tree() and _button("Start").is_visible_in_tree(), "words and Start")
	check(_button("Back").is_visible_in_tree(), "Back")


func test_the_town_fades_in_when_it_stands() -> void:
	await _open(TV, ["Leo"])
	await _stand()
	if _lawn() == null:
		check(false, "no lawn")
		return
	await tree.create_timer(FADE_LIMIT_S).timeout
	eq(_lawn().modulate.a, 0.0, "the lawn is gone from over the town")
	eq(page.town.view.signs.modulate.a, 1.0, "the signs are there")


func test_the_paper_is_off_the_town_and_back_on_the_title() -> void:
	await _open(TV, ["Leo"], Page.Kind.BIG)
	var paper := page.get_node("Paper") as ColorRect
	check(not paper.visible, "no paper over the town")
	page.go_back()
	await settle()
	check(paper.visible, "the title's paper")


func test_the_same_party_is_not_built_again() -> void:
	await _open(TV, ["Leo"])
	await _stand()
	var writes: int = page.town.view.signs.writes
	check(writes > 0, "written when the town stood")
	for i in 5:
		page.lobby.refresh()
		page.host.picture(17)
	eq(page.town.view.ahead.left(), 0, "nothing queued")
	eq(page.town.view.signs.writes, writes, "no sign written")


func test_with_four_lots_a_toy_is_large_on_a_tv() -> void:
	# A TV at home has the join number too, which makes the card the taller one.
	HostPage.default_addresses = func() -> PackedStringArray: return PackedStringArray(["192.168.1.103"])
	await _open(TV, ["Leo", "Ava", "Sam", "Mia"])
	page.host.picture(17)
	await _stand()
	var least := INF
	for i in 4:
		if _lot(i) == null or not _lot(i).has_node("Toy"):
			check(false, "no toy %d" % i)
			return
		least = minf(least, _toy_on_screen(i).size.y)
	var share := least / 1080.0
	check(share >= TOY_LEAST_SHARE, "smallest toy %.1f%% of the height" % (share * 100.0))


func test_no_card_or_button_covers_a_toy_or_a_name_card() -> void:
	# With the join number, the taller card.
	HostPage.default_addresses = func() -> PackedStringArray: return PackedStringArray(["192.168.1.103"])
	for screen: Array in [TV, PHONE]:
		await _open(screen, ["WWWWWWWWWW", "Ava", "Sam", "Mia"])
		page.host.picture(17)
		await _stand()
		var covers: Array[Rect2] = [_card().get_global_rect(), _button("Start").get_global_rect(),
			_button("Back").get_global_rect(), _button("Settings").get_global_rect()]
		for i in 4:
			if _lot(i) == null or not _lot(i).has_node("Toy") or _sign("Writing%d" % i) == null:
				check(false, "no toy or writing %d at %s" % [i, screen[0]])
				return
			for part: Rect2 in [_toy_on_screen(i), _sign("Writing%d" % i).get_global_rect()]:
				for cover in covers:
					check(not part.intersects(cover), "lot %d under %s at %s" % [i, cover, screen[0]])
		page.get_parent().remove_child(page)
		page.free()
		unmount()


func test_every_name_card_stays_inside_the_side_safe_area() -> void:
	await _open(DEEP_CUT, ["WWWWWWWWWW", "Ava", "Sam", "WWWWWWWWWW"])
	await _stand()
	var safe: Rect2 = DEEP_CUT[1]
	for i in 4:
		var writing := _sign("Writing%d" % i)
		if writing == null:
			check(false, "no writing %d" % i)
			continue
		var rect := writing.get_global_rect()
		check(rect.position.x >= safe.position.x and rect.end.x <= safe.end.x, "writing %d inside: %s" % [i, rect])


func test_nothing_of_the_town_waits_or_stands_in_the_tree_from_get_ready_on() -> void:
	await _open(TV, ["Leo"])
	var town: Node = page.town
	check(page.town.view.ahead.left() > 0, "still building when Start is pressed")
	_button("Start").pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	page.host.picture(100)
	eq(_party().phase, Party.Phase.CARD, "get ready")
	check(not page.town.view.is_inside_tree(), "out of the tree on the card")
	eq(page.town.view.ahead.left(), 0, "nothing waits on the card")
	for i in 40:
		page.host.picture(100)
	eq(_party().phase, Party.Phase.GAME, "the race")
	check(town.is_inside_tree() and not page.town.view.is_inside_tree(), "out of the tree in the race")
	eq(page.town.view.ahead.left(), 0, "nothing waits in the race")


func test_setup_over_the_lobby_puts_the_town_away_and_back_brings_it() -> void:
	await _open(TV, ["Leo"])
	await _stand()
	_button("Start").pressed.emit()
	await settle()
	check(not page.town.view.is_inside_tree(), "away under setup")
	check((page.get_node("Paper") as ColorRect).visible, "setup has its paper")
	page.go_back()
	await settle()
	check(page.town.view.is_inside_tree(), "back with the lobby")
	check(not (page.get_node("Paper") as ColorRect).visible, "and no paper over it")


func test_the_races_preparing_waits_for_the_town() -> void:
	_forget_the_race()
	await _open(TV, ["Leo"])
	if not page.town.view.is_inside_tree():
		check(false, "no town")
		return
	_long_after_the_join()
	var left := page.ahead.left()
	check(left > 0 and page.town.view.ahead.left() > 0, "both have pieces to do")
	# Pictures by hand: the town's own are not run meanwhile.
	for i in 3:
		page._process(0.0)
	eq(page.ahead.left(), left, "no race piece while the town builds")
	await _stand()
	left = page.ahead.left()
	page._process(0.0)
	eq(page.ahead.left(), left - 1, "one race piece once the town stands")


func test_a_town_put_away_half_built_does_not_hold_up_the_race() -> void:
	_forget_the_race()
	await _open(TV, ["Leo"])
	_button("Start").pressed.emit()
	await settle()
	check(page.setup != null, "setup is up")
	_long_after_the_join()
	var left := page.ahead.left()
	page._process(0.0)
	eq(page.ahead.left(), left - 1, "one race piece under setup")


## The race's pieces wait a moment after a join, which here is long past.
func _long_after_the_join() -> void:
	var now_ms: Array[int] = [Time.get_ticks_msec()]
	page.ahead.clock = func() -> int:
		now_ms[0] += page.ahead.HOLD_MS
		return now_ms[0]


func _toy_height(index: int) -> float:
	return (_lot(index).get_node("Toy") as Node3D).position.y


# Leo stands on the revealed town, then Ava joins and the town is built, with no picture passing: the drop is run by
# hand from here on.
func _ava_joins_a_standing_town() -> void:
	await _open(TV, ["Leo"])
	await _stand()
	_join(2, "Ava")
	TownState.run(page.town.view)
	page.town.drop.set_process(false)


func test_a_newcomer_drops_onto_their_lot_with_one_bounce_and_then_nothing_moves() -> void:
	await _ava_joins_a_standing_town()
	# Leo's toy shows where a toy stands.
	var ground := _toy_height(0)
	check(_toy_height(1) > ground + 1.0, "Ava starts above: %s over %s" % [_toy_height(1), ground])
	var heights: Array[float] = [_toy_height(1)]
	# Short: a second at the very most, in pictures of a fiftieth.
	for i in 50:
		page.town.drop.advance(0.02)
		heights.append(_toy_height(1))
	var rises := 0
	var rising := false
	for i in range(1, heights.size()):
		var up := heights[i] > heights[i - 1] + 0.001
		if up and not rising:
			rises += 1
		rising = up
	eq(rises, 1, "one bounce")
	eq(heights.min(), ground, "never under the ground")
	eq(heights[-1], ground, "stands at the end")
	eq(_toy_height(0), ground, "Leo never moved")
	await settle()
	check(not page.town.drop.is_processing(), "nothing runs after it")


func test_a_toy_does_not_drop_when_the_town_is_first_shown() -> void:
	await _open(TV, ["Leo"])
	_join(2, "Ava")
	TownState.run(page.town.view)
	page.town.drop.set_process(false)
	eq(_toy_height(1), _toy_height(0), "Ava stands")


func test_who_joined_under_another_page_does_not_drop_on_the_way_back() -> void:
	await _open(TV, ["Leo"])
	await _stand()
	_button("Start").pressed.emit()
	await settle()
	_join(2, "Ava")
	page.go_back()
	TownState.run(page.town.view)
	page.town.drop.set_process(false)
	eq(_toy_height(1), _toy_height(0), "Ava stands")


func test_a_town_put_away_mid_drop_leaves_no_toy_hanging() -> void:
	await _ava_joins_a_standing_town()
	page.town.drop.advance(0.1)
	check(_toy_height(1) > _toy_height(0), "in the air")
	page.town.set_shown(false)
	page.town.set_shown(true)
	eq(_toy_height(1), _toy_height(0), "stands")
	check(not page.town.drop.is_processing(), "nothing runs")


func test_a_pause_mid_drop_leaves_no_toy_hanging() -> void:
	for what: int in [Node.NOTIFICATION_PAUSED, Node.NOTIFICATION_APPLICATION_PAUSED]:
		await _ava_joins_a_standing_town()
		check(_toy_height(1) > _toy_height(0), "in the air")
		page.town.propagate_notification(what)
		eq(_toy_height(1), _toy_height(0), "stands after %d" % what)
		page.get_parent().remove_child(page)
		page.free()
		unmount()


func test_a_lot_changed_mid_drop_stands_its_new_toy() -> void:
	await _ava_joins_a_standing_town()
	page.town.drop.advance(0.1)
	_party().player(2).look.color = 5
	page.lobby.refresh()
	TownState.run(page.town.view)
	page.town.drop.advance(0.1)
	eq(_toy_height(1), _toy_height(0), "the new toy stands")


func test_a_look_change_changes_that_toy_alone_with_no_fade_again() -> void:
	await _open(TV, ["Leo", "Ava"])
	await _stand()
	await tree.create_timer(FADE_LIMIT_S).timeout
	var leo := _lot(0)
	var toy := _lot(1).get_node("Toy")
	_party().player(2).look.color = 5
	page.lobby.refresh()
	TownState.run(page.town.view)
	page.town.drop.set_process(false)
	check(_lot(0) == leo, "Leo's lot is not built again")
	check(_lot(1).get_node("Toy") != toy, "Ava's toy is new")
	eq(_toy_height(1), _toy_height(0), "and does not drop")
	eq(_lawn().modulate.a, 0.0, "no lawn again")
	eq(page.town.view.signs.modulate.a, 1.0, "the signs stay")


func test_getting_ready_in_the_shown_lobby_puts_the_check_on_the_card() -> void:
	await _open(TV, ["Leo"])
	await _stand()
	check(not (_sign("Writing0").get_node("Tick") as Control).visible, "not ready yet")
	_party().player(1).ready = true
	page.lobby.refresh()
	await _stand()
	check((_sign("Writing0").get_node("Tick") as Control).visible, "ready")
