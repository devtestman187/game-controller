## The one button of the board, the page after a game and the end is flat and stands in the bottom right corner, so
## that the towers stand beside it and grow into the room; "New party" stays in the top right corner as before.
extends "res://tests/case.gd"

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const EndPage := preload("res://scripts/party/screens/end_page.gd")
const RewardPage := preload("res://scripts/party/screens/reward_page.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const HouseTown := preload("res://scripts/house/house_town.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The screen, its safe area, then the button and "New party", worked out by hand. The button at s = safe height / 1080
## is (440, 129.6) * s, 12 s from the safe area's right edge and 10 s from its foot. "New party" is 20 % of the safe
## width and 11 % of its height (48 at least), 2 % from the right edge and 3 % from the top.
const CASES: Array = [
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080), Rect2(1468, 940.4, 440, 129.6), Rect2(1497.6, 32.4, 384, 118.8)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419), Rect2(718.64, 364.84, 170.7, 50.28),
		Rect2(710.96, 12.57, 166.4, 48)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390), Rect2(680.78, 339.59, 158.89, 46.8), Rect2(658.32, 11.7, 168.8, 48)],
]
## The screens the towers are looked at on: the TV, a tablet, and a phone with 62 left and right and 21 below.
const TOWER_CASES: Array = [
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
]


func _is_at(button: Button, want: Rect2, what: String) -> void:
	var got := button.get_rect()
	check(got.position.distance_to(want.position) < 1.0 and got.size.distance_to(want.size) < 1.0,
		"%s: got %s, want %s" % [what, got, want])
	var need := button.get_minimum_size()
	check(need.x <= want.size.x + 1.0 and need.y <= want.size.y + 1.0,
		"%s: its words need %s of %s" % [what, need, want.size])


func test_the_button_is_flat_in_the_bottom_right_corner() -> void:
	for row: Array in CASES:
		var area: Rect2 = row[1]
		for page: Control in [BoardPage.new(), EndPage.new(), RewardPage.new()]:
			mount(page, row[0])
			page.size = Vector2(row[0])
			page.call("lay_out", area)
			var script: Script = page.get_script()
			var what := "%s %s" % [script.resource_path.get_file(), row[0]]
			if page is BoardPage:
				_is_at((page as BoardPage).next, row[2], what)
			elif page is RewardPage:
				_is_at((page as RewardPage).go_on, row[2], what)
			else:
				_is_at((page as EndPage).again, row[2], what)
				_is_at((page as EndPage).new_party, row[3], what + " New party")
			unmount()


## The words get air: 6 % of the button's width free at each side inside the focus frame, one size for all three.
func test_the_words_in_the_flat_button_have_air() -> void:
	for row: Array in CASES:
		var area: Rect2 = row[1]
		var sizes: Array[int] = []
		for page: Control in [BoardPage.new(), EndPage.new(), RewardPage.new()]:
			mount(page, row[0])
			page.size = Vector2(row[0])
			page.call("lay_out", area)
			var button: Button
			var words := "Next game"
			if page is BoardPage:
				button = (page as BoardPage).next
			elif page is RewardPage:
				button = (page as RewardPage).go_on
				words = "Continue"
			else:
				button = (page as EndPage).again
				words = "Play again"
			var px := button.get_theme_font_size("font_size")
			var wide := button.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var frame := (button.get_theme_stylebox("focus") as StyleBoxFlat).border_width_left
			var air := (button.size.x - wide) * 0.5 - frame
			check(air >= 0.06 * button.size.x, "%s at %s: %.1f px of air, want %.1f" % [words, row[0], air,
				0.06 * button.size.x])
			check(px >= 0.059 * area.size.y, "%s at %s: %d px, under 6 %% of the height" % [words, row[0], px])
			sizes.append(px)
			unmount()
		eq([sizes[0], sizes[1]], [sizes[2], sizes[2]], "one size at %s" % row[0])


func test_the_towers_get_all_above_the_flat_button() -> void:
	var area := Rect2(0, 0, 1920, 1080)
	# 1080 less the button's top edge at 940.4.
	var below := [BoardPage.room_of(area, 1080.0).y, EndPage.room_of(area, 1080.0).y]
	for got: float in below:
		check(absf(got - 139.6) < 0.5, "kept below: got %.1f, want 139.6" % got)


# Lots after `games` games, all 3 stars, the last one double when `ended`; the outer two cheer.
func _lots(players: int, games: int, ended: bool) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in players:
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.name = "Christophe"
		lot.look = PlayerLook.of_color(i)
		lot.cheers = i == 0 or i == players - 1
		lot.champion = ended and i == 0
		for game in games:
			lot.entries.append(Entry.of_text("-3x" if ended and game == games - 1 else "-3"))
		out.append(lot)
	return out


# What is seen of every house, toy and flag: one rect for each mesh under the lots.
func _seen_parts(town: HouseTown) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for node: Node in town.find_children("Lot*", "Node3D", true, false):
		for found: Node in node.find_children("*", "MeshInstance3D", true, false):
			var mesh := found as MeshInstance3D
			if not mesh.is_visible_in_tree() or mesh.mesh == null:
				continue
			var box := mesh.get_aabb()
			var rect := Rect2(town.camera.unproject_position(mesh.global_transform * box.get_endpoint(0)), Vector2.ZERO)
			for i in range(1, 8):
				rect = rect.expand(town.camera.unproject_position(mesh.global_transform * box.get_endpoint(i)))
			out.append(rect)
	return out


# The board before and at the last game and the end page; the page after a game keeps the board's or the end's room.
func _check_towers(town: HouseTown, view: Vector2, area: Rect2, players: int, games: int) -> void:
	var button := Parts.flat_rect(area)
	var corner := Parts.corner_rect(area)
	var rooms := {"board": BoardPage.room_of(area, view.y), "last": BoardPage.room_of(area, view.y),
		"end": EndPage.room_of(area, view.y)}
	for page: String in rooms:
		town.signs.sides = TownGate.sides_of(area, view.x)
		var room: Vector2 = rooms[page]
		var lots := _lots(players, games, page == "end")
		# The board before the last game has two golden floors to come over every house.
		if page == "last":
			for lot in lots:
				lot.pale = 2
				lot.pale_golden = true
		town.show_town(lots, room.x, room.y)
		town.show_pale(2, 1)
		var parts := _seen_parts(town)
		var what := "%s, %s, %d players, %d games" % [view, page, players, games]
		check(parts.size() >= players * 3, "%s: only %d parts" % [what, parts.size()])
		for part in parts:
			# Under or behind the button: anything right of its left edge and lower than its top.
			var under := part.end.x > button.position.x - 0.02 * view.x + 0.5 and part.end.y > button.position.y
			check(not under, "%s: %s by the button %s" % [what, part, button])
			check(not corner.grow(-0.5).intersects(part), "%s: %s under %s" % [what, part, corner])


func test_no_tower_stands_under_or_behind_a_button() -> void:
	for row: Array in TOWER_CASES:
		var view := Vector2(row[0])
		var town := HouseTown.new()
		mount(town, row[0])
		for players in range(1, 9):
			for games: int in [3, 5, 7]:
				_check_towers(town, view, row[1], players, games)
		unmount()
