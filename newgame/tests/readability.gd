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
	if (node is CanvasItem or node is CanvasLayer or node is Node3D) and node.get("visible") == false:
		return
	var backs: Array = state.backs
	var faults: Array[String] = state.faults
	var panel := node as Control
	if node is ColorRect:
		backs.append([panel.get_global_rect(), _tinted(panel, (node as ColorRect).color)])
	elif node is Panel or node is PanelContainer:
		var box := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if box != null and box.draw_center:
			backs.append([panel.get_global_rect(), _tinted(panel, box.bg_color)])
	elif (node is Label or node is Button) and node.get("text") != "":
		_check_text(panel, state)
	elif node is RichTextLabel:
		faults.append("%s: RichTextLabel is not measured, use Label" % node.name)
	for child in node.get_children():
		_walk(child, state)


static func _check_text(c: Control, state: Dictionary) -> void:
	state.seen += 1
	var screen: Vector2 = state.screen
	var phone := screen.y < PHONE_UNDER_HEIGHT
	var floor_px := (14.0 if phone else screen.y * 0.025)
	if c.has_meta("small_label"):
		floor_px = 12.0 if phone else screen.y * 0.02
	var px: float = c.get_theme_font_size("font_size") * c.get_global_transform().get_scale().y
	var box := c.get_global_rect()
	var fit := _lines_and_cut(c)
	var lines: int = fit.lines
	var cut: bool = fit.cut or _cut_by_a_parent(c, box)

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
	var all: Array[String] = state.faults
	for f in faults:
		all.append("%s: %s" % [c.name, f])


## {"lines": int, "cut": bool}: how many lines the text takes, and whether its own box cuts it off.
static func _lines_and_cut(c: Control) -> Dictionary:
	var label := c as Label
	if label != null and label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		var wrapped := label.get_line_count()
		return {"lines": wrapped, "cut": label.get_visible_line_count() < wrapped
			or label.get_minimum_size().x > label.size.x + 0.5}
	var text: String = c.get("text")
	var need := c.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		c.get_theme_font_size("font_size"))
	var cut := false
	var button := c as Button
	if button != null:
		need += button.get_theme_stylebox("normal").get_minimum_size()
		cut = button.autowrap_mode != TextServer.AUTOWRAP_OFF
	else:
		cut = label.get_visible_line_count() < label.get_line_count()
	return {"lines": text.count("\n") + 1, "cut": cut or need.x > c.size.x + 0.5 or need.y > c.size.y + 0.5}


static func _cut_by_a_parent(c: Control, box: Rect2) -> bool:
	var parent := c.get_parent() as Control
	while parent != null:
		if parent.clip_contents and not parent.get_global_rect().grow(0.5).encloses(box):
			return true
		parent = parent.get_parent() as Control
	return false


## The lowest contrast over the color states of the text; -1 when there is nothing to measure against.
static func _worst_contrast(c: Control, box: Rect2, state: Dictionary) -> float:
	var under: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	var found := false
	for b: Array in state.backs:
		var back: Rect2 = b[0]
		if back.grow(0.5).encloses(box):
			under = under.blend(b[1])
			found = true
	var states := [["font_color", ""]]
	if c is Button and (c as Button).disabled:
		# A greyed button draws its text in the disabled color over its disabled box, not in the ink.
		states = [["font_disabled_color", "disabled"]]
	elif c is Button:
		states = [["font_color", "normal"], ["font_focus_color", "normal"], ["font_hover_color", "hover"],
			["font_pressed_color", "pressed"]]
	var worst := 21.0
	for s: Array in states:
		var bg := under
		var style: StyleBoxFlat = null
		if s[1] != "":
			style = c.get_theme_stylebox(s[1]) as StyleBoxFlat
		if _outlined(c):
			# A thick opaque outline is the letters' own background, over 3D too.
			bg = c.get_theme_color("font_outline_color")
		elif style != null and style.draw_center:
			bg = under.blend(_tinted(c, style.bg_color))
		elif not found and state.three_d:
			return -1.0
		var fg := bg.blend(_tinted(c, c.get_theme_color(s[0])))
		var a := _lum(fg)
		var b := _lum(bg)
		worst = minf(worst, (maxf(a, b) + 0.05) / (minf(a, b) + 0.05))
	return worst


## True for a label whose outline is opaque and at least a tenth of the font size (and 3 px).
static func _outlined(c: Control) -> bool:
	if not c is Label:
		return false
	var px := c.get_theme_font_size("font_size")
	return c.get_theme_color("font_outline_color").a >= 1.0 \
		and c.get_theme_constant("outline_size") >= maxi(3, int(px * 0.1))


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
