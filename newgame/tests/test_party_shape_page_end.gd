## The end of a Shape Race on the big screen: the winner's finished board comes to life in the same picture, driven by
## the game's time before the results (6000 ms after a finished picture), and nothing else comes to life.
extends "res://tests/shape_page_case.gd"

const Evening := preload("res://scripts/shape/shape_evening.gd")
const Bursts := preload("res://scripts/shape/shape_burst_places.gd")
const Moments := preload("res://scripts/shape/worker_moments.gd")
const Reveal := preload("res://scripts/shape/shape_reveal.gd")


## A match in play on this screen; null when it did not get there.
func playing(sides: Array, together := false) -> Match:
	await open(sides, TV, false, together)
	var of_match := start()
	if of_match != null:
		play()
	return of_match


## These sides' boards are filled at once, and the match sees it.
func finish(sides: Array) -> void:
	for side: int in sides:
		fill(side, shape.game_match.boards[side].lies.size())
	picture(100)


func reveal() -> Reveal:
	var celebration := page.ahead.celebration
	return null if celebration == null else celebration.reveal


func sky() -> Color:
	var found := page.find_children("*", "WorldEnvironment", true, false)
	return (found[0] as WorldEnvironment).environment.background_color


func shown_pieces(side: int) -> int:
	return page.ahead.view.boards[side].pieces.filter(
		func(node: MeshInstance3D) -> bool: return node.is_visible_in_tree()).size()


func stands_at() -> Vector2:
	return page.ahead.view.camera.unproject_position(reveal().stage.global_position)


func test_the_winners_board_comes_to_life_on_its_side() -> void:
	for winner: int in [0, 1]:
		var of_match := await playing([0, 1])
		if of_match == null:
			return
		var count := of_match.boards[0].lies.size()
		finish([winner])
		eq(of_match.winner, winner, "won")
		check(reveal() != null, "side %d: it comes to life" % winner)
		if reveal() == null:
			return
		# The stage stands on the board's middle: in the winner's half of the 1920 px.
		check((stands_at().x < 960.0) == (winner == 0), "side %d at %s" % [winner, stands_at()])
		eq(reveal().pieces.size(), count, "every piece of the picture rises")
		eq(shown_pieces(winner), 0, "its flat pieces make room")
		eq(shown_pieces(1 - winner), count, "the other board keeps its pieces")
		unmount()


func test_a_draw_brings_neither_board_to_life() -> void:
	var of_match := await playing([0, 1])
	if of_match == null:
		return
	finish([0, 1])
	check(of_match.drawn(), "a draw")
	pictures(10, 100)
	eq(reveal(), null, "nothing comes to life")
	var count := of_match.boards[0].lies.size()
	eq([shown_pieces(0), shown_pieces(1)], [count, count], "both boards stay")


func test_a_win_by_pieces_keeps_the_board_as_it_is() -> void:
	var of_match := await playing([0, 1])
	if of_match == null:
		return
	fill(0, 2)
	of_match.time_left_s = 0.01
	picture(100)
	eq([of_match.why, of_match.winner], [Match.Why.TIME_UP, 0], "Left has more")
	pictures(10, 100)
	eq(reveal(), null, "not finished, so it stays flat")


func test_one_board_comes_to_life_only_when_finished() -> void:
	for finished: bool in [true, false]:
		var of_match := await playing([0, 0], true)
		if of_match == null:
			return
		if finished:
			finish([0])
		else:
			of_match.time_left_s = 0.01
			picture(100)
		eq(of_match.phase, Match.Phase.OVER, "over")
		eq(reveal() != null, finished, "finished %s" % finished)
		unmount()


## Full dusk from 2.08 s to 4.35 s of the ending, day again at 6 s, which is when the game gives its result.
func test_the_celebration_ends_with_the_game() -> void:
	var of_match := await playing([0, 1])
	if of_match == null:
		return
	var day := sky()
	var home := page.ahead.view.camera.position
	var size := page.ahead.view.camera.size
	finish([0])
	eq(shape.ending_left_ms, 6000, "six seconds")
	picture(3000)
	check(sky().is_equal_approx(Evening.SKY_DUSK), "dusk at 3 s, one long picture: %s" % sky())
	eq([page.ahead.view.camera.position, page.ahead.view.camera.size], [home, size], "both boards stay in view")
	pictures(29, 100)
	check(not shape.is_over() and not sky().is_equal_approx(day), "not over at 5.9 s: %s" % sky())
	picture(100)
	check(shape.is_over(), "over at 6 s")
	check(sky().is_equal_approx(day), "and the day is back: %s" % sky())
	check(reveal() != null, "the picture stays alive under the results")


## There is one sun and one sky, so the loser's board is drawn without light while the dusk lasts: as bright as by day.
func test_the_other_board_stays_as_bright_as_by_day() -> void:
	if await playing([0, 1]) == null:
		return
	finish([0])
	picture(3000)
	eq([unlit_parts(0), unlit_parts(1)], [0, parts(1)], "at dusk")
	pictures(30, 100)
	eq([unlit_parts(0), unlit_parts(1)], [0, 0], "by day again, lit as before")


