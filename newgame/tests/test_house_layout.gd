## The trophy houses' places and cameras, measured with a real camera. All sizes are worked out here from the house's
## numbers (house_sizes.gd) and the approved picture h1, never taken from the layout.
extends "res://tests/case.gd"

const Layout := preload("res://scripts/house/house_layout.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")

const BIG: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 800), Vector2(1024, 768)]
## A part, the foundation, the roof, and the height over the roof that a toy with a crown needs (toy 4.14, flags 2.7).
## A cheering toy reaches 2.79 to each side (test_house_toy.gd measures both).
const PART := 0.656
const BASE := 1.19
const ROOF := 0.656
const TOY := 4.2
## A 1-star floor's opening: 3 parts less the front edge of 0.615.
const OPENING := 1.353


# The top of the roof of a house of `floors` floors with `stars` stars each.
func _roof(floors: int, stars: int) -> float:
	return BASE + PART * floors * (2 + stars) + ROOF


func _camera(eye: Transform3D, view: Vector2) -> Camera3D:
	var vp := SubViewport.new()
	vp.size = Vector2i(view)
	var camera := Camera3D.new()
	camera.fov = 26.0
	vp.add_child(camera)
	tree.root.add_child(vp)
	_mounted.append(vp)
	camera.transform = eye
	return camera


# The picture's rect over the corners of a box that stands around x, from height low to high.
func _seen(camera: Camera3D, x: float, half: Vector2, low: float, high: float) -> Rect2:
	var out := Rect2(camera.unproject_position(Vector3(x - half.x, low, half.y)), Vector2.ZERO)
	for dx: float in [-half.x, half.x]:
		for y: float in [low, high]:
			for z: float in [-half.y, half.y]:
				out = out.expand(camera.unproject_position(Vector3(x + dx, y, z)))
	return out


# Half the width and depth of the house under its roof, and of the toy and the winner's flag over it (the flag's
# pole at 0.38 of the width, its cloth 1.4 outwards).
func _body(houses: int) -> Vector2:
	return Vector2(((4.55 if houses <= 4 else 3.08) + 0.7) * 0.5, 1.85)


func _top(houses: int) -> Vector2:
	return Vector2(maxf(2.8, (4.55 if houses <= 4 else 3.08) * 0.38 + 1.4), 1.0)


func _house(camera: Camera3D, x: float, houses: int, roof: float) -> Array[Rect2]:
	return [_seen(camera, x, _body(houses), 0.0, roof), _seen(camera, x, _top(houses), roof, roof + TOY)]


# The title plate and the flat button, at 1080 lines, scaled by the height: the plate 900 x 96 as in h1, the button
# 440 x 129.6 (12 % high), 12 from the right edge and 10 from the foot.
func _taken(view: Vector2) -> Array[Rect2]:
	var s := view.y / 1080.0
	return [Rect2(view.x * 0.5 - 450.0 * s, 0, 900.0 * s, 96.0 * s),
		Rect2(view.x - 452.0 * s, view.y - 139.6 * s, 440.0 * s, 129.6 * s)]


# Where a row ends at the latest: 2 % of the width left of the button's left edge.
func _limit(view: Vector2) -> float:
	return view.x - 452.0 * view.y / 1080.0 - 0.02 * view.x


func test_the_houses_stand_side_by_side_around_the_middle() -> void:
	var apart := {1: 6.5, 2: 6.5, 3: 6.5, 4: 6.5, 5: 4.75, 6: 4.75, 7: 4.75, 8: 4.75}
	for houses: int in apart:
		var feet := Layout.places(houses)
		eq(feet.size(), houses, "houses of %d" % houses)
		for i in feet.size():
			var want := Vector3((i - (houses - 1) / 2.0) * float(apart[houses]), 0, 0)
			check(feet[i].is_equal_approx(want), "%d houses, house %d at %s, want %s" % [houses, i, feet[i], want])
	eq(Layout.places(0).size(), 1, "no house")
	eq(Layout.places(9).size(), 8, "too many houses")


