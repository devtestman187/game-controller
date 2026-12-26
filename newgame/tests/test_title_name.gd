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
	# The picture is made a part a picture of the screen.
	for i in 40:
		if first.is_ready() and second.is_ready():
			break
		await tree.process_frame
	TitleName.grab = real
	eq(made[0], 1, "pictures made for two names of one size")
	first.pose(1.0)
	check(not first.is_one_picture(), "pieces while they fly")
	first.pose(TitleName.JOINED_S)
	second.pose(INF)
	check(first.is_one_picture() and second.is_one_picture(), "one picture once joined")


## Stands in for the picture read back, as the headless runner draws nothing, and waits until the name has it.
func _pictured(rect: Rect2) -> TitleName:
	var real := TitleName.grab
	TitleName.grab = func(view: SubViewport) -> Image:
		return Image.create_empty(view.size.x, view.size.y, false, Image.FORMAT_RGBA8)
	var out := _named(rect)
	for i in 40:
		if out.is_ready():
			break
		await tree.process_frame
	TitleName.grab = real
	return out


## Every node under `of` that puts something on the screen; a bare Node2D only holds others.
func _drawn(of: Node) -> Array[CanvasItem]:
	var out: Array[CanvasItem] = []
	for child in of.get_children():
		var item := child as CanvasItem
		if item == null or not item.visible:
			continue
		if item.get_class() != "Node2D" or item.get_script() != null:
			out.append(item)
		out.append_array(_drawn(item))
	return out


func test_the_flying_pieces_are_quads_of_one_picture_with_one_material() -> void:
	var sign := await _pictured(Rect2(0, 0, 700, 170))
	sign.pose(1.0)
	var others := 0
	var textures := {}
	var materials := {}
	for item in _drawn(sign):
		var quad := item as Sprite2D
		if quad == null:
			others += 1
			continue
		textures[quad.texture] = true
		materials[quad.material] = true
	eq(others, 0, "nodes drawing shapes of their own while it flies")
	eq(textures.size(), 1, "pictures the quads are cut from")
	eq(materials.size(), 1, "materials of the quads")


func test_the_name_is_not_ready_without_its_picture() -> void:
	var sign := _named(Rect2(0, 0, 710, 170))
	for i in 12:
		await tree.process_frame
	check(not sign.is_ready(), "ready though no picture could be read")


func test_no_piece_in_the_air_is_stretched_far_past_its_picture() -> void:
	var sign := await _pictured(Rect2(0, 0, 700, 170))
	var quads := 0
	var most := 0.0
	for k in range(2, 20):
		sign.pose(k * 0.1)
		for item in _drawn(sign):
			if item is Sprite2D:
				quads += 1
				most = maxf(most, (item as Sprite2D).global_transform.get_scale().x)
	check(quads > 0, "no quads")
	check(most <= 1.25, "a picture is stretched %.2f times" % most)


func test_a_landed_piece_lies_on_the_finished_pictures_pixels() -> void:
	var sign := await _pictured(Rect2(0, 0, 700, 170))
	sign.pose(1.5)
	var exact := 0
	for item in _drawn(sign):
		var quad := item as Sprite2D
		if quad == null:
			continue
		var t := quad.global_transform
		var corner := t * quad.offset - sign.global_position
		if t.x.distance_to(Vector2.RIGHT) < 0.001 and t.y.distance_to(Vector2.DOWN) < 0.001 \
				and corner.distance_to(corner.round()) < 0.01:
			exact += 1
	# The 8th piece leaves before 0.6 s, so it has landed and settled by 1.4 s: 8 pieces of 4 layers.
	check(exact >= 32, "quads lying texel on pixel at 1.5 s: %d" % exact)


func test_a_resize_keeps_the_pieces_until_the_new_picture_is_there() -> void:
	var sign := await _pictured(Rect2(0, 0, 700, 170))
	sign.lay_out(Rect2(0, 0, 900, 220))
	sign.pose(1.0)
	check(not sign.is_ready(), "ready with a picture of the old size")
	var quads := 0
	for item in _drawn(sign):
		quads += int(item is Sprite2D and (item as Sprite2D).texture != null)
	check(quads > 0, "nothing to see after the resize")


## A window pulled to many sizes keeps no pile of pictures for the run: the newest and the one still shown.
func test_old_sizes_are_let_go() -> void:
	for i in 3:
		var sign := await _pictured(Rect2(0, 0, 300 + i * 40, 90))
		check(sign.is_ready(), "made at size %d" % i)
	check(TitleName._kept.size() <= 1, "%d pictures kept" % TitleName._kept.size())
