## What every party page shares: the paper, where the main and corner buttons go and how big their text is. Sizes are
## shares of the safe area, so they hold the readability floors on a phone and a TV alike.
extends RefCounted

const Style := preload("res://scripts/style.gd")
## The limits, never speed_log.gd's copy of one: that brings the race's rules with it, and the title reads this file.
const Limits := preload("res://scripts/limits.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Names := preload("res://scripts/party/party_names.gd")

## The one main button of a page is bottom center on every page, so a child always finds it in the same place.
const MAIN_WIDE := 0.42
const MAIN_HIGH := 0.2
const MAIN_BOTTOM := 0.05
const MAIN_TEXT := 0.08
## The flat button's words: "Next game", the longest of its three, keeps 6 % of the button free at each side.
const FLAT_TEXT := 0.064
## The small button in the top right corner; its gaps to the edges keep it off the page's title.
const CORNER_WIDE := 0.2
const CORNER_HIGH := 0.11
const CORNER_TOP := 0.03
const CORNER_SIDE := 0.02
const CORNER_TEXT := Style.CORNER_TEXT
## The text of a title between two corner buttons.
const TITLE_TEXT := 0.075
## The share of a box's width a name may take, so that its letters stay clear of the edge.
const NAME_WIDE := 0.9
## The font size names are measured at; the width grows with the size.
const MEASURE_PX := 100
const WIDEST_LETTER := "W"
## Frames and corners, as shares of the safe height like the text, so they look the same on every screen: the thin
## frame, the focus frame and the chosen card's frame, and the radius of a corner.
const EDGE_SHARE := 0.005
const FOCUS_SHARE := 0.021
const CHOSEN_SHARE := 0.018
const RADIUS_SHARE := 0.03
## The chosen card or choice: a warm fill and a thick edge, so it is told apart without the color too.
const CHOSEN_FILL := Color("ffe08a")
## Marks a button as its page's main one.
const MAIN_META := &"main"
## The words of the button that leads on from a game: after the last one there is no next game.
const NEXT_GAME := "Next game"
const GO_ON := "Continue"


## The words for the button after a game; `last` when it was the party's last.
static func onward_words(last: bool) -> String:
	return GO_ON if last else NEXT_GAME


static func paper() -> ColorRect:
	var back := ColorRect.new()
	back.name = "Paper"
	back.color = Style.PAPER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return back


static func button(node_name: String, words: String) -> Button:
	var b := Style.button(words)
	b.name = node_name
	return b


## A place for a head's picture, whole at any size; `smooth` for one shown much smaller than it is painted.
static func head_rect(node_name: String, smooth := false) -> TextureRect:
	var head := TextureRect.new()
	head.name = node_name
	head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if smooth:
		head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return head


## The page's one main button: filled in ink with white words, where the others are white.
static func main_button(node_name: String, words: String) -> Button:
	var b := button(node_name, words)
	make_main(b)
	return b


## Turns a button made elsewhere into its page's main one; frame() then fills it.
static func make_main(b: Button) -> void:
	b.set_meta(MAIN_META, true)
	for state: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color",
			"font_hover_pressed_color"]:
		b.add_theme_color_override(state, Style.CARD)


## "Test pages", on the title or in its Settings (device.gd).
static func test_pages_button() -> Button:
	return button("TestPages", "Test pages")


## The corner's "Pause": a finger's button only, so that a key's OK never pauses by chance.
static func pause_corner(node_name: String) -> Button:
	var b := button(node_name, "Pause")
	b.focus_mode = Control.FOCUS_NONE
	return b


## Every arrow and step leaves the focus on this button, the only one of its page that takes it.
static func keep_focus(b: Button) -> void:
	for side: String in ["left", "right", "top", "bottom"]:
		b.set("focus_neighbor_" + side, NodePath("."))
	b.focus_next = NodePath(".")
	b.focus_previous = NodePath(".")


## Greys a button out or brings it back. It can keep the focus while grey, so its focus frame turns grey too.
static func set_off(b: Button, off: bool) -> void:
	b.disabled = off
	(b.get_theme_stylebox("focus") as StyleBoxFlat).border_color = _focus_color(off)


static func edge_px(high: float) -> int:
	return maxi(roundi(high * EDGE_SHARE), 1)


static func radius_px(high: float) -> int:
	return roundi(high * RADIUS_SHARE)


## A filled card with a frame and the page's corners; high is the safe height.
static func box(fill: Color, edge: Color, width: int, high: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius_px(high))
	return s


## A round one with the thin frame, under a tick or as a color's swatch.
static func disc(fill: Color, radius: int, high: float) -> StyleBoxFlat:
	var s := box(fill, Style.INK, edge_px(high), high)
	s.set_corner_radius_all(radius)
	return s


## Gives a button its frames for this safe height.
static func frame(b: Button, high: float) -> void:
	var main := b.has_meta(MAIN_META)
	var live := box(Style.INK if main else Style.CARD, Style.INK, edge_px(high), high)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, live)
	b.add_theme_stylebox_override("disabled", box(Style.PAPER, Style.DISABLED_INK, edge_px(high), high))
	b.add_theme_stylebox_override("focus", focus_box(_focus_color(b.disabled), high))