## The winners make room for their picture and cheer in their empty tray, beside each other; the others stay.
func test_the_winners_cheer_in_their_tray() -> void:
	if await playing([0, 1, 0, 1]) == null:
		return
	finish([0])
	pictures(10, 100)
	var tray := shape.game_match.boards[0].frames.tray_frame
	var spots: Array[Vector2] = []
	for player: int in [0, 2]:
		var look := page.ahead.view.hands[player]
		check(look.is_visible_in_tree() and look.toy.visible, "player %d is there" % player)
		eq(look.toy.moments.arms, Moments.Arms.RAISED, "player %d cheers" % player)
		for part in look.toy.covers():
			check(tray.grow(0.1).encloses(part) or part.size == Vector2.ZERO, "in the tray: %s in %s" % [part, tray])
		spots.append(look.toy.spot())
	check(absf(spots[0].x - spots[1].x) > 9.0, "beside each other: %s" % [spots])
	for player: int in [1, 3]:
		check(page.ahead.view.hands[player].toy.visible, "player %d stays" % player)


## A burst over the other board, which stays bright, would look cut off.
func test_the_fireworks_stay_off_the_other_board() -> void:
	for winner: int in [0, 1]:
		var of_match := await playing([0, 1])
		if of_match == null:
			return
		finish([winner])
		var view := page.ahead.view
		var other := view.boards[1 - winner]
		var field := of_match.boards[1 - winner].frames.field
		var edge := other.global_position.x + (field.position.x if winner == 0 else field.end.x)
		var fireworks := reveal().fireworks
		var middles := fireworks.places_through(fireworks.global_transform)
		for n in middles.size():
			var reach := fireworks.places[n].w
			check(reach > 4.0, "winner %d, burst %d is seen: reach %.1f" % [winner, n, reach])
			var far := middles[n].x + (Bursts.SPREAD[n].y if winner == 0 else -Bursts.SPREAD[n].x) * reach
			check(far <= edge if winner == 0 else far >= edge,
				"winner %d, burst %d reaches %.1f, the board begins at %.1f" % [winner, n, far, edge])
		unmount()


## At dusk every toy keeps its colors.
func test_no_toy_goes_dark_with_the_evening() -> void:
	if await playing([0, 1]) == null:
		return
	finish([0])
	picture(3000)
	eq(_unlit_toys(), [true, true], "at dusk")
	pictures(30, 100)
	eq(_unlit_toys(), [false, false], "by day again")


## The match stands: only the turn to dusk and back gives the other board anything new to wear.
func test_the_other_board_is_not_painted_again_while_the_dusk_stays() -> void:
	if await playing([0, 1]) == null:
		return
	finish([0])
	picture(3000)
	eq(_unlit_toys(), [true, true], "at dusk")
	# The count of paintings has no sign on the screen, so the page's ending is asked for it.
	var painted := page._end.repaints
	pictures(5, 100)
	eq(page._end.repaints - painted, 0, "paintings in 5 pictures of the same dusk")


func _unlit_toys() -> Array[bool]:
	var out: Array[bool] = []
	for look in page.ahead.view.hands:
		var nodes: Array[GeometryInstance3D] = [look.toy.body, look.toy.face, look.toy.bits]
		out.append(nodes.all(func(node: GeometryInstance3D) -> bool: return node.material_override != null))
	return out


func parts(side: int) -> int:
	return _drawn_parts(side).size()


func unlit_parts(side: int) -> int:
	return _drawn_parts(side).filter(func(one: GeometryInstance3D) -> bool:
		var own := one.material_override as BaseMaterial3D
		return own != null and own.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED).size()


## The plate, the tray with all the shelf draws on it, and the pieces.
func _drawn_parts(side: int) -> Array[GeometryInstance3D]:
	var node := page.ahead.view.boards[side]
	var out: Array[GeometryInstance3D] = [node.board, node.tray]
	for one in node.tray.find_children("*", "GeometryInstance3D", true, false):
		out.append(one as GeometryInstance3D)
	out.append_array(node.pieces)
	return out


func test_covered_the_ending_stands_still() -> void:
	if await playing([0, 1]) == null:
		return
	finish([0])
	picture(3000)
	var at := reveal().pieces[0].transform
	var light := sky()
	page.covered = true
	pictures(5, 100)
	eq([reveal().pieces[0].transform, sky()], [at, light], "nothing moves")


func test_the_round_after_a_win_has_the_day_and_both_boards() -> void:
	if await playing([0, 1]) == null:
		return
	var day := sky()
	finish([0])
	picture(3000)
	shape.stop()
	var next := start(8)
	if next == null:
		return
	pictures(2)
	# The first round's picture is freed at the frame's end.
	await settle()
	eq(reveal(), null, "no celebration")
	check(sky().is_equal_approx(day), "daylight: %s" % sky())
	var count := next.boards[0].lies.size()
	eq([shown_pieces(0), shown_pieces(1)], [count, count], "both boards whole")


func test_leaving_in_the_middle_of_the_ending_leaves_nothing() -> void:
	if await playing([0, 1]) == null:
		return
	await settle()
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	finish([0])
	picture(1000)
	page.get_parent().remove_child(page)
	page.free()
	await settle()
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= before, "no orphan left")
