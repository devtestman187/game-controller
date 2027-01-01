## A party started before its town stands: the screen keeps its last picture until the goal page can be drawn whole, and
## never shows the goal's words over plain green.
extends "res://tests/party_pause_case.gd"

const LastPicture := preload("res://scripts/party/screens/last_picture.gd")

## The most pictures of the engine the town may take to stand.
const STAND_FRAMES := 400


func unmount() -> void:
	super()
	LastPicture.grab = LastPicture.own_grab


func _at_goal(image: Image) -> void:
	LastPicture.grab = func(_view: Viewport) -> Image: return image
	players = 2
	await _to_card(SCREENS[3], Page.Kind.BIG, Party.GOAL_MS)
	eq(_party().phase, Party.Phase.GOAL, "phase")
	check(not page.town.is_standing(), "the town is still being built")


func _town_stands() -> void:
	for i in STAND_FRAMES:
		if page.town.is_standing():
			break
		await tree.process_frame
	check(page.town.is_standing(), "the town stands")


func _still() -> Control:
	return page.goal.get_node_or_null("LastPicture") as Control


func _lawn_alpha() -> float:
	return (page.goal.get_node("Lawn") as CanvasItem).modulate.a


func test_the_last_picture_covers_the_goal_until_its_town_stands() -> void:
	await _at_goal(Image.create(16, 9, false, Image.FORMAT_RGB8))
	var still := _still()
	check(still != null, "the last picture")
	if still == null:
		return
	eq(still.get_global_rect(), Rect2(0, 0, 1920, 1080), "over the whole screen")
	eq(page.goal.get_child(-1), still, "over the words and the buttons")
	await _town_stands()
	await _pictures(1)
	check(_still() == null, "the last picture is gone")
	eq(_lawn_alpha(), 0.0, "the town is seen at once, with no green on the way")
	check(page.goal.is_visible_in_tree(), "the goal page")


## The picture would be stretched.
func test_a_screen_of_another_size_drops_the_last_picture() -> void:
	await _at_goal(Image.create(16, 9, false, Image.FORMAT_RGB8))
	check(_still() != null, "the last picture")
	page.goal.lay_out(Rect2(40, 0, 1840, 1080))
	check(_still() == null, "the last picture is gone")


func test_a_screen_that_cannot_be_read_back_shows_the_words_as_before() -> void:
	await _at_goal(null)
	check(_still() == null, "no picture")
	eq(_lawn_alpha(), 1.0, "the words stand on the lawn")
