## The sky's crown meets no toy, roof flag, pale floor or card, whatever the towers' heights, on the board.
extends "res://tests/sky_crown_case.gd"

## A flag's cloth waves this far, in town units, and the gold keeps this much air from it, in px of a 1080 high picture.
const FLAG_WAVE := 0.13
const AIR_PX := 3.0
## With an odd count the crown hangs in the gap beside the middle toy, and full towers make that gap small. This share of
## the screen's height it still has there: 70 px of 1080 and 25 of 440 were measured.
const SMALLEST := 0.055
## Floors of each player, seat by seat, taken round: low, even, and uneven up to the most.
const FLOORS: Array = [[1], [3], [1, 8], [8, 1], [2, 5, 3, 4], [6, 2, 2, 7], [3, 3, 1, 3]]


# Every flag as it is seen: the only part of a house over the roof its toy stands on.
func _flags(view_high: float) -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	var camera: Camera3D = page.town.view.camera
	for i in 8:
		var house: Node3D = page.town.view.house_of(i)
		if house == null:
			continue
		var roof: float = house.global_position.y + page.town.view.house_of(i).toy_spot().y
		var box := Rect2()
		var far := 0.0
		for node in house.find_children("*", "MeshInstance3D", true, false):
			var part := node as MeshInstance3D
			if part.mesh == null or not part.is_visible_in_tree():
				continue
			var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for point in points:
				var at := part.global_transform * point
				if at.y > roof + 0.01:
					var seen := camera.unproject_position(at)
					far = camera.unproject_position(at + Vector3(0, FLAG_WAVE, 0)).distance_to(seen)
					box = Rect2(seen, Vector2.ZERO) if box == Rect2() else box.expand(seen)
		if box != Rect2():
			out["flag %d" % i] = box.grow(far + AIR_PX * view_high / 1080.0)
	return out


# The board with these floors: the crown is whole, large enough and on nothing.
func _check_heights(screen: Array, players: int, floors: Array) -> void:
	await _to_goal(players, 7, screen)
	_play(3)
	_party().skip()
	await _picture()
	for i in players:
		var entries := _party().player(i + 1).entries
		entries.clear()
		for game: int in floors[i % floors.size()]:
			entries.append(Entry.of("", 3))
		_party().player(i + 1).points += 1
	await _picture()
	await _stand()
	var what := "%s, %d players, floors %s" % [screen[0], players, floors]
	var taken := _solids()
	var flags := _flags(screen[0].y)
	check(flags.size() == players, "%s: %d flags" % [what, flags.size()])
	taken.merge(flags)
	taken.merge(_controls(page.board, ["NextCard", "Next", "PauseBoard"]))
	var crown := _crown()
	check(crown != null and crown.visible, what + ": a crown")
	var gold := _gold_box()
	check(Rect2(Vector2.ZERO, Vector2(screen[0])).encloses(gold), "%s: whole, %s" % [what, gold])
	eq(_covered(taken), [] as Array[String], what + ": covered")
	check(gold.size.y >= SMALLEST * screen[0].y, "%s: only %.0f px high" % [what, gold.size.y])
	_check_towers_kept(players, what)
	unmount()


func _check_screen(screen: Array, players: int) -> void:
	for floors: Array in FLOORS:
		await _check_heights(screen, players, floors)


func test_a_tv_with_two_players() -> void:
	await _check_screen(TV, 2)


func test_a_tv_with_three_players() -> void:
	await _check_screen(TV, 3)


## Full and uneven towers beyond FLOORS: the gap beside the middle toy is narrow there.
func test_three_players_keep_their_towers() -> void:
	for screen: Array in [TV, PHONE]:
		for floors: Array in [[6], [8, 1, 3]]:
			await _check_heights(screen, 3, floors)


func test_a_tv_with_four_players() -> void:
	await _check_screen(TV, 4)


## On the last board the golden floors to come rise and the toys stand on them: the crown hangs over that too.
func test_the_last_boards_risen_floors_and_toys_are_clear_of_the_crown() -> void:
	for screen: Array in [TV, PHONE]:
		for row: Array in [[2, 4, 5], [3, 4, 5], [4, 4, 5], [2, 6, 7], [4, 6, 7]]:
			await _to_board(row[0], row[1], row[2], screen)
			for picture in 30:
				page.host.picture(FRAME_MS)
			await settle()
			var what := "last board %s, %d players after %d of %d" % [screen[0], row[0], row[1], row[2]]
			var risen: MeshInstance3D = page.town.view.pale_of(0)
			check(risen != null and risen.visible, what + ": golden floors up")
			var taken := _solids()
			taken.merge(_controls(page.board, ["NextCard", "Next", "PauseBoard"]))
			_check_sky_crown(screen, what, taken)
			unmount()


## Three full towers with the golden floors on them, before the last game of seven: the least room a crown gets.
func test_three_full_towers_leave_the_crown_its_smallest_size() -> void:
	for screen: Array in [TV, PHONE]:
		await _to_board(3, 6, 7, screen)
		for picture in 30:
			page.host.picture(FRAME_MS)
		await settle()
		var what := "last board %s, 3 players after 6 of 7" % [screen[0]]
		var gold := _gold_box()
		check(_crown().visible, what + ": a crown")
		check(Rect2(Vector2.ZERO, Vector2(screen[0])).encloses(gold), "%s: whole, %s" % [what, gold])
		check(gold.size.y >= SMALLEST * screen[0].y, "%s: only %.0f px high" % [what, gold.size.y])
		var taken := _solids()
		taken.merge(_controls(page.board, ["NextCard", "Next", "PauseBoard"]))
		eq(_covered(taken), [] as Array[String], what + ": covered")
		_check_towers_kept(3, what)
		unmount()


func test_a_phone_with_two_three_and_four_players() -> void:
	for players: int in [2, 3, 4]:
		await _check_screen(PHONE, players)