## Gives a typing field the same frames as the buttons beside it, with what is typed clear of the round corner.
static func frame_field(field: LineEdit, high: float) -> void:
	var card := box(Style.CARD, Style.INK, edge_px(high), high)
	card.content_margin_left = radius_px(high)
	card.content_margin_right = radius_px(high)
	field.add_theme_stylebox_override("normal", card)
	field.add_theme_stylebox_override("focus", focus_box(Style.ACCENT, high))


## The remote's frame, drawn over a control without filling it.
static func focus_box(color: Color, high: float) -> StyleBoxFlat:
	var focus := box(Style.CARD, color, roundi(high * FOCUS_SHARE), high)
	focus.draw_center = false
	return focus


static func _focus_color(off: bool) -> Color:
	return Style.DISABLED_INK if off else Style.ACCENT


## Marks a placed button as the chosen one of its set, or takes the mark off.
static func mark(b: Button, chosen: bool, high: float) -> void:
	var edge := roundi(high * CHOSEN_SHARE) if chosen else edge_px(high)
	var shape := box(CHOSEN_FILL if chosen else Style.CARD, Style.INK, edge, high)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, shape)


## The font size at which these words take NAME_WIDE of this width.
static func name_px(words: String, wide: float) -> int:
	var need := Style.title_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, MEASURE_PX).x
	return int(wide * NAME_WIDE * MEASURE_PX / maxf(need, 1.0))


## The widest name there can be, for a text size that every name fits.
static func widest_name() -> String:
	return WIDEST_LETTER.repeat(Names.MAX_CHARS)


## Puts a button on its rectangle; text_share is the text's size as a share of the safe height.
static func place(b: Button, rect: Rect2, text_share: float, area: Rect2) -> void:
	frame(b, area.size.y)
	b.add_theme_font_size_override("font_size", int(area.size.y * text_share))
	b.position = rect.position
	b.size = rect.size


## The rows of a page's switches: one row on a phone; on a big screen one row each, except that "Data sharing" takes the
## last switch's row beside it, so it adds no row of its own when there is another switch.
static func switch_rows(shown: Array[Button], share: Button, phone: bool) -> Array[Array]:
	if phone:
		return [shown]
	var out: Array[Array] = []
	for b in shown:
		if b == share and not out.is_empty():
			out[-1].append(b)
		else:
			out.append([b])
	return out


static func main_rect(area: Rect2) -> Rect2:
	var size := Vector2(area.size.x * MAIN_WIDE, _finger(area.size.y * MAIN_HIGH))
	var top := area.end.y - area.size.y * MAIN_BOTTOM - size.y
	return Rect2(Vector2(area.get_center().x - size.x / 2.0, top), size)


## The flat button of the pages over the town, in the bottom right corner so that the towers grow into the room
## beside it. The houses' layout keeps the same place free.
static func flat_rect(area: Rect2) -> Rect2:
	return Layout.reserved(area.size, area)[1]


static func corner_rect(area: Rect2) -> Rect2:
	var size := Vector2(area.size.x * CORNER_WIDE, _finger(area.size.y * CORNER_HIGH))
	var left := area.end.x - area.size.x * CORNER_SIDE - size.x
	return Rect2(Vector2(left, area.position.y + area.size.y * CORNER_TOP), size)


## The corner button's place mirrored to the left, for a page that has two.
static func left_corner_rect(area: Rect2) -> Rect2:
	var right := corner_rect(area)
	return Rect2(Vector2(area.position.x + area.size.x * CORNER_SIDE, right.position.y), right.size)


## The title of a page with a corner button: in the middle of the page, on that button's line.
static func place_title(title: Label, area: Rect2, corner: Rect2) -> void:
	title.add_theme_font_size_override("font_size", int(area.size.y * TITLE_TEXT))
	Style.fit(title)
	title.position = Vector2(area.get_center().x - title.size.x / 2.0, corner.get_center().y - title.size.y / 2.0)


## A centered line of a page, in the title font.
static func line(node_name: String, words: String) -> Label:
	var l := Style.label(words, Style.title_font(), 16)
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Writes new words on a label, which hides while it has none. False, and nothing touched, where they stand already.
static func write(l: Label, words: String) -> bool:
	if l.text == words:
		return false
	l.text = words
	l.visible = words != ""
	return true


## Puts a line `top` shares down the safe area, `wide` shares of its width and centered, so that new words stay in the
## middle without being placed again.
static func place_line(l: Label, area: Rect2, top: float, px: int, wide := 1.0) -> void:
	l.add_theme_font_size_override("font_size", px)
	l.position = Vector2(area.position.x + area.size.x * (1.0 - wide) / 2.0, floorf(area.position.y + area.size.y * top))
	l.size = Vector2(area.size.x * wide, ceilf(l.get_theme_font("font").get_height(px)))


## A height no lower than a finger can hit.
static func _finger(high: float) -> float:
	return maxf(high, Limits.MIN_TOUCH_PX)
