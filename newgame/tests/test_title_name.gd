## The title's name (scripts/title/title_name.gd): puzzle pieces that fly in, join by JOINED_S, and then stand as one
## picture made once for the run.
extends "res://tests/case.gd"

const TitleName := preload("res://scripts/title/title_name.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## Name rects for the four screens of the brief, a band at the top: width, height.
const RECTS: Array[Vector2] = [Vector2(1100, 260), Vector2(1500, 360), Vector2(560, 100), Vector2(500, 100)]


func _named(rect: Rect2) -> TitleName:
	var out := TitleName.new()
	tree.root.add_child(out)
	_mounted.append(out)
	out.lay_out(rect)
	return out


func test_nothing_of_the_name_is_there_at_the_start() -> void:
	var sign := _named(Rect2(40, 20, 1100, 260))
	sign.pose(0.0)
	eq(sign.shown_pieces(), 0, "pieces at 0 s")


func test_every_piece_has_landed_at_the_joined_time() -> void:
	var sign := _named(Rect2(40, 20, 1100, 260))
	sign.pose(INF)
	var finished := sign.piece_transforms()
	check(finished.size() >= 18, "ten letters in at least two pieces but for some: %d" % finished.size())
	sign.pose(1.0)
	check(sign.piece_transforms() != finished, "still flying at 1 s")
	sign.pose(TitleName.JOINED_S)
	eq(sign.piece_transforms(), finished, "pieces at JOINED_S")
	eq(sign.shown_pieces(), finished.size(), "all there at JOINED_S")


func test_the_name_fills_its_rect_and_stays_inside() -> void:
	for wide: Vector2 in RECTS:
		var rect := Rect2(Vector2(30, 10), wide)
		var ink := _named(rect).ink_rect()
		check(rect.grow(0.5).encloses(ink), "%s reaches out of %s" % [ink, rect])
		var fill := maxf(ink.size.x / rect.size.x, ink.size.y / rect.size.y)
		check(fill > 0.97, "%s fills only %.2f" % [ink, fill])
		check(absf(ink.get_center().x - rect.get_center().x) < 1.0, "not in the middle: %s of %s" % [ink, rect])


func test_the_pieces_take_their_colors_from_the_set_in_use() -> void:
	PlayerColors.use(PlayerColors.RED_GREEN)
	var colors := _named(Rect2(0, 0, 1100, 260)).piece_colors()
	PlayerColors.use(PlayerColors.EVERYONE)
	var set_colors: Array[Color] = []
	for i in 8:
		set_colors.append(PlayerColors.of_set(PlayerColors.RED_GREEN, i))
	check(not colors.is_empty(), "no pieces")
	for color in colors:
		check(color in set_colors, "%s is no color of the set" % color)
	var used := {}
	for color in colors:
		used[color] = true
	eq(used.size(), 8, "colors in the ten letters")


func test_the_still_picture_is_made_once_and_shared() -> void:
	var made := [0]
	var real := TitleName.grab
	TitleName.grab = func(view: SubViewport) -> Image:
		made[0] += 1
		return Image.create_empty(view.size.x, view.size.y, false, Image.FORMAT_RGBA8)
	var first := _named(Rect2(0, 0, 640, 150))
	for i in 4:
		await tree.process_frame
	var second := _named(Rect2(0, 0, 640, 150))
	for i in 4:
		await tree.process_frame
	TitleName.grab = real
	eq(made[0], 1, "pictures made for two names of one size")
	first.pose(1.0)
	check(not first.is_one_picture(), "pieces while they fly")
	first.pose(TitleName.JOINED_S)
	second.pose(INF)
	check(first.is_one_picture() and second.is_one_picture(), "one picture once joined")
