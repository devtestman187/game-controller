## Room on the phone's party pages (956x440 with a notch, 844x390, 2560x1600), with a name of ten wide letters: the
## name card, the plates, the "+" signs and the buttons cover neither the toy nor the newest floor, and all of them,
## the toy and the newest floor are on the screen. At the end "New party" takes no height from the house.
extends "res://tests/case.gd"

const Stage := preload("res://tests/party_phone_stage.gd")

## Far more pictures than one house's steps.
const PICTURES := 400
## Rounding of the projected corners and of whole-pixel rects.
const NEAR := 1.0

var stage: Stage


func unmount() -> void:
	super()
	if stage != null:
		stage.free_parts()
		stage = null


func _stage(screen: Array) -> void:
	stage = Stage.new()
	await mount(stage.page, screen[0])
	stage.enter(screen[1])


func _stands() -> void:
	for i in PICTURES:
		if stage.page.lot.is_standing():
			stage.rest()
			return
		await tree.process_frame
	check(false, "the house never stood")


## The toy and, where the house has floors, the newest one or two are whole on the screen and uncovered.
func _clear(screen: Array, what: String, floors: Array[String]) -> void:
	var size: Vector2i = screen[0]
	var whole := Rect2(Vector2.ZERO, Vector2(size)).grow(NEAR)
	var kept: Dictionary[String, Rect2] = {"toy": stage.toy_box()}
	for part in floors:
		kept[part] = stage.floor_box(part)
	var covers := stage.covers()
	check(not covers.is_empty(), "%s %s: something is laid over" % [size, what])
	for named: String in covers:
		check(whole.encloses(covers[named]), "%s %s: %s is off the screen %s" % [size, what, named, covers[named]])
	for part: String in kept:
		var box := kept[part]
		check(box.has_area() and whole.encloses(box), "%s %s: %s is not whole on screen %s" % [size, what, part, box])
		for named: String in covers:
			check(not covers[named].intersects(box),
				"%s %s: %s %s covers the %s %s" % [size, what, named, covers[named], part, box])


func _at(screen: Array, phase: String, floors: String, lead: bool, place: int) -> void:
	await _stage(screen)
	if phase == "reward":
		stage.tell_fall(floors, lead, place)
	else:
		stage.tell(phase, floors, lead, place)
	await _stands()
	var newest: Array[String] = []
	if floors != "":
		newest.append("Newest")
	_clear(screen, "%s %s lead %s" % [phase, floors, lead], newest)
	unmount()


func test_lobby_and_goal_keep_the_toy_clear() -> void:
	for screen: Array in Stage.SCREENS:
		await _at(screen, "lobby", "", true, 2)
		await _at(screen, "goal", "", true, 2)


func test_the_fall_keeps_toy_and_new_floor_clear_of_the_signs() -> void:
	for screen: Array in Stage.SCREENS:
		await _at(screen, "reward", Stage.OLDER + "-3", true, 1)


## A double entry has two "+3", one over the other.
func test_the_two_signs_of_a_double_entry_keep_clear() -> void:
	for screen: Array in Stage.SCREENS:
		# The tallest and the lowest floors: the low ones put the two signs closest.
		for stars: String in ["-3x", "-1x"]:
			await _at(screen, "reward", Stage.OLDER + stars, true, 1)
			await _stage(screen)
			stage.tell_fall(Stage.OLDER + stars)
			await _stands()
			var covers := stage.covers()
			var signs: Array[Rect2] = []
			for named: String in covers:
				if named.contains("PlusSign"):
					signs.append(covers[named])
			eq(signs.size(), 2, "two signs at %s" % screen[0])
			check(signs.size() == 2 and not signs[0].intersects(signs[1]),
				"%s %s: the signs cover each other %s" % [screen[0], stars, signs])
			unmount()


func test_board_and_end_keep_toy_and_newest_floor_clear() -> void:
	for screen: Array in Stage.SCREENS:
		await _at(screen, "board", Stage.OLDER + "-3", true, 2)
		await _at(screen, "board", Stage.EIGHT, true, 2)
		await _at(screen, "end", Stage.EIGHT, true, 1)
		await _at(screen, "end", Stage.EIGHT, false, 3)


## The end has one button more than the board, and it takes none of the house's height.
func test_the_house_is_as_large_at_the_end_as_on_the_board() -> void:
	for screen: Array in Stage.SCREENS:
		await _stage(screen)
		stage.tell("board", Stage.EIGHT, true, 2)
		await _stands()
		var board := stage.floor_box()
		stage.tell("end", Stage.EIGHT, true, 2)
		await _stands()
		var ended := stage.floor_box()
		check(absf(ended.size.x - board.size.x) < NEAR,
			"%s: the floor is %.1f wide at the end, %.1f on the board" % [screen[0], ended.size.x, board.size.x])
		unmount()
