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


# The iPhone app's cover before the engine is the same picture as a square over the safe height, in the middle of the
# safe width (GodotCoverView.swift). Each phone with its safe area: the sides are the same whichever way it is held.
func test_the_phone_apps_cover_has_its_faces_where_the_loading_screen_has_them() -> void:
	var phones: Array[Array] = [
		[Vector2i(667, 375), Rect2(0, 0, 667, 375)],
		[Vector2i(812, 375), Rect2(44, 0, 724, 354)],
		[Vector2i(844, 390), Rect2(47, 0, 750, 369)],
		[Vector2i(874, 402), Rect2(62, 0, 750, 381)],
		[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	]
	for phone in phones:
		var safe: Rect2 = phone[1]
		var page := await _loading(phone[0], safe)
		var square := Rect2(safe.get_center().x - safe.size.y / 2.0, safe.position.y, safe.size.y, safe.size.y)
		for seat in 4:
			var want := _face(square.size, seat)
			want.position += square.position
			var got := (page.find_child("Face%d" % seat, true, false) as Control).get_global_rect()
			check(got.position.distance_to(want.position) < 0.5 and absf(got.size.x - want.size.x) < 0.5,
				"face %d on %s: %s, want %s" % [seat, phone[0], got, want])


# The ring of the player's color at the head's foot, in the face's middle column (no ear or hat lies there on any
# animal), and paper in the face's lower left corner, which no head and no shadow reaches.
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
		var ink := PlayerLook.of_seat(seat + 1).ink()
		check(_ring_at_foot(picture, face, ink), "face %d has no %s ring at its foot" % [seat, ink])
		var corner := picture.get_pixelv(Vector2i(face.position + face.size * Vector2(3, 112) / 128.0))
		check(_near(corner, Style.PAPER), "paper beside face %d: %s" % [seat, corner])
	check(_near(picture.get_pixel(0, 0), Style.PAPER), "corner")
	check(_near(picture.get_pixelv(Vector2i(size * Vector2(0.5, 0.64))), Style.PAPER), "no bar")


static func _path() -> String:
	return str(ProjectSettings.get_setting("application/boot_splash/image", ""))


## Whether the color shows in the face's middle column, in the lowest quarter of its square.
static func _ring_at_foot(picture: Image, face: Rect2, color: Color) -> bool:
	var x := int(face.get_center().x)
	for y in range(int(face.position.y + face.size.y * 0.75), int(face.end.y)):
		if _near(picture.get_pixel(x, y), color):
			return true
	return false


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.06


# Four faces and three gaps, in the middle of the width.
static func _face(screen: Vector2, seat: int) -> Rect2:
	var side := screen.y * FACE_HIGH
	var wide := side * 4.0 + screen.y * GAP * 3.0
	var left := (screen.x - wide) / 2.0 + (side + screen.y * GAP) * seat
	return Rect2(left, screen.y * TOP, side, side)


func _loading(size: Vector2i, safe: Variant = null) -> Loading:
	var page := Loading.new()
	page.safe = safe
	var vp := SubViewport.new()
	vp.size = size
	vp.add_child(page)
	tree.root.add_child(vp)
	_mounted.append(vp)
	await settle()
	return page