func test_the_taken_places_are_the_plate_and_the_button() -> void:
	for view in BIG:
		var want := _taken(view)
		var got := Layout.reserved(view, Rect2(Vector2.ZERO, view))
		eq(got.size(), 2, "rects at %s" % view)
		for i in got.size():
			check(got[i].is_equal_approx(want[i]), "rect %d at %s: %s, want %s" % [i, view, got[i], want[i]])


# The rect of a row of houses as seen, each as tall as the tallest one.
func _row_seen(view: Vector2, houses: int, roof: float, what: String) -> Rect2:
	var camera := _camera(Layout.row(houses, roof, view, Rect2(Vector2.ZERO, view)), view)
	var all := Rect2()
	for i in houses:
		var x := (i - (houses - 1) / 2.0) * (6.5 if houses <= 4 else 4.75)
		for part in _house(camera, x, houses, roof):
			all = part if all.size == Vector2.ZERO else all.merge(part)
			check(Rect2(Vector2.ZERO, view).grow(0.5).encloses(part), "%s: in the picture %s" % [what, part])
			for taken: Rect2 in _taken(view):
				check(not taken.grow(-0.5).intersects(part), "%s: %s under %s" % [what, part, taken])
	unmount()
	return all


# A row stands beside the button, its feet 100 px of 1080 over the lower edge (room for the writing), left of the
# button by 2 % of the width. It is in the middle, or ends on that line. It is as large as can be: it reaches the
# plate's line; or, moved left, it fills the width down to 0.85 % of it, which leaves the toys themselves 1.5 %
# (0.38 % and 1 % for 8 houses whose prizes would else be under 46 px); or it stays in the middle, up to the line,
# while its 1-star prize is 60 px of 1080.
func _check_row(view: Vector2, houses: int, roof: float) -> void:
	var what := "%s, %d houses, roof %.1f" % [view, houses, roof]
	var all := _row_seen(view, houses, roof, what)
	var s := view.y / 1080.0
	check(absf(all.end.y - (view.y - 100.0 * s)) < 2.0, "%s: stands at %.1f" % [what, all.end.y])
	check(all.end.x <= _limit(view) + 0.5, "%s: ends at %.1f, past %.1f" % [what, all.end.x, _limit(view)])
	var centered := absf(all.get_center().x - view.x * 0.5) < 2.0
	var pushed := absf(all.end.x - _limit(view)) < 2.0
	check(centered or pushed, "%s: neither in the middle nor on the line, %s" % [what, all])
	var filled := pushed and all.position.x < 0.0085 * view.x + 2.0 \
		and all.position.x > (0.0038 if houses == 8 else 0.0085) * view.x - 2.0
	var roomy := centered and pushed and _least_opening(view, houses, roof) >= 60.0 * s
	check(all.position.y - 96.0 * s < 2.0 or filled or roomy, "%s: not as large as can be, %s" % [what, all])


func test_every_house_is_whole_beside_the_button() -> void:
	for view in BIG:
		for houses in range(1, 9):
			for floors: int in [1, 4, 6, 8]:
				for stars: int in [1, 3]:
					_check_row(view, houses, _roof(floors, stars))


## Three houses of 12 parts in the 940 px from 490 to the line: 18.6 units wide, so about 50 px a unit and a 1.353
## opening of 65 px. They stay in the middle, though the whole room would show them larger. Four such houses are 25.1
## units wide: about 49 px of prize, under 60, so they move left.
func test_a_row_stays_in_the_middle_while_its_1_star_prize_is_60_px() -> void:
	var view := Vector2(1920, 1080)
	var roof := _roof(4, 1)
	var three := _row_seen(view, 3, roof, "three low houses")
	check(absf(three.get_center().x - 960.0) < 2.0, "three in the middle: %s" % three)
	var prize := _least_opening(view, 3, roof)
	check(prize >= 60.0, "three: a prize of %.1f px" % prize)
	var four := _row_seen(view, 4, roof, "four low houses")
	check(four.get_center().x < 958.0, "four moved left: %s" % four)


