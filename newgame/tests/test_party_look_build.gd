## The picking page's heads are painted a little in every picture: the page never stops, a sheet has its tiles within
## 0.3 s and at once when it was seen before, and the heads follow the color set.
extends "res://tests/look_page_case.gd"

const PlayerColors := preload("res://scripts/player_colors.gd")

## 0.3 s of pictures at 60 a second.
const MOST_FRAMES := 18
## The first color of the red-green set.
const SECOND_BLUE := "#3899f9"


## A page on the TV's size, where the heads are largest, with no picture kept from before.
func _fresh_page() -> bool:
	HeadPicture.forget()
	await _open(SIZES[2])
	await _tell(2, "bow", "--2-----", "bunny", "tongue")
	return _built()


func _tiles_missing(sheet: String) -> Array[String]:
	var out: Array[String] = []
	for i in SHEETS[sheet]:
		if (_head_on("%s%d" % [sheet, i]) as TextureRect).texture == null:
			out.append("%s%d" % [sheet, i])
	return out


## The tab's press itself, with no picture drawn after it.
func _press_tab(sheet: String) -> void:
	(_part("Tab" + sheet) as Button).pressed.emit()


func test_a_new_sheet_has_every_tile_within_a_third_of_a_second() -> void:
	if not await _fresh_page():
		return
	await _tap("TabColor")
	for sheet: String in ["Hat", "Face"]:
		HeadPicture.forget()
		for i in SHEETS[sheet]:
			(_head_on("%s%d" % [sheet, i]) as TextureRect).texture = null
		_press_tab(sheet)
		var frames := 0
		while not _tiles_missing(sheet).is_empty() and frames <= MOST_FRAMES:
			page.build_frame()
			frames += 1
		eq(_tiles_missing(sheet), [] as Array[String], "%s after %d pictures" % [sheet, frames])


## Eight large heads take far longer than one picture, so a tap may not paint them.
func test_a_tap_on_a_new_tab_does_not_paint_the_sheet_at_once() -> void:
	if not await _fresh_page():
		return
	HeadPicture.forget()
	for i in SHEETS["Face"]:
		(_head_on("Face%d" % i) as TextureRect).texture = null
	_press_tab("Face")
	check(page.building(), "work is left for the next pictures")
	eq(_tiles_missing("Face").size(), 8, "no tile is painted by the tap itself")
	var toy := _part("Toy") as TextureRect
	check(toy.texture != null and toy.texture.get_width() == HeadPicture.SIDE, "the big head at its small size at once")
	await _built_up()
	check(toy.texture.get_width() >= toy.size.x, "sharp after: %d for %s" % [toy.texture.get_width(), toy.size.x])


func test_a_sheet_seen_once_is_there_at_once() -> void:
	if not await _fresh_page():
		return
	await _tap("TabHat")
	var before := (_head_on("Hat3") as TextureRect).texture
	await _tap("TabFace")
	_press_tab("Hat")
	check(not page.building(), "nothing to paint")
	eq((_head_on("Hat3") as TextureRect).texture, before, "the same picture")


## The tiles, tabs and "Done" whose frame was made anew since `before`.
func _framed_anew(before: Dictionary[String, StyleBox]) -> Array[String]:
	var out: Array[String] = []
	var now := _frames()
	for node_name: String in now:
		if before.get(node_name) != now[node_name]:
			out.append(node_name)
	return out


func _frames() -> Dictionary[String, StyleBox]:
	var out: Dictionary[String, StyleBox] = {}
	for sheet: String in SHEETS:
		out["Tab" + sheet] = _part("Tab" + sheet).get_theme_stylebox("focus")
		for i in SHEETS[sheet]:
			out["%s%d" % [sheet, i]] = _part("%s%d" % [sheet, i]).get_theme_stylebox("normal")
	out["Done"] = _part("Done").get_theme_stylebox("normal")
	return out


## A TV box needs a whole long picture to frame the 30 tiles of the four sheets again.
func test_only_what_changed_gets_a_new_frame() -> void:
	if not await _fresh_page():
		return
	var before := _frames()
	_press_tab("Hat")
	eq(_framed_anew(before), ["TabAnimal", "TabHat"] as Array[String], "a tab: the one that closes and the one that opens")
	# The bow is hat 2; the cap is hat 3.
	before = _frames()
	(_part("Hat3") as Button).pressed.emit()
	eq(_framed_anew(before), ["Hat2", "Hat3"] as Array[String], "a pick: the old tile and the new one")
	before = _frames()
	page.lay_out(Rect2(Vector2.ZERO, SIZES[2]))
	eq(_framed_anew(before), [] as Array[String], "the same area once more")
	await _tell(2, "cap", "--2-----", "bunny", "tongue")
	eq(_framed_anew(before), [] as Array[String], "the host says the same")
	await _tell(2, "cap", "-02-----", "bunny", "tongue")
	eq(_framed_anew(before), ["Color1"] as Array[String], "a color is taken")
	page.lay_out(Rect2(Vector2.ZERO, SIZES[2] * 0.5))
	eq(_framed_anew(before).size(), before.size(), "another area frames all")
	eq((_part("Hat3").get_theme_stylebox("normal") as StyleBoxFlat).bg_color, Parts.CHOSEN_FILL, "still the chosen hat")
	var swatch := _part("Color2").get_node("Swatch") as Panel
	eq((swatch.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_top_left, int(swatch.size.x), "a round swatch")


func test_the_heads_follow_the_color_set() -> void:
	if not await _fresh_page():
		return
	PlayerColors.use(PlayerColors.RED_GREEN)
	# The host's next looks, which come with the set.
	await _tell(0, "none", "0-------", "bear")
	var want := HeadPicture.paint(Color(SECOND_BLUE), HeadLook.new("bear", "smile", "none"), false,
		(_part("Toy") as TextureRect).texture.get_width() / HeadPicture.SIDE)
	eq((_part("Toy") as TextureRect).texture, want, "the big head")
	eq((_head_on("Animal0") as TextureRect).texture,
		HeadPicture.paint(Color(SECOND_BLUE), HeadLook.new("bear", "smile", "none"), false,
			(_head_on("Animal0") as TextureRect).texture.get_width() / HeadPicture.SIDE), "a tile")
	var disc := _part("TabColor").get_node("Disc") as Panel
	eq((disc.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, Color(SECOND_BLUE), "the tab")
	await _tap("TabColor")
	var swatch := _part("Color0").get_node("Swatch") as Panel
	eq((swatch.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, Color(SECOND_BLUE), "the color tile")
