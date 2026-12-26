## The goal of "Play here": one house under a crown that hangs where 2 stars a floor and one floor more than there are
## games would reach, with a gold line at that height; the crown stays up. Heights are sums by hand: a part is 0.656,
## a floor of 2 stars 4 parts (2.624), foundation and roof 1.846.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const HouseTown := preload("res://scripts/house/house_town.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const NEAR := 0.01
const FRAME_MS := 100
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## Games, and the height the crown hangs at: 1.846 + (games + 1) * 2.624.
const HEIGHTS: Array[Array] = [[3, 12.342], [5, 17.59], [7, 22.838]]
## The most pictures of the engine the town may take to stand.
const STAND_FRAMES := 400

var page: Page


func unmount() -> void:
	super()
	page = null


func _to_goal(games: int, screen: Array = SCREENS[1]) -> void:
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	await _press(page.title, "Play")
	page.host.set_process(false)
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	page.host.party_host.party.length = games
	await _press(page.setup, "Start")
	for i in STAND_FRAMES:
		if page.town.is_standing():
			break
		await tree.process_frame
	check(page.town.is_standing(), "the town stands")


func _press(on: Node, node_name: String) -> void:
	(on.find_child(node_name, true, false) as Button).pressed.emit()
	await settle()


## The picture that brings the goal's time to `ms`.
func _at_ms(ms: int) -> void:
	page.host.party_host.party.goal_ms = ms - FRAME_MS
	page.host.picture(FRAME_MS)
	await settle()


func _crown() -> Node3D:
	return page.town.view.find_child("Crown", true, false) as Node3D


# Where the crown's foot is: it is 3.2 times a toy's.
func _crown_foot() -> float:
	return _crown().position.y + Crown.FOOT * 3.2 * _crown().scale.y


func _line_height() -> float:
	var line := page.town.view.find_child("GoalLine", true, false) as Node3D
	return -1.0 if line == null else line.position.y


func test_the_page_says_to_build_up_to_the_crown_over_one_house() -> void:
	await _to_goal(3)
	eq(page.host.party_host.party.phase, Party.Phase.GOAL, "phase")
	var title := page.find_child("GoalPage", true, false).find_child("Title", true, false) as Label
	eq(title.text, "Build up to the crown!", "the words")
	var view := page.town.view
	eq(view.house_of(0) != null, true, "the player's house")
	eq(view.house_of(1) == null and view.toy_of(1) == null, true, "nothing for computer cars")


func test_the_crown_and_a_gold_line_hang_at_two_stars_a_floor() -> void:
	for row: Array in HEIGHTS:
		await _to_goal(row[0])
		check(absf(_line_height() - row[1]) < NEAR, "%s games: the line is at %s, want %s"
			% [row[0], _line_height(), row[1]])
		check(absf(_crown_foot() - row[1]) < NEAR, "%s games: the crown is at %s, want %s"
			% [row[0], _crown_foot(), row[1]])
		unmount()


func test_the_crown_does_not_sink() -> void:
	await _to_goal(3)
	await _at_ms(3300)
	check(absf(_crown().scale.x - 1.0) < NEAR, "its size: %s" % _crown().scale.x)
	check(absf(_crown_foot() - 12.342) < NEAR, "it stays at %s" % _crown_foot())


## The town is every page's: the next page's lots ask for no height, so line and camera are as before.
func test_the_line_goes_with_the_lots_that_asked_for_it() -> void:
	var town := HouseTown.new()
	await mount(town, Vector2i(1920, 1080))
	town.show_crown(true)
	var lot := ViewLot.new()
	lot.seat = 1
	lot.look = PlayerLook.of_color(0)
	var lots: Array[ViewLot] = [lot]
	town.show_town(lots, 0, 0)
	var before := town.camera.transform
	lot.crown_at = 17.59
	town.show_town(lots, 0, 0)
	eq(town.find_child("GoalLine", true, false) != null, true, "a line")
	eq(town.steps(lots, 0, 0).size(), 0, "steps for what stands")
	lot.crown_at = 0.0
	town.show_town(lots, 0, 0)
	eq(town.find_child("GoalLine", true, false) == null, true, "no line")
	eq(town.camera.transform, before, "the camera as before")


func test_the_crown_and_the_house_are_in_the_picture_under_the_plate() -> void:
	for screen: Array in SCREENS:
		await _to_goal(7, screen)
		var view := page.town.view
		var plate := page.find_child("GoalPage", true, false).find_child("Plate", true, false) as Control
		# The crown's tips are 0.93 of a toy's over its middle, 3.2 times as large.
		var top := view.camera.unproject_position(_crown().global_position + Vector3(0, 0.93 * 3.2, 0))
		check(top.y >= plate.get_global_rect().end.y, "%s: the crown's top is at %s" % [screen[0], top.y])
		var foot := view.camera.unproject_position(Vector3.ZERO)
		check(foot.y <= screen[0].y, "%s: the foundation is at %s" % [screen[0], foot.y])
		unmount()
