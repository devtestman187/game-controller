## The engine's own start picture is the loading screen without its bar: the same paper, and the four faces at the same
## size and place on any screen, so that the one follows the other without a jump.
extends "res://tests/case.gd"

const Loading := preload("res://scripts/loading_screen.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Style := preload("res://scripts/style.gd")

## The TV, a tablet and a phone.
const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1600), Vector2i(956, 440)]
## A face's side, the gap between two and their top, as shares of the screen's height (loading_screen.gd's layout).
const FACE_HIGH := 0.18
const GAP := FACE_HIGH * 0.25
const TOP := 0.28
## The engine's "keep height": the picture as high as the screen, in the middle of it.
const KEEP_HEIGHT := 3


func test_the_engine_shows_our_picture_on_our_paper() -> void:
	eq(ProjectSettings.get_setting("application/boot_splash/show_image"), true, "a picture")
	eq(ProjectSettings.get_setting("application/boot_splash/bg_color"), Style.PAPER, "paper")
	eq(ProjectSettings.get_setting("application/boot_splash/stretch_mode"), KEEP_HEIGHT, "stretch")
	check(ResourceLoader.exists(_path()), "our own picture, not the engine's logo: '%s'" % _path())


# Scaled to the screen's height and centered, a face of the picture falls on the loading screen's face of that screen.
func test_the_loading_screen_has_its_faces_where_the_start_picture_has_them() -> void:
	for screen in SCREENS:
		var page := await _loading(screen)
		for seat in 4:
			var face := page.find_child("Face%d" % seat, true, false) as Control
			var want := _face(Vector2(screen), seat)
			var got := face.get_global_rect()
			check(got.position.distance_to(want.position) < 1.0 and absf(got.size.x - want.size.x) < 1.0,
				"face %d at %s: %s, want %s" % [seat, screen, got, want])


# A point on a face's ring of the player's color (23, 76 of the head's 128 points) and one of paper beside it.
func test_the_start_picture_has_the_four_faces_at_those_places() -> void:
	if not ResourceLoader.exists(_path()):
		check(false, "no picture")
		return
	var picture := (load(_path()) as Texture2D).get_image()
	picture.decompress()
	var size := Vector2(picture.get_size())
	check(size.x >= size.y * 0.9, "wide enough for the four faces: %s" % size)
	for seat in 4:
		var face := _face(size, seat)
		var ring := picture.get_pixelv(Vector2i(face.position + face.size * Vector2(23, 76) / 128.0))
		var ink := PlayerLook.of_seat(seat + 1).ink()
		check(_near(ring, ink), "face %d's ring: %s, want %s" % [seat, ring, ink])
		var beside := picture.get_pixelv(Vector2i(face.position + face.size * Vector2(6, 76) / 128.0))
		check(_near(beside, Style.PAPER), "paper beside face %d: %s" % [seat, beside])
	check(_near(picture.get_pixel(0, 0), Style.PAPER), "corner")
	check(_near(picture.get_pixelv(Vector2i(size * Vector2(0.5, 0.64))), Style.PAPER), "no bar")


static func _path() -> String:
	return str(ProjectSettings.get_setting("application/boot_splash/image", ""))


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.06


# Four faces and three gaps, in the middle of the width.
static func _face(screen: Vector2, seat: int) -> Rect2:
	var side := screen.y * FACE_HIGH
	var wide := side * 4.0 + screen.y * GAP * 3.0
	var left := (screen.x - wide) / 2.0 + (side + screen.y * GAP) * seat
	return Rect2(left, screen.y * TOP, side, side)


func _loading(size: Vector2i) -> Loading:
	var page := Loading.new()
	var vp := SubViewport.new()
	vp.size = size
	vp.add_child(page)
	tree.root.add_child(vp)
	_mounted.append(vp)
	await settle()
	return page
