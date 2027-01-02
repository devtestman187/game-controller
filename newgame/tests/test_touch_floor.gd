## The least size a finger can hit is 48 points: on iOS and Android the pages are laid out in the screen's own px, so
## the floor grows with the screen's px to the point (an iPad has 2, a phone 3).
extends "res://tests/case.gd"

const Limits := preload("res://scripts/limits.gd")


func test_the_floor_is_48_points_of_the_screen() -> void:
	# 48 points times 2 px to the point (iPad) and times 3 (iPhone).
	eq(Limits.touch_floor_px(2.0), 96.0, "iPad")
	eq(Limits.touch_floor_px(3.0), 144.0, "phone with 3 px to the point")
	eq(Limits.touch_floor_px(2.625), 126.0, "Android phone at 420 dpi")


func test_a_screen_of_one_px_to_the_point_keeps_48_px() -> void:
	eq(Limits.touch_floor_px(1.0), 48.0, "PC")
	# A screen that does not know its scale says 0 or less.
	eq(Limits.touch_floor_px(0.0), 48.0, "unknown")
