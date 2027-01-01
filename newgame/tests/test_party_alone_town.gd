## "Play here" has a lobby in the town: the picking page, then one's own toy on its lot among the free ones, then setup.
## The town is built while one still picks, the page is never empty, and nothing of the town is in the tree once a game
## is near. Every press is a real one, with the mouse.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const TownState := preload("res://tests/town_state.gd")

## A small phone, and a large one with its notch: the screen, then its safe area.
const SMALL: Array = [Vector2i(844, 390), Rect2(0, 0, 844, 390)]
const NOTCHED: Array = [Vector2i(956, 440), Rect2(62, 0, 832, 419)]
## A color the first seat does not start with, so that the pick is a change.
const PICK_COLOR := 6
const FRAME_MS := 100
## The card before a game is well past after this many pictures.
const CARD_PICTURES := 40

var page: Page


func unmount() -> void:
	super()
	page = null


## The shell as a phone's title, "Play" pressed: the picking page, with a host that steps only when a test says so.
func _play(screen: Array = SMALL) -> bool:
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	await _tap("Play")
	check(page.host != null, "a party")
	if page.host == null:
		return false
	page.host.set_process(false)
	return true


## The node of this name that can be seen, or null.
func _seen(node_name: String) -> Control:
	for node: Node in page.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _tap(node_name: String) -> void:
	var control := _seen(node_name)
	check(control != null, node_name + " shows")
	if control == null:
		return
	var at := control.get_global_rect().get_center()
	past_fresh(page)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		page.get_viewport().push_input(event)
	await settle()


func _back() -> void:
	past_fresh(page)
	check(not page.swallows_back(), "Back counts after the wait")
	check(page.go_back(), "Back is used")
	await settle()


func _party() -> Party:
	return page.host.party_host.party


## Runs what is left of the town's building. False, and a failed check, where there is no town.
func _stand() -> bool:
	check(page.town != null, "a town")
	if page.town == null:
		return false
	TownState.run(page.town.view)
	await settle()
	return true


## Whether the town is on the screen: in the tree, and not where it is built unseen.
func _town_on_screen() -> bool:
	return page.town != null and page.town.view.get_parent() == page.town


func _lot(index: int) -> Node3D:
	return page.town.view.get_node_or_null("Built/Lot%d" % index) as Node3D


func _sign(path: String) -> Control:
	var found := page.town.view.signs.get_node_or_null(path) as Control
	return found if found != null and found.visible else null


func _lobby_shows() -> bool:
	return page.lobby != null and page.lobby.is_visible_in_tree()


# The toy's own vertices as the camera sees them.
func _toy_on_screen(index: int) -> Rect2:
	var out := Rect2()
	var first := true
	for node: Node in _lot(index).get_node("Toy").find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if not part.is_visible_in_tree():
			continue
		for surface in part.mesh.get_surface_count():
			for at: Vector3 in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var seen := page.town.view.camera.unproject_position(part.global_transform * at)
				out = Rect2(seen, Vector2.ZERO) if first else out.expand(seen)
				first = false
	return out


func test_the_town_is_built_unseen_while_one_still_picks() -> void:
	if not await _play():
		return
	check(_seen("TabColor") != null and not _lobby_shows(), "the picking page first")
	check(page.town != null and page.town.view.is_inside_tree(), "the town is somewhere it can be built")
	check(not _town_on_screen(), "but not on the screen")
	if page.town == null:
		return
	var away := page.town.view.get_parent() as SubViewport
	eq(away.render_target_update_mode if away != null else -1, SubViewport.UPDATE_DISABLED, "never drawn")
	check(await _stand() and page.town.is_standing(), "it can stand before Done")
	await _tap("Done")
	check(_town_on_screen() and page.town.is_standing(), "standing when the lobby comes")
	eq((page.lobby.get_node("Lawn") as ColorRect).modulate.a, 0.0, "no lawn over it")


func test_done_brings_the_lobby_town_with_ones_own_house_and_three_empty_places() -> void:
	if not await _play():
		return
	await _tap("Done")
	check(_lobby_shows() and page.setup == null, "the lobby, not setup")
	if not _lobby_shows() or not await _stand():
		return
	check(_town_on_screen(), "the town behind it")
	check(not (page.get_node("Paper") as ColorRect).visible, "no paper over the town")
	# The first place is the player's; the other three stay empty and quiet.
	check(_lot(0) != null and _lot(0).has_node("House") and _lot(0).has_node("Toy"), "Mia's house with the toy")
	for i in range(1, 4):
		check(_lot(i) == null and _sign("Writing%d" % i) == null, "place %d is empty" % i)
	var writing := _sign("Writing0")
	eq(writing.get_node("Name").get("text") if writing != null else "", "Mia", "the name on the house")
	check(_seen("JoinCard") == null, "nothing about joining: no phone can")
	for node_name: String in ["Start", "Back", "MyHead"]:
		check(_seen(node_name) != null, node_name)


## Every picture asks the lobby; only one that changes something makes a list of lots.
func test_a_still_lobby_for_one_makes_no_list_of_lots() -> void:
	if not await _play():
		return
	await _tap("Done")
	if not await _stand():
		return
	page.host.picture(FRAME_MS)
	var made := page.lobby.lot_lists
	for i in 5:
		page.host.picture(FRAME_MS)
	eq(page.lobby.lot_lists, made, "five still pictures")
	_party().players[0].name = "Ava"
	page.host.picture(FRAME_MS)
	page.host.picture(FRAME_MS)
	eq(page.lobby.lot_lists, made + 1, "a name")


