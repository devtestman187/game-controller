## The Shape Race screen layout. Expected numbers are worked out by hand. u is the control unit, the smaller of the
## view height and width * 390 / 844. Margin 0.02u, Turn 0.175u, 0.02u between the Turns, 0.04u from Grab. The board
## and tray span 140 x 72 field units. The controls are in one of two places, whichever gives the bigger board:
## beside the field (phones: stick column 0.27u, right column 0.37u, clock 0.36u x 0.12u, Grab 0.34u) or in a band
## below it (tablets, TV: clock 0.36u x 0.09u, Grab 0.21u). The band fits the whole 160-unit field across, and from
## the board's top (13) to the pointer's lowest reach (90 - 2.6 = 87.4) above Grab, 74.4 units.
extends "res://tests/case.gd"

const Layout := preload("res://scripts/shape/shape_layout.gd")

const NEAR_PX := 0.05
## The smallest touch target for a child, logical px.
const TOUCH_PX := 48.0
## A phone held sideways with a notch left and right and a home bar below.
const NOTCH := Rect2(47, 0, 750, 369)


func _full(view: Vector2) -> Layout:
	return Layout.of(view, Rect2(Vector2.ZERO, view))


func _rect(got: Rect2, want: Rect2, what: String) -> void:
	check(got.position.distance_to(want.position) < NEAR_PX and got.size.distance_to(want.size) < NEAR_PX,
		"%s: got %s, want %s" % [what, got, want])


func _all() -> Array[Layout]:
	var out: Array[Layout] = []
	for size in SIZES:
		out.append(_full(Vector2(size)))
	out.append(Layout.of(Vector2(844, 390), NOTCH))
	out.append(_full(Vector2(1024, 768)))
	return out


## The first test of this fix: 70% of 800 is 560.
func test_a_tablet_board_fills_most_of_the_height() -> void:
	var got := _full(Vector2(1280, 800))
	check(got.board.size.y >= 560.0, "board %s of 800 high" % got.board.size.y)


## The sizes the side columns gave before. 844x390: k = 563.2 / 140, board 80k x 72k. 956x440: u = 440,
## k = (956 - 0.72 * 440) / 140 = 4.565714.
func test_a_phone_board_is_not_smaller_than_before() -> void:
	for pair: Array in [[Vector2(844, 390), Vector2(321.829, 289.646)], [Vector2(956, 440), Vector2(365.257, 328.731)]]:
		var view: Vector2 = pair[0]
		var least: Vector2 = pair[1]
		var got := _full(view).board.size
		check(got.x >= least.x - NEAR_PX and got.y >= least.y - NEAR_PX, "board %s at %s" % [got, view])


## 1280x800: u = 591.469. k = (800 - (0.09 + 0.21 + 3 * 0.02)u) / 74.4 = 7.890741; the field is centered across,
## x = (1280 - 160k) / 2 = 8.741.
func test_a_tablet_puts_its_controls_below_the_board() -> void:
	var got := _full(Vector2(1280, 800))
	_rect(got.board, Rect2(134.993, 76.891, 631.259, 568.133), "board")
	_rect(got.tray, Rect2(813.596, 76.891, 426.1, 568.133), "tray")
	# Centered over board to tray, one margin down.
	_rect(got.clock, Rect2(580.88, 11.829, 212.929, 53.232), "clock")
	_rect(got.grab, Rect2(1143.962, 663.962, 124.209, 124.209), "grab")
	# Left of Grab, middles level.
	_rect(got.turn_cw, Rect2(1016.796, 674.313, 103.507, 103.507), "turn cw")
	_rect(got.turn_ccw, Rect2(901.46, 674.313, 103.507, 103.507), "turn ccw")
	# The band left of the Turns, from Grab's top down.
	_rect(got.stick, Rect2(0, 663.962, 889.631, 136.038), "stick")
	# Grab's mirror image: one margin and half of Grab from the left.
	check(got.stick_rest.distance_to(Vector2(73.933, 726.066)) < NEAR_PX, "stick rest %s" % got.stick_rest)


