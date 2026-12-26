## The line a window run prints for looks_case.gd: the mean color (0 to 255 a channel) of named parts of a picture.
extends RefCounted


## parts: name -> Rect2i in the picture's pixels. Returns " name=r,g,b" for each, in their order; a box with no area or
## not wholly on the picture samples nothing and is left out, so that the comparison misses it.
static func line(picture: Image, parts: Dictionary) -> String:
	var out := ""
	for part: String in parts:
		var box: Rect2i = parts[part]
		if not box.has_area() or not Rect2i(Vector2i.ZERO, picture.get_size()).encloses(box):
			continue
		var sum := Vector3.ZERO
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var color := picture.get_pixel(x, y)
				sum += Vector3(color.r, color.g, color.b)
		var mean := sum * (255.0 / box.get_area())
		out += " %s=%d,%d,%d" % [part, roundi(mean.x), roundi(mean.y), roundi(mean.z)]
	return out
