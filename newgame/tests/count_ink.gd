## Where a one-line label's ink is on the screen, read from the glyphs' own pixels: what a child sees, not the box of
## the line.
extends RefCounted

## The box round every inked pixel of `label`'s text, in the screen's px.
static func box(label: Label) -> Rect2:
	var ts := TextServerManager.get_primary_interface()
	var font := label.get_theme_font("font")
	var px := label.get_theme_font_size("font_size")
	var out := Rect2()
	var first := true
	for i in label.text.length():
		# A space has no picture to read, and asking for one is an engine error.
		if label.text[i] == " ":
			continue
		var line := TextLine.new()
		line.add_string(label.text[i], font, px)
		for glyph: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
			var rid: RID = glyph.font_rid
			var index: int = glyph.index
			var size := Vector2i(px, 0)
			ts.font_render_glyph(rid, size, index)
			var image := ts.font_get_texture_image(rid, size, ts.font_get_glyph_texture_idx(rid, size, index))
			var ink := image.get_region(Rect2i(ts.font_get_glyph_uv_rect(rid, size, index))).get_used_rect()
			if not ink.has_area():
				continue
			var line_at := label.get_character_bounds(i).position
			var at := line_at + Vector2(0, font.get_ascent(px)) + ts.font_get_glyph_offset(rid, size, index)
			var seen := Rect2(label.get_global_rect().position + at + Vector2(ink.position), Vector2(ink.size))
			out = seen if first else out.merge(seen)
			first = false
	return out

