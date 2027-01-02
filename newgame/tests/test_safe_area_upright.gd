## An iPad can give the game an upright window or half a screen. The pages are made for landscape, so they get a
## landscape band in the middle of it (paper above and below), 8 wide to 5 high.
extends "res://tests/case.gd"

const SafeArea := preload("res://scripts/safe_area.gd")


func _safe(screen: Vector2i, fixed: Variant) -> Rect2:
	var vp := SubViewport.new()
	vp.size = screen
	var area := SafeArea.of(vp, fixed)
	vp.free()
	return area


func test_an_upright_window_gets_a_landscape_band_in_its_middle() -> void:
	# 820 * 5 / 8 = 512.5 high; (1180 - 512.5) / 2 = 333.75 above and below.
	eq(_safe(Vector2i(820, 1180), null), Rect2(0, 333.75, 820, 512.5), "upright iPad")
	# Half a screen: 590 * 5 / 8 = 368.75; (820 - 368.75) / 2 = 225.625.
	eq(_safe(Vector2i(590, 820), null), Rect2(0, 225.625, 590, 368.75), "half a screen")


func test_the_band_stays_inside_the_safe_area() -> void:
	# Safe area 800 x 1100 from (10, 40): 500 high, (1100 - 500) / 2 = 300 under its top.
	eq(_safe(Vector2i(820, 1180), Rect2(10, 40, 800, 1100)), Rect2(10, 340, 800, 500), "notched")


func test_a_landscape_or_square_area_is_left_as_it_is() -> void:
	for screen: Vector2i in [Vector2i(1180, 820), Vector2i(1366, 1024), Vector2i(1133, 744), Vector2i(800, 800)]:
		eq(_safe(screen, null), Rect2(Vector2.ZERO, Vector2(screen)), str(screen))
