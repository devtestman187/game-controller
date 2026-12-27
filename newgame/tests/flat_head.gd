## The flat head a page is to show, for tests: the animals are written out here, so that a page is not judged by its
## own way of choosing one.
extends RefCounted

const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const Look := preload("res://scripts/toys/head_picture_look.gd")

## A new toy's animal, by its color's number.
const ANIMALS: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]


## The head in `color` (gray while away) of the toy of this color number with this hat. "ears" is the old name of a bear
## with no hat.
static func of(color: Color, number: int, hat := "none", happy := false, times := 1) -> Texture2D:
	var animal := "bear" if hat == "ears" else ANIMALS[number]
	return HeadPicture.paint(color, Look.new(animal, "smile", hat), happy, times)


## The ring of the player's color at the head's foot: from below, the first solid point that is not the ink line, and
## then two further in, past the softened edge between the two.
static func ring(picture: Texture2D) -> Color:
	if picture == null:
		return Color.BLACK
	var image := picture.get_image()
	var middle := image.get_width() / 2
	for y in range(image.get_height() - 1, 2, -1):
		var color := image.get_pixel(middle, y)
		if color.a > 0.99 and color.get_luminance() > 0.2:
			return image.get_pixel(middle, y - 2)
	return Color.BLACK