## 1024x768: u = 473.175. The width decides: k = 1024 / 160 = 6.4. y = 61.513 + (597.657 - 74.4k) / 2.
func test_a_4_to_3_tablet_is_limited_by_its_width() -> void:
	_rect(_full(Vector2(1024, 768)).board, Rect2(102.4, 122.261, 512, 460.8), "board")


func test_a_tablet_of_twice_the_pixels_looks_the_same() -> void:
	var one := _full(Vector2(1280, 800))
	var two := _full(Vector2(2560, 1600))
	var parts: Array[Array] = [[one.board, two.board], [one.tray, two.tray], [one.clock, two.clock],
		[one.stick, two.stick], [one.grab, two.grab], [one.turn_ccw, two.turn_ccw], [one.turn_cw, two.turn_cw]]
	for pair: Array in parts:
		var small: Rect2 = pair[0]
		_rect(pair[1], Rect2(small.position * 2.0, small.size * 2.0), "doubled")
	check(two.stick_rest.distance_to(one.stick_rest * 2.0) < NEAR_PX, "rest %s" % two.stick_rest)


## The pointer's middle stays 2.6 units inside the field: x 2.6 to 157.4, and down to y 87.4.
func test_below_the_board_the_pointer_stays_on_screen_and_above_the_controls() -> void:
	for view: Vector2 in [Vector2(1280, 800), Vector2(1920, 1080), Vector2(1024, 768), Vector2(2560, 1600)]:
		var got := _full(view)
		var left := got.at_field(Vector2(2.6, 87.4))
		var right := got.at_field(Vector2(157.4, 87.4))
		check(left.x >= 0.0 and right.x <= view.x, "reach %s to %s at %s" % [left.x, right.x, view])
		check(left.y <= got.grab.position.y + NEAR_PX, "reach %s under Grab at %s" % [left.y, view])


func test_a_phone_gets_these_rects() -> void:
	# u = 390. k = (844 - 105.3 - 144.3 - 4 * 7.8) / 140 = 4.022857 (the width decides).
	var got := _full(Vector2(844, 390))
	# 80k x 72k; y = 62.4 + (319.8 - 289.646) / 2.
	_rect(got.board, Rect2(120.9, 77.477, 321.829, 289.646), "board")
	# x = 120.9 + 86k, width 54k.
	_rect(got.tray, Rect2(466.866, 77.477, 217.234, 289.646), "tray")
	# Centered over 140k = 563.2.
	_rect(got.clock, Rect2(332.3, 7.8, 140.4, 46.8), "clock")
	# Up to one margin left of the board.
	_rect(got.stick, Rect2(0, 0, 113.1, 390), "stick")
	_rect(got.grab, Rect2(703.6, 249.6, 132.6, 132.6), "grab")
	_rect(got.turn_ccw, Rect2(691.9, 165.75, 68.25, 68.25), "turn ccw")
	_rect(got.turn_cw, Rect2(767.95, 165.75, 68.25, 68.25), "turn cw")


func test_nothing_goes_under_a_notch() -> void:
	# u is still 390. k = (750 - 105.3 - 144.3 - 31.2) / 140 = 3.351429.
	var got := Layout.of(Vector2(844, 390), NOTCH)
	_rect(got.board, Rect2(167.9, 91.149, 268.114, 241.303), "board")
	_rect(got.stick, Rect2(47, 0, 113.1, 369), "stick")
	_rect(got.grab, Rect2(656.6, 228.6, 132.6, 132.6), "grab")
	_rect(got.turn_ccw, Rect2(644.9, 144.75, 68.25, 68.25), "turn ccw")
	for part: Rect2 in [got.board, got.tray, got.clock, got.stick, got.grab, got.turn_ccw, got.turn_cw]:
		check(NOTCH.grow(NEAR_PX).encloses(part), "inside the safe area: %s" % part)


