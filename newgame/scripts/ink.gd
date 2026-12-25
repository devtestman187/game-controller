## Where a line's ink is, read from the glyphs' outlines: for what has to be centered or spaced as the eye sees it,
## and not by the line's box.
extends RefCounted

## The box round the glyphs' outlines of `text` at font size `px`, from the start of the line's baseline.
static func box(font: Font, text: String, px: int) -> Rect2:
	var server := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(text, font, px)
	var out := Rect2()
	var pen := 0.0
	var first := true
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var font_rid: RID = glyph.font_rid
		var glyph_px: int = glyph.font_size
		var index: int = glyph.index
		var outlines: Dictionary = server.font_get_glyph_contours(font_rid, glyph_px, index)
		var points: PackedVector3Array = outlines.points
		for point in points:
			var at := Vector2(pen + point.x, point.y)
			out = Rect2(at, Vector2.ZERO) if first else out.expand(at)
			first = false
		var advance: float = glyph.advance
		pen += advance
	return out
