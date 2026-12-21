extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")


func _faults(fixture: String, size: Vector2i) -> Array[String]:
	var node: Node = (load("res://tests/fixtures/%s.tscn" % fixture) as PackedScene).instantiate()
	await mount(node, size)
	return Readability.check(node, Vector2(size)).faults


func _expect(fixture: String, name: String, word: String, size := Vector2i(844, 390)) -> void:
	var faults := await _faults(fixture, size)
	eq(faults.size(), 1, "faults in %s: %s" % [fixture, faults])
	if faults.size() == 1:
		check(faults[0].begins_with(name + ":") and faults[0].contains(word), faults[0])


func test_good_scene_passes() -> void:
	eq(await _faults("good", Vector2i(844, 390)), [] as Array[String], "good scene")


func test_small_text() -> void:
	await _expect("bad_small_text", "TinyWords", "font")


func test_small_label_floor_is_lower() -> void:
	# 13 px: under the 14 px text floor, over the 12 px label floor.
	await _expect("bad_13px", "Words", "font")


func test_tv_floor_is_a_share_of_height() -> void:
	# 20 px passes a phone but is under 2.5% of 1080 (27 px).
	await _expect("good", "Words", "font", Vector2i(1920, 1080))


func test_low_contrast() -> void:
	await _expect("bad_contrast", "GreyWords", "contrast")


func test_off_screen() -> void:
	await _expect("bad_off_screen", "LostWords", "off screen")


func test_more_than_two_lines() -> void:
	await _expect("bad_lines", "ThreeLines", "lines")


func test_cut_off_text() -> void:
	await _expect("bad_clipped", "CutWords", "clipped")


func test_text_over_3d_needs_a_panel() -> void:
	await _expect("bad_no_panel", "BareWords", "background")