func test_a_tablet_and_a_tv_get_these_boards() -> void:
	# 1280x800: u = 591.469, k = (800 - 0.36 * 591.469) / 74.4 = 7.890741, width 80k. Grab 0.21u.
	var tablet := _full(Vector2(1280, 800))
	check(absf(tablet.board.size.x - 631.259) < NEAR_PX, "tablet board width %s" % tablet.board.size.x)
	check(absf(tablet.grab.size.x - 124.209) < NEAR_PX, "tablet grab %s" % tablet.grab.size.x)
	# 1920x1080: u = 887.204, k = (1080 - 0.36 * 887.204) / 74.4 = 10.223207.
	var tv := _full(Vector2(1920, 1080))
	check(absf(tv.board.size.x - 817.857) < NEAR_PX, "tv board width %s" % tv.board.size.x)


func test_a_very_wide_view_is_limited_by_its_height() -> void:
	# u = 600: k = (600 - 72 - 36) / 72 = 6.833333. Spare width 1568 - 956.667 is shared: x = 186 + 305.667.
	var got := _full(Vector2(2000, 600))
	_rect(got.board, Rect2(491.667, 96, 546.667, 492), "board")
	_rect(got.stick, Rect2(0, 0, 479.667, 600), "stick takes the spare room")


func test_every_touch_target_is_big_enough_for_a_child() -> void:
	for layout in _all():
		for part: Rect2 in [layout.grab, layout.turn_ccw, layout.turn_cw, layout.stick]:
			check(minf(part.size.x, part.size.y) >= TOUCH_PX, "touch target %s" % part)
	# The smallest common phone: u = 640 * 390 / 844 = 295.7, Turn = 0.175u = 51.7.
	var small := _full(Vector2(640, 360))
	check(small.turn_cw.size.x >= TOUCH_PX, "small phone turn %s" % small.turn_cw.size)


func test_no_part_overlaps_another() -> void:
	for layout in _all():
		var parts: Array[Rect2] = [layout.board, layout.tray, layout.clock, layout.stick, layout.grab,
			layout.turn_ccw, layout.turn_cw]
		for i in parts.size():
			check(parts[i].has_area(), "part %d is empty" % i)
			for j in range(i + 1, parts.size()):
				check(not parts[i].grow(-NEAR_PX).intersects(parts[j].grow(-NEAR_PX)),
					"%s overlaps %s" % [parts[i], parts[j]])


func test_board_and_tray_keep_their_places_in_the_field() -> void:
	for layout in _all():
		check(absf(layout.board.size.aspect() - 80.0 / 72.0) < 0.001, "board shape %s" % layout.board.size)
		check(absf(layout.tray.size.aspect() - 54.0 / 72.0) < 0.001, "tray shape %s" % layout.tray.size)
		# The field's own places: the board starts at (16, 13), the tray at (102, 13).
		check(layout.at_field(Vector2(16, 13)).distance_to(layout.board.position) < NEAR_PX, "board place")
		check(layout.at_field(Vector2(102, 13)).distance_to(layout.tray.position) < NEAR_PX, "tray place")


func test_the_whole_field_the_pointer_can_reach_is_on_screen() -> void:
	for layout in _all():
		# The pointer's middle keeps 2.6 units from the edges of the field and from the clock strip at y = 10.
		for point: Vector2 in [Vector2(2.6, 12.6), Vector2(157.4, 87.4)]:
			var at := layout.at_field(point)
			check(at.x >= 0.0 and at.y >= 0.0 and at.x <= 1920 and at.y <= 1080, "reach %s" % at)
	var phone := _full(Vector2(844, 390))
	# x = 120.9 - 13.4k = 66.99 and 120.9 + 141.4k = 689.73.
	check(absf(phone.at_field(Vector2(2.6, 12.6)).x - 66.99) < NEAR_PX, "left reach")
	check(absf(phone.at_field(Vector2(157.4, 87.4)).x - 689.73) < NEAR_PX, "right reach")
