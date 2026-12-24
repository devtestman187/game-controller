## Rally's look on the TV and tablet (Compatibility) is the one the owner approved; the iPhone's mobile renderer has
## to show the same.
extends "res://tests/looks_case.gd"

const Look := preload("res://tests/measure_rally_look.gd")


func test_the_mobile_renderer_shows_the_race_as_compatibility_does() -> void:
	compare_renderers("measure_rally_look.gd", Look.PARTS)
