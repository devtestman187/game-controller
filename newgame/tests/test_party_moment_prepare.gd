## prepare() of the town while the moment after a game plays never aims the camera: not for the lots and room it stands
## with, and not when a house, the room for the crown or a number has changed, which waits for the moment's end. Player
## 1 won with 3 stars, so the camera is close to them at 5 s of the reward's 8.
extends "res://tests/reward_town_case.gd"

const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const EndPage := preload("res://scripts/party/screens/end_page.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Step := preload("res://scripts/town/town_step.gd")

## Before the first floor comes (0.6 s), just after the lower and the higher stars' floors have landed (1.3 and 2.3 s,
## 3.3 s with four players), on the way to the winner (4 s), close (5 s) and on the way back (7.5 s).
const TIMES_MS: Array[int] = [300, 1400, 2400, 3400, 4000, 5000, 7500]
## The camera is over the row until the glide, which starts at 2.6 s with two players and later than 2 s with any.
const LEFT_ROW_MS := 4000
## The last of the default 5 games brings the double floor.
const LAST_GAME := 4
const NEAR := 0.01
## A sign's place may move by less than this, in px, and be the same place.
const PX_NEAR := 1.0


func _room() -> Vector2:
	var over := _party().games_played >= _party().length
	return EndPage.room_of(page.safe, float(TV.y)) if over else BoardPage.room_of(page.safe, float(TV.y))


func _steps_of(lots: Array[ViewLot]) -> Array[String]:
	var out: Array[String] = []
	var room := _room()
	for step: Step in _view().steps(lots, room.x, room.y):
		out.append(step.kind)
	return out


func _prepare_with(lots: Array[ViewLot]) -> void:
	var room := _room()
	_view().prepare(lots, room.x, room.y)


func _lots() -> Array[ViewLot]:
	return BoardPage.lots_of(_party())


func test_prepare_mid_moment_queues_nothing_and_leaves_the_picture() -> void:
	for players: int in [1, 4]:
		for games_played: int in [0, LAST_GAME]:
			if not await _to_reward(true, games_played, TV, players):
				return
			await _walk_the_moment("%d players, %d games before" % [players, games_played])
			unmount()


func _walk_the_moment(who: String) -> void:
	var row := _view().camera.transform
	var passed_ms := 0
	for time_ms in TIMES_MS:
		await _picture(time_ms - passed_ms)
		passed_ms = time_ms
		var at := "%s, %d ms" % [who, time_ms]
		var camera := _view().camera.transform
		var writing := _view().veil.modulate.a
		if time_ms >= LEFT_ROW_MS:
			check(not camera.is_equal_approx(row), at + ": the camera has left the row")
		check(not "aim" in _steps_of(_lots()), at + ": no aim")
		_prepare_with(_lots())
		TownState.run(_view())
		check(_view().camera.transform.is_equal_approx(camera), at + ": the camera stayed")
		check(absf(_view().veil.modulate.a - writing) < NEAR, at + ": the writing stayed")


## A player who has gone, a taller town and a crown with another room would each aim the camera anew. None does while
## the moment has it; the aim comes once it is over.
func test_a_change_mid_moment_is_aimed_only_after_the_moment() -> void:
	for change: String in ["a house less", "a taller town", "a crown's room"]:
		for time_ms: int in [300, 1400, 5000]:
			if not await _to_reward():
				return
			var at := "%s at %d ms" % [change, time_ms]
			await _picture(time_ms)
			var camera := _view().camera.transform
			var lots := _lots()
			if change == "a house less":
				lots[1].free = true
			elif change == "a taller town":
				_view().height_held = 60.0
			else:
				_view().crown_under = 300.0
			check(not "aim" in _steps_of(lots), at + ": no aim")
			check(_view().camera.transform.is_equal_approx(camera), at + ": the camera stayed")
			var aims := _view().aims
			page.reward.end_moment()
			eq(_view().aims, aims + 1, at + ": aimed once it is over")
			check(_view().camera.transform.is_equal_approx(_view().row_eye()), at + ": over the new row")
			unmount()


func _sign_places() -> Dictionary:
	var out := {}
	var said := TownState.of(_view())
	for key: String in said:
		if key.begins_with("sign "):
			var sign_said: Array = said[key]
			out[key] = sign_said[0]
	return out


## A number that changes mid-moment is written at once, but from where the whole row is seen, not the close camera.
func test_a_number_changed_close_up_is_written_under_the_houses() -> void:
	if not await _to_reward():
		return
	var want := _sign_places()
	eq(want.size(), 2, "signs")
	await _picture(5000)
	var camera := _view().camera.transform
	var lots := _lots()
	# The same count of digits, so the sign keeps its size.
	lots[0].points += 1
	_prepare_with(lots)
	TownState.run(_view())
	check(_view().camera.transform.is_equal_approx(camera), "the camera stayed")
	page.reward.end_moment()
	var got := _sign_places()
	for key: String in want:
		var here: Vector2 = got.get(key, Vector2.INF)
		var there: Vector2 = want[key]
		check(here.distance_to(there) < PX_NEAR, "%s: got %s, want %s" % [key, here, there])


## A screen that changes mid-moment has the town built while the moment has the camera, then ends the moment: the aim
## for the new room is not lost. One aim shows the sky's crown, a second comes as the moment ends.
func test_a_screen_changed_mid_moment_still_aims_the_town() -> void:
	if not await _to_reward():
		return
	await _picture(5000)
	var aims := _view().aims
	var smaller := Rect2(0, 0, TV.x, TV.y - 80)
	page.safe = smaller
	page.reward.lay_out(smaller)
	TownState.run(_view())
	eq(_view().aims, aims + 2, "aims")


## Away from the moment a camera that is not where the row is seen from is still put back.
func test_prepare_after_the_moment_still_aims_a_moved_camera() -> void:
	if not await _to_reward():
		return
	var row := _view().camera.transform
	await _picture(REWARD_MS - FRAME_MS * 2)
	await _picture(FRAME_MS * 2)
	_view().camera.position.x += 1.0
	_prepare_with(_lots())
	TownState.run(_view())
	check(_view().camera.transform.is_equal_approx(row), "back on the row")
