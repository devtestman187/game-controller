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
## The happy face's eyes are arches, from their middle out to each end and down, drawn with a round brush.
const ARCH_Y := 70.0
const ARCH_HALF := Vector2(9, 9)
const ARCH_BRUSH := 3.2
## The plain face's smile: its lowest point, half its width, how far the corners rise, and its round brush.
const SMILE := Vector2(64, 97)
const SMILE_HALF := 10
const SMILE_RISE := 7.0
const SMILE_BRUSH := 3.0
## Its open mouth is the lower half of an oval, large enough to read in a ranking row, with the tongue at the bottom.
const OPEN_MOUTH := Vector2(64, 87)
const OPEN_RADIUS := Vector2(20, 19)
const TONGUE := Vector2(64, 98)
const TONGUE_RADIUS := Vector2(11, 7)
const TONGUE_PINK := Color("#f28b8b")


## Every picture painted so far, by what it shows: a handful of colors and hats, so it stays small.
static var _painted: Dictionary[String, Texture2D] = {}


## Drops the kept pictures, so that a test sees what gets painted from then on.
static func forget() -> void:
	_painted.clear()


static func kept() -> int:
	return _painted.size()


## The head, painted the first time and the same picture after that. `happy` is the face with laughing eyes and an
## open mouth.
static func paint(color: Color, hat: String, happy := false) -> Texture2D:
	var key := "%s %s %s" % [color.to_html(), hat, happy]
	if not _painted.has(key):
		_painted[key] = _new_picture(color, hat, happy)
	return _painted[key]


static func _new_picture(color: Color, hat: String, happy: bool) -> Texture2D:
	var image := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var deep := color.darkened(0.2)
	# Ears sit behind the head; the other hats lie on it.
	if hat == "ears":
		for x: float in [30.0, 98.0]:
			_part(image, Vector2(x, 36), Vector2(18, 22), deep)
	_part(image, FACE, Vector2.ONE * FACE_RADIUS, color)
	_oval(image, FACE, Vector2.ONE * SKIN_RADIUS, color.lightened(0.45))
	if happy:
		_laugh(image)
	else:
		for x: float in [50.0, 78.0]:
			_oval(image, Vector2(x, 75), Vector2(5, 7), Style.INK)
		_smile(image)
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


static func _smile(image: Image) -> void:
	for i in range(-SMILE_HALF, SMILE_HALF + 1):
		var along := float(i) / SMILE_HALF
		_oval(image, SMILE + Vector2(i, -along * along * SMILE_RISE), Vector2.ONE * SMILE_BRUSH, Style.INK)


static func _laugh(image: Image) -> void:
	var steps := int(ARCH_HALF.x)
	for x: float in [50.0, 78.0]:
		for i in range(-steps, steps + 1):
			var at := Vector2(x + i, ARCH_Y + absf(i) / steps * ARCH_HALF.y)
			_oval(image, at, Vector2.ONE * ARCH_BRUSH, Style.INK)
	_oval(image, OPEN_MOUTH, OPEN_RADIUS, Style.INK, OPEN_MOUTH.y)
	_oval(image, TONGUE, TONGUE_RADIUS, TONGUE_PINK)


# An oval with the ink line round it.
static func _part(image: Image, middle: Vector2, radius: Vector2, color: Color) -> void:
	_oval(image, middle, radius + Vector2.ONE * LINE, Style.INK)
	_oval(image, middle, radius, color)


# Painted over what is there, its edge softened over one point; nothing above `top`.
static func _oval(image: Image, middle: Vector2, radius: Vector2, color: Color, top := 0.0) -> void:
	var from := Vector2i((middle - radius).max(Vector2(0.0, top)).floor()).maxi(0)
	var to := Vector2i((middle + radius).ceil()).mini(SIDE - 1)
	var thin := minf(radius.x, radius.y)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var d := ((Vector2(x, y) + Vector2(0.5, 0.5) - middle) / radius).length()
			var cover := clampf((1.0 - d) * thin + 0.5, 0.0, 1.0)
			if cover > 0.0:
				image.set_pixel(x, y, image.get_pixel(x, y).blend(Color(color, cover)))
