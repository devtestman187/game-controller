## prepare() of the town while the moment after a game plays, with the lots and the room it already stands with: it
## has nothing to do, so the moment's camera and writing stay as the moment posed them. Player 1 won with 3 stars, so
## the camera is close to them at 5 s of the reward's 8.
extends "res://tests/reward_town_case.gd"

const BoardPage := preload("res://scripts/party/screens/board_page.gd")

## Where the camera is on its way (4 s), close (5 s) and on its way back (7.5 s).
const TIMES_MS: Array[int] = [4000, 5000, 7500]
const NEAR := 0.01


func _prepare_again() -> void:
	var room := BoardPage.room_of(page.safe, float(TV.y))
	_view().prepare(BoardPage.lots_of(_party()), room.x, room.y)


func test_prepare_mid_moment_queues_nothing_and_leaves_the_picture() -> void:
	for time_ms in TIMES_MS:
		if not await _to_reward():
			return
		var row := _view().camera.transform
		await _picture(time_ms)
		var camera := _view().camera.transform
		var writing := _view().veil.modulate.a
		check(not camera.is_equal_approx(row), "%d ms: the camera has left the row" % time_ms)
		_prepare_again()
		eq(_view().ahead.left(), 0, "%d ms: steps queued" % time_ms)
		TownState.run(_view())
		check(_view().camera.transform.is_equal_approx(camera), "%d ms: the camera stayed" % time_ms)
		check(absf(_view().veil.modulate.a - writing) < NEAR, "%d ms: the writing stayed" % time_ms)
		unmount()


## Away from the moment a camera that is not where the row is seen from is still put back.
func test_prepare_after_the_moment_still_aims_a_moved_camera() -> void:
	if not await _to_reward():
		return
	var row := _view().camera.transform
	await _picture(REWARD_MS - FRAME_MS * 2)
	await _picture(FRAME_MS * 2)
	_view().camera.position.x += 1.0
	_prepare_again()
	TownState.run(_view())
	check(_view().camera.transform.is_equal_approx(row), "back on the row")
