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
## The tuft's three locks of hair, each a foot, a foot and a point. They grow from one spot and fan far apart, so that
## they do not read as a crown; the middle one last, so that it lies in front.
const TUFT: Array[PackedVector2Array] = [[Vector2(54, 38), Vector2(66, 30), Vector2(30, 14)],
	[Vector2(62, 30), Vector2(74, 38), Vector2(98, 14)], [Vector2(56, 34), Vector2(72, 34), Vector2(70, 3)]]
## The party hat's cone, the same way round, and its pompom. Stripes this high stay apart on a head shown small.
const PARTY: PackedVector2Array = [Vector2(36, 43), Vector2(92, 43), Vector2(64, 2)]
const PARTY_STRIPE := 8.0
const POMPOM := Vector2(64, 11)
const POMPOM_RADIUS := 8.0


## Every picture painted so far, by what it shows: a handful of colors and hats, so it stays small.
static var _painted: Dictionary[String, Texture2D] = {}


## Drops the kept pictures, so that a test sees what gets painted from then on.
static func forget() -> void:
	_painted.clear()


static func kept() -> int:
	return _painted.size()


## The head, painted the first time and the same picture after that. `happy` is the face with laughing eyes and an
## open mouth; `times` paints it that many times SIDE, for a head shown large.
static func paint(color: Color, hat: String, happy := false, times := 1) -> Texture2D:
	var key := "%s %s %s %d" % [color.to_html(), hat, happy, times]
	if not _painted.has(key):
		_painted[key] = _new_picture(color, hat, happy, times)
	return _painted[key]


## The shapes are given in points of SIDE; _oval and _spike stretch them to the picture's own size.
static func _new_picture(color: Color, hat: String, happy: bool, times: int) -> Texture2D:
	var image := Image.create_empty(SIDE * times, SIDE * times, false, Image.FORMAT_RGBA8)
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
		"tuft":
			for spike in TUFT:
				_spike(image, spike, Kit.WOOD, Kit.WOOD)
		"party":
			_spike(image, PARTY, deep, Kit.WHITE)
			_part(image, POMPOM, Vector2.ONE * POMPOM_RADIUS, Kit.WHITE)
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


# A triangle with the ink line round it, in bands of `color` and `stripe` from its first foot up.
static func _spike(image: Image, points: PackedVector2Array, color: Color, stripe: Color) -> void:
	var stretch := float(image.get_width()) / SIDE
	var corners := Transform2D.IDENTITY.scaled(Vector2.ONE * stretch) * points
	var edge := LINE * stretch
	var box := Rect2(corners[0], Vector2.ZERO).expand(corners[1]).expand(corners[2]).grow(edge + 1.0)
	var from := Vector2i(box.position.floor()).maxi(0)
	var to := Vector2i(box.end.ceil()).mini(image.get_width() - 1)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var at := Vector2(x, y) + Vector2(0.5, 0.5)
			var out := INF
			for i in 3:
				var near := Geometry2D.get_closest_point_to_segment(at, corners[i], corners[(i + 1) % 3])
				out = minf(out, at.distance_to(near))
			# Below 0 inside the triangle.
			if Geometry2D.point_is_inside_triangle(at, corners[0], corners[1], corners[2]):
				out = -out
			var line := clampf(edge + 0.5 - out, 0.0, 1.0)
			if line > 0.0:
				var band := int(floorf((corners[0].y - at.y) / (PARTY_STRIPE * stretch)))
				var fill := color if posmod(band, 2) == 0 else stripe
				var mixed := Style.INK.lerp(fill, clampf(0.5 - out, 0.0, 1.0))
				image.set_pixel(x, y, image.get_pixel(x, y).blend(Color(mixed, line)))


# Painted over what is there, its edge softened over one point; nothing above `top`.
static func _oval(image: Image, at: Vector2, size: Vector2, color: Color, above := 0.0) -> void:
	var stretch := float(image.get_width()) / SIDE
	var middle := at * stretch
	var radius := size * stretch
	var top := above * stretch
	var from := Vector2i((middle - radius).max(Vector2(0.0, top)).floor()).maxi(0)
	var to := Vector2i((middle + radius).ceil()).mini(image.get_width() - 1)
	var thin := minf(radius.x, radius.y)
	# Within this share of the radius a point is covered whole, so a row's middle is filled in one call: a large head
	# would otherwise be slow to paint.
	var whole := 1.0 - 0.5 / thin
	for y in range(from.y, to.y + 1):
		var down := (y + 0.5 - middle.y) / radius.y
		var half := radius.x * sqrt(maxf(whole * whole - down * down, 0.0))
		var first := maxi(ceili(middle.x - half - 0.5), from.x)
		var last := mini(floori(middle.x + half - 0.5), to.x) if half > 0.0 else first - 1
		if last >= first:
			image.fill_rect(Rect2i(first, y, last - first + 1, 1), color)
		var x := from.x
		while x <= to.x:
			if x == first and last >= first:
				x = last + 1
				continue
			var d := ((Vector2(x, y) + Vector2(0.5, 0.5) - middle) / radius).length()
			var cover := clampf((1.0 - d) * thin + 0.5, 0.0, 1.0)
			if cover > 0.0:
				image.set_pixel(x, y, image.get_pixel(x, y).blend(Color(color, cover)))
			x += 1