## Six houses of 28 parts are wider than twice the 470 px from the middle to the line at 1430, but narrower than
## the whole room: they move left and stay as tall as the room, from the plate's line.
func test_a_row_too_wide_for_the_middle_moves_left_before_it_shrinks() -> void:
	var view := Vector2(1920, 1080)
	var all := _row_seen(view, 6, BASE + PART * 28 + ROOF, "six tall houses")
	check(absf(all.position.y - 96.0) < 2.0, "as tall as the room: %s" % all)
	check(absf(all.end.x - _limit(view)) < 2.0, "ends on the line: %s" % all)
	check(all.get_center().x < 958.0, "left of the middle: %s" % all)


# The opening of a 1-star floor at the middle of a house's depth, in picture px.
func _opening_px(camera: Camera3D, x: float, low: float) -> float:
	return camera.unproject_position(Vector3(x, low, 0)).y - camera.unproject_position(Vector3(x, low + OPENING, 0)).y


# The smallest 1-star opening of a house in the row, over the heights where it can stand.
func _least_opening(view: Vector2, houses: int, roof: float) -> float:
	var camera := _camera(Layout.row(houses, roof, view, Rect2(Vector2.ZERO, view)), view)
	var least := INF
	for low: float in [BASE, roof - ROOF - OPENING]:
		least = minf(least, _opening_px(camera, 0.0, low))
	unmount()
	return least


## 884 lines of 1080 are free (96 to 980), and a house with its toy is 1.85 + 0.656 * parts + 4.2 units high; the
## opening is at most 884 * 1.353 / that. On paper 46 px allow 30 parts, but the lens takes about 5% (the front of
## the foundation and of the toy are nearer than the prizes), which leaves 28 parts: 8 floors with 12 stars.
## Above that, 46 px cannot be had with everything in the picture. Measured here, not worked out: all 2 stars
## (32 parts) 41.8 px, all 3 stars (40 parts) 35.1 px.
func test_a_1_star_prize_is_46_px_after_7_games_where_it_can_be() -> void:
	var view := Vector2(1920, 1080)
	for houses in range(1, 9):
		var tall := _least_opening(view, houses, BASE + PART * 28 + ROOF)
		check(tall >= 46.0, "%d houses, 28 parts: %.1f px" % [houses, tall])
		var two := _least_opening(view, houses, _roof(8, 2))
		check(two >= 41.7, "%d houses, all 2 stars: %.1f px" % [houses, two])
		var worst := _least_opening(view, houses, _roof(8, 3))
		check(worst >= 35.0, "%d houses, all 3 stars: %.1f px" % [houses, worst])


func _floors(count: int, stars: int) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	for i in count:
		out.append(HouseFloor.of("", stars))
	return out


func test_the_newest_floors_start_over_the_older_ones() -> void:
	# 8 floors of 3 stars, the newest 3 shown: 5 floors of 5 parts are under them.
	check(is_equal_approx(Layout.shown_from(_floors(8, 3), 3), BASE + PART * 25), "under the newest three")
	eq(Layout.shown_from(_floors(3, 3), 3), 0.0, "three floors: from the ground")
	eq(Layout.shown_from(_floors(0, 1), 3), 0.0, "no floor")
	check(is_equal_approx(Layout.shown_from(_floors(2, 1), 1), BASE + PART * 3), "under the newest one")


# A phone: 956 x 440 with 62 left and right and 21 below, and a plain 844 x 390.
func _phones() -> Array[Rect2]:
	return [Rect2(62, 0, 832, 419), Rect2(0, 0, 844, 390)]


func _phone_view(safe: Rect2) -> Vector2:
	return Vector2(956, 440) if safe.position.x > 0 else Vector2(844, 390)


