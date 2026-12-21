## Kid readability (readers from age 6). Walks a scene's visible Labels and Buttons and reports, by node name:
## text under the floor (phone: 14 px, small labels 12 px; TV and tablet: 2.5% and 2% of height), contrast under
## 4.5:1, more than 2 lines, cut-off text and text outside the screen. Sizes are logical px: mount the scene in a
## viewport of the logical size. A small label is a node with metadata "small_label" (place names, seat badges).
## A background is a ColorRect, Panel or PanelContainer drawn earlier that holds the whole text.
extends RefCounted

const PHONE_UNDER_HEIGHT := 600.0


## Returns {"faults": Array[String], "seen": int (texts looked at)}.
static func check(root: Node, screen: Vector2) -> Dictionary:
	var state := {"faults": [] as Array[String], "seen": 0, "backs": [], "screen": screen,
		"three_d": root is Camera3D or not root.find_children("*", "Camera3D", true, false).is_empty()}
	_walk(root, state)
	return {"faults": state.faults, "seen": state.seen}


static func _walk(node: Node, state: Dictionary) -> void:
	if (node is CanvasItem or node is CanvasLayer or node is Node3D) and not node.visible:
		return
	if node is ColorRect:
		state.backs.append([node.get_global_rect(), _tinted(node, node.color)])
	elif node is Panel or node is PanelContainer:
		var box := (node as Control).get_theme_stylebox("panel") as StyleBoxFlat
		if box != null and box.draw_center:
			state.backs.append([node.get_global_rect(), _tinted(node, box.bg_color)])
	elif (node is Label or node is Button) and node.text != "":
		_check_text(node, state)
	elif node is RichTextLabel:
		state.faults.append("%s: RichTextLabel is not measured, use Label" % node.name)
	for child in node.get_children():
		_walk(child, state)


static func _check_text(c: Control, state: Dictionary) -> void:
	state.seen += 1
	var screen: Vector2 = state.screen
	var phone := screen.y < PHONE_UNDER_HEIGHT
	var floor_px := (14.0 if phone else screen.y * 0.025)
	if c.has_meta("small_label"):
		floor_px = 12.0 if phone else screen.y * 0.02
	var font := c.get_theme_font("font")
	var size := c.get_theme_font_size("font_size")
	var px: float = size * c.get_global_transform().get_scale().y
	var box := c.get_global_rect()
	var need := font.get_multiline_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var lines: int = c.text.count("\n") + 1
	var cut := false
	if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF:
		lines = c.get_line_count()
		cut = c.get_visible_line_count() < lines or c.get_minimum_size().x > c.size.x + 0.5
	else:
		if c is Button:
			need += c.get_theme_stylebox("normal").get_minimum_size()
			cut = c.autowrap_mode != TextServer.AUTOWRAP_OFF
		else:
			cut = c.get_visible_line_count() < c.get_line_count()
		cut = cut or need.x > c.size.x + 0.5 or need.y > c.size.y + 0.5
	var parent := c.get_parent()
	while parent is Control:
		if parent.clip_contents and not parent.get_global_rect().grow(0.5).encloses(box):
			cut = true
		parent = parent.get_parent()

	var faults: Array[String] = []
	if px < floor_px - 0.01:
		faults.append("font %.1f px under %.1f" % [px, floor_px])
	if lines > 2:
		faults.append("%d lines" % lines)
	if cut:
		faults.append("clipped")
	if not Rect2(Vector2.ZERO, screen).grow(0.5).encloses(box):
		faults.append("off screen %s" % box)
	var contrast := _worst_contrast(c, box, state)
	if contrast < 0.0:
		faults.append("no background panel over 3D")
	elif contrast < 4.5:
		faults.append("contrast %.2f" % contrast)
	for f in faults:
		state.faults.append("%s: %s" % [c.name, f])


## The lowest contrast over the color states of the text; -1 when there is nothing to measure against.
static func _worst_contrast(c: Control, box: Rect2, state: Dictionary) -> float:
	var under: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	var found := false
	for b: Array in state.backs:
		if (b[0] as Rect2).grow(0.5).encloses(box):
			under = under.blend(b[1])
			found = true
	var states := [["font_color", ""]]
	if c is Button:
		states = [["font_color", "normal"], ["font_focus_color", "normal"], ["font_hover_color", "hover"],
			["font_pressed_color", "pressed"]]
	var worst := 21.0
	for s: Array in states:
		var bg := under
		var style: StyleBoxFlat = null
		if s[1] != "":
			style = c.get_theme_stylebox(s[1]) as StyleBoxFlat
		if style != null and style.draw_center:
			bg = under.blend(_tinted(c, style.bg_color))
		elif not found and state.three_d:
			return -1.0
		var fg := bg.blend(_tinted(c, c.get_theme_color(s[0])))
		var a := _lum(fg)
		var b := _lum(bg)
		worst = minf(worst, (maxf(a, b) + 0.05) / (minf(a, b) + 0.05))
	return worst


## The color as drawn, after the node's and its parents' modulate.
static func _tinted(item: CanvasItem, color: Color) -> Color:
	var out := color * item.self_modulate
	var n: Node = item
	while n is CanvasItem:
		out *= (n as CanvasItem).modulate
		n = n.get_parent()
	return out


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)
