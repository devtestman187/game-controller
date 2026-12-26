## After "New party" or "Play again" the news reaches a phone before its emptied lot, so for a moment it still holds
## the last party's floors. It must never show them: no party has floors in its lobby or on its goal page.
extends "res://tests/case.gd"

const Stage := preload("res://tests/party_phone_stage.gd")

## Far more pictures than one house's steps.
const PICTURES := 400

var stage: Stage


func unmount() -> void:
	super()
	if stage != null:
		stage.free_parts()
		stage = null


func _stands() -> void:
	for i in PICTURES:
		if stage.page.lot.is_standing():
			stage.rest()
			return
		await tree.process_frame
	check(false, "the house never stood")


func _picture() -> CanvasItem:
	return stage.page.lot.find_child("LotShown", false, false) as CanvasItem


func _end_page_then(phase: String) -> void:
	stage = Stage.new()
	await mount(stage.page, Stage.SCREENS[0][0])
	stage.enter(Stage.SCREENS[0][1])
	stage.tell("end", Stage.EIGHT)
	await _stands()
	eq(_picture().visible, true, "the end page shows the house")
	# The news alone: the lot the phone holds is still the old one.
	stage.tell(phase, Stage.EIGHT)


func test_new_party_shows_no_old_floor_in_the_lobby() -> void:
	await _end_page_then("lobby")
	eq(stage.page.lot.shown_lot().entries.size(), 0, "floors asked for in the lobby")
	eq(_picture().visible, false, "the old picture is put away until the bare house stands")
	await _stands()
	eq(_picture().visible, true, "the bare house is shown")
	eq(stage.page.lot.view.floors.size(), 0, "floors standing")


func test_play_again_shows_no_old_floor_on_the_goal_page() -> void:
	await _end_page_then("goal")
	eq(stage.page.lot.shown_lot().entries.size(), 0, "floors asked for on the goal page")
	eq(_picture().visible, false, "the old picture is put away until the bare house stands")
	await _stands()
	eq(stage.page.lot.view.floors.size(), 0, "floors standing")


func test_the_old_floors_are_put_away_after_the_page_was_away_too() -> void:
	await _end_page_then("card")
	stage.tell("goal", Stage.EIGHT)
	eq(_picture().visible, false, "the old picture after the card")


func test_later_pages_keep_their_floors_and_their_picture() -> void:
	await _end_page_then("board")
	eq(stage.page.lot.shown_lot().entries.size(), 8, "floors on the board")
	eq(_picture().visible, true, "the picture stays")