func test_a_phone_shows_the_newest_three_floors_and_the_toy_large() -> void:
	for safe in _phones():
		var view := _phone_view(safe)
		for count: int in [4, 6, 8]:
			for stars: int in [1, 3]:
				var what := "%s, %d floors of %d" % [view, count, stars]
				var camera := _camera(Layout.phone(_floors(count, stars), view, safe, 1.0), view)
				var low := BASE + PART * (count - 3) * (2 + stars)
				var roof := _roof(count, stars)
				var all := _seen(camera, 0, _body(1), low, roof).merge(_seen(camera, 0, _top(1), roof, roof + TOY))
				check(safe.grow(0.5).encloses(all), "%s: in the safe part %s" % [what, all])
				check(all.position.y - safe.position.y < 12.0 and safe.end.y - all.end.y < 12.0,
					"%s: not large %s" % [what, all])
				check(all.position.x > safe.position.x + safe.size.x * 0.36 - 0.5, "%s: card's room %s" % [what, all])
				# Three floors of 3 stars, roof and toy are 14.7 units in 374 lines or more: 34 px an opening on
				# paper. Through the lens the smallest, on 844 x 390, is 31.5 (measured).
				check(_opening_px(camera, 0, low) >= 31.4, "%s: opening %.1f" % [what, _opening_px(camera, 0, low)])
				unmount()


func test_a_phone_glides_from_the_foot_to_the_top_at_one_size() -> void:
	for safe in _phones():
		var view := _phone_view(safe)
		var floors := _floors(8, 2)
		var foot := Layout.phone(floors, view, safe, 0.0)
		var half := Layout.phone(floors, view, safe, 0.5)
		var top := Layout.phone(floors, view, safe, 1.0)
		var camera := _camera(foot, view)
		var all := _seen(camera, 0, _body(1), 0.0, BASE)
		check(safe.grow(0.5).encloses(all) and safe.end.y - all.end.y < 12.0, "%s: starts at the foot %s" % [view, all])
		check(half.origin.is_equal_approx((foot.origin + top.origin) * 0.5), "halfway")
		# 5 floors of 4 parts lie under the newest three.
		check(is_equal_approx(top.origin.y - foot.origin.y, BASE + PART * 20), "rises by the older floors")
		check(is_equal_approx(top.origin.z, foot.origin.z), "no nearer and no farther")
		eq(Layout.phone(floors, view, safe, -1.0), foot, "before the start")
		eq(Layout.phone(floors, view, safe, 2.0), top, "past the end")
		var short := _floors(2, 3)
		eq(Layout.phone(short, view, safe, 0.0), Layout.phone(short, view, safe, 1.0), "short house stands")
		unmount()


func test_a_closer_view_holds_one_or_two_houses() -> void:
	for view in BIG:
		var safe := Rect2(Vector2.ZERO, view)
		var feet := Layout.places(6)
		var low := BASE + PART * 20
		var roof := _roof(6, 3)
		var whole := _camera(Layout.row(6, roof, view, safe), view)
		var far_px := _opening_px(whole, 0, low)
		var pairs: Array[Array] = [[0], [5], [1, 2], [0, 3]]
		for chosen: Array in pairs:
			var shown: Array[Vector3] = []
			for i: int in chosen:
				shown.append(feet[i])
			var camera := _camera(Layout.close(shown, low, roof, view, safe), view)
			var what := "%s, houses %s" % [view, chosen]
			for foot in shown:
				for part: Rect2 in [_seen(camera, foot.x, _body(6), low, roof),
						_seen(camera, foot.x, _top(6), roof, roof + TOY)]:
					check(safe.grow(0.5).encloses(part), "%s: in the picture %s" % [what, part])
					for taken in _taken(view):
						check(not taken.grow(-0.5).intersects(part), "%s: %s under %s" % [what, part, taken])
			if chosen.size() == 1:
				check(_opening_px(camera, shown[0].x, low) > far_px * 1.5, what + ": closer")
		unmount()