func test_the_lobby_is_never_empty_while_the_town_builds() -> void:
	if not await _play():
		return
	await _tap("Done")
	if not _lobby_shows() or page.town == null:
		check(false, "no lobby with a town")
		return
	check(page.town.view.ahead.left() > 0, "still building")
	var lawn := page.lobby.get_node("Lawn") as ColorRect
	check(lawn.is_visible_in_tree() and lawn.modulate.a == 1.0, "plain lawn")
	check(_seen("Start") != null and _seen("Back") != null and _seen("MyHead") != null, "its buttons")


func test_no_button_covers_the_toy_or_its_name_card() -> void:
	for screen: Array in [SMALL, NOTCHED]:
		if not await _play(screen):
			return
		await _tap("Done")
		if not _lobby_shows() or not await _stand():
			check(false, "no lobby at %s" % [screen[0]])
			return
		var safe: Rect2 = screen[1]
		var card := _sign("Writing0")
		check(card != null and safe.encloses(card.get_global_rect()), "the card inside %s" % [screen[0]])
		for node_name: String in ["Start", "Back", "MyHead"]:
			var button := _seen(node_name)
			check(button != null and safe.encloses(button.get_global_rect()), node_name + " inside")
			if button == null or card == null:
				continue
			for part: Rect2 in [_toy_on_screen(0), card.get_global_rect()]:
				check(not part.intersects(button.get_global_rect()), "%s over the lot at %s" % [node_name, screen[0]])
		unmount()


func test_ones_own_toy_in_the_lobby_opens_picking_and_the_lot_follows() -> void:
	if not await _play():
		return
	await _tap("Done")
	if not await _stand():
		return
	await _tap("MyHead")
	check(_seen("TabColor") != null and not _lobby_shows(), "the picking page")
	check(not _town_on_screen(), "the town is put away under it")
	await _tap("TabColor")
	await _tap("Color%d" % PICK_COLOR)
	check(page.town.view.ahead.left() > 0, "the change is built under the picking page")
	await _stand()
	check(page.town.is_standing(), "and stands before Done")
	await _tap("Done")
	check(_lobby_shows() and page.setup == null and _town_on_screen(), "the lobby again")
	var writing := _sign("Writing0")
	if writing == null:
		check(false, "no writing on the house")
		return
	var plate := (writing.get_node("Plate") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	# The plate is the picked color made darker, so that white letters read on it.
	var picked := preload("res://scripts/player_colors.gd").of(PICK_COLOR)
	eq(plate.bg_color, picked.darkened(0.6), "in the picked color")
	eq(str(page.get_viewport().gui_get_focus_owner().name), "MyHead", "the focus is back on the toy")


func test_start_is_setup_and_back_goes_lobby_then_title() -> void:
	if not await _play():
		return
	await _tap("Done")
	await _tap("Start")
	check(page.setup != null and not _lobby_shows(), "setup")
	check(page.town != null and not page.town.view.is_inside_tree(), "the town is put away under setup")
	await _tap("Back")
	check(page.setup == null and _lobby_shows() and _town_on_screen(), "setup's Back is the lobby")
	await _back()
	check(page.host == null and page.title.is_visible_in_tree(), "the lobby's Back is the title")


## Setup's Start with the party's games in this order, to the card. False without setup.
func _start(game: Result.Game) -> bool:
	await _tap("Start")
	if page.setup == null:
		check(false, "no setup")
		return false
	var kinds: Array[int] = [game]
	_party().offered = kinds
	await _tap("Start")
	await _go_past_goal()
	eq(_party().phase, Party.Phase.CARD, "get ready")
	return _party().phase == Party.Phase.CARD


func _go_past_goal() -> void:
	past_goal(_party())
	page.host.picture(FRAME_MS)
	await settle()


func _check_town_gone(where: String) -> void:
	check(page.town != null and not page.town.view.is_inside_tree(), "the town is out of the tree " + where)
	eq(page.town.view.ahead.left() if page.town != null else -1, 0, "nothing of it waits " + where)


func test_the_town_is_put_away_in_get_ready_and_in_both_games() -> void:
	for game: Result.Game in [Result.Game.RALLY, Result.Game.SHAPE_RACE]:
		if not await _play():
			return
		await _tap("Done")
		if not await _start(game):
			return
		_check_town_gone("on the card")
		for i in CARD_PICTURES:
			page.host.picture(FRAME_MS)
		await settle()
		eq(_party().phase, Party.Phase.GAME, "the game")
		check((page.rally if game == Result.Game.RALLY else page.shape) != null, "on the screen")
		_check_town_gone("in game %d, its countdown included" % game)
		unmount()


## Picking again from setup builds the change unseen; Start may come before that is done.
func test_a_town_still_building_unseen_is_put_away_by_start() -> void:
	if not await _play():
		return
	await _tap("Done")
	await _tap("Start")
	await _tap("MyHead")
	await _tap("TabColor")
	await _tap("Color%d" % PICK_COLOR)
	await _tap("Done")
	check(page.setup != null and page.setup.is_visible_in_tree(), "setup again")
	check(page.town != null and page.town.view.ahead.left() > 0, "still building unseen")
	var rally: Array[int] = [Result.Game.RALLY]
	_party().offered = rally
	await _tap("Start")
	await _go_past_goal()
	eq(_party().phase, Party.Phase.CARD, "get ready")
	_check_town_gone("on the card")


func test_a_new_party_is_the_lobby_town_again() -> void:
	if not await _play():
		return
	await _tap("Done")
	if not await _start(Result.Game.RALLY):
		return
	page.host.party_host.party.phase = Party.Phase.END
	page.host.picture(FRAME_MS)
	await settle()
	await _tap("NewParty")
	check(_lobby_shows() and page.setup == null and page.ending == null, "New party is the lobby")
	check(_town_on_screen(), "with the town")
