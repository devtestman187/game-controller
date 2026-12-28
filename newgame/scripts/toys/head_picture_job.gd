## One head's picture while it is being painted: in level bands, each on its own, so that a large head can be painted
## a little at a time and in any order.
extends RefCounted

const Shape := preload("res://scripts/toys/head_picture_shape.gd")
const Raster := preload("res://scripts/toys/head_picture_raster.gd")

## Rows of a large picture in one band: small enough that a band takes a few ms at most.
const BAND := 5
## The bands of a head at its own size: as one it took up to 8.2 ms on a busy PC, and more bands cost more in all.
const OWN_SIZE_BANDS := 2

var _parts: Array[Shape] = []
var _side: int
var _band: int
var _bands: Array[Image] = []


## The parts in points of `side`, painted `times` as large. A head at its own size is cut into `own_bands`, for who
## has less than a few ms to give.
func _init(parts: Array[Shape], side: int, times: int, own_bands := OWN_SIZE_BANDS) -> void:
	_side = side * times
	_band = ceili(float(side) / own_bands) if times == 1 else BAND
	_bands.resize(ceili(float(_side) / _band))
	for part in parts:
		var large := Shape.new()
		large.color = part.color
		large.radius = part.radius * times
		large.points = Transform2D.IDENTITY.scaled(Vector2.ONE * times) * part.points
		_parts.append(large)


func bands() -> int:
	return _bands.size()


func is_painted(band: int) -> bool:
	return _bands[band] != null


func paint_band(band: int) -> void:
	if is_painted(band):
		return
	var top := band * _band
	var image := Image.create_empty(_side, mini(_band, _side - top), false, Image.FORMAT_RGBA8)
	for part in _parts:
		Raster.fill(image, part, top)
	_bands[band] = image


## The whole picture; paints what is still missing.
func picture() -> Texture2D:
	var image := Image.create_empty(_side, _side, false, Image.FORMAT_RGBA8)
	for band in _bands.size():
		paint_band(band)
		image.blit_rect(_bands[band], Rect2i(Vector2i.ZERO, _bands[band].get_size()), Vector2i(0, band * _band))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
