## A driver's head for the big screen's flat parts: a face in the car's color with that driver's hat, painted once into
## a picture so that it costs one draw. The shapes follow speed_cars.gd's hats, so a head matches its car.
extends RefCounted

const Style := preload("res://scripts/style.gd")
const Kit := preload("res://scripts/speed_kit.gd")

const SIDE := 128
## The ink line round every part, so that white and pale parts show on the white card.
const LINE := 3.0
## The face leaves room above for the hat.
const FACE := Vector2(64, 76)
const FACE_RADIUS := 46.0
## Inside the ring of the car's color.
const SKIN_RADIUS := 36.0


static func paint(color: Color, hat: String) -> Texture2D:
	var image := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var deep := color.darkened(0.2)
	# Ears sit behind the head; the other hats lie on it.
	if hat == "ears":
		for x: float in [30.0, 98.0]:
			_part(image, Vector2(x, 36), Vector2(18, 22), deep)
	_part(image, FACE, Vector2.ONE * FACE_RADIUS, color)
	_oval(image, FACE, Vector2.ONE * SKIN_RADIUS, color.lightened(0.45))
	for x: float in [50.0, 78.0]:
		_oval(image, Vector2(x, 75), Vector2(5, 7), Style.INK)
	_oval(image, Vector2(64, 94), Vector2(12, 5), Style.INK)
	match hat:
		"antenna":
			_oval(image, Vector2(64, 24), Vector2(4, 12), Style.INK)
			_part(image, Vector2(64, 13), Vector2(10, 10), Kit.WHITE)
		"bow":
			for x: float in [44.0, 84.0]:
				_part(image, Vector2(x, 32), Vector2(20, 14), Kit.WHITE)
			_part(image, Vector2(64, 32), Vector2(8, 9), deep)
		"cap", "cap_side":
			# High on the head, the peak to one side: nothing runs across above the eyes like a brow.
			_part(image, Vector2(64, 32), Vector2(32, 18), deep)
			_part(image, Vector2(96, 42), Vector2(22, 7), deep)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


# An oval with the ink line round it.
static func _part(image: Image, middle: Vector2, radius: Vector2, color: Color) -> void:
	_oval(image, middle, radius + Vector2.ONE * LINE, Style.INK)
	_oval(image, middle, radius, color)


# Painted over what is there, its edge softened over one point.
static func _oval(image: Image, middle: Vector2, radius: Vector2, color: Color) -> void:
	var from := Vector2i((middle - radius).floor()).maxi(0)
	var to := Vector2i((middle + radius).ceil()).mini(SIDE - 1)
	var thin := minf(radius.x, radius.y)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var d := ((Vector2(x, y) + Vector2(0.5, 0.5) - middle) / radius).length()
			var cover := clampf((1.0 - d) * thin + 0.5, 0.0, 1.0)
			if cover > 0.0:
				image.set_pixel(x, y, image.get_pixel(x, y).blend(Color(color, cover)))
