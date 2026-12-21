## The race HUD over the plaza: the leader's lap, the 8 heads in place order and one line of placeholder text.
extends CanvasLayer

const Style := preload("res://scripts/style.gd")

var board := ColorRect.new()
var lap_label: Label
var line_label: Label
## Left to right: first place first.
var heads: Array[Head] = []

var _faces: Array[Texture2D] = []


## One head of the strip: a picture painted once, so the strip costs few draws.
class Head extends TextureRect:
	var car := -1


func _init(colors: Array[Color]) -> void:
	for color in colors:
		_faces.append(_face(color))
	board.name = "Board"
	board.color = Style.PAPER
	add_child(board)
	lap_label = _text("Lap", "Lap 1", Style.title_font())
	for i in colors.size():
		var head := Head.new()
		head.name = "Head%d" % i
		head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(head)
		heads.append(head)
	line_label = _text("Line", "Go, go, go!", Style.number_font())


func show_race(lap: int, places: Array[int]) -> void:
	lap_label.text = "Lap %d" % lap
	for i in places.size():
		var head := heads[i]
		if head.car == places[i]:
			continue
		head.car = places[i]
		head.texture = _faces[places[i]]


## Sizes are shares of the screen height; a head is never under 32 px.
func layout(screen: Vector2, center: Vector2) -> void:
	var head := maxf(roundf(screen.y * 0.07), 32.0)
	var gap := roundf(head * 0.15)
	var width := heads.size() * (head + gap) + gap
	for label: Label in [lap_label, line_label]:
		label.add_theme_font_size_override("font_size", int(screen.y * 0.05))
	var lap_high := lap_label.get_minimum_size().y
	var line_high := line_label.get_minimum_size().y
	board.size = Vector2(width, lap_high + head + line_high + gap * 2.0)
	board.position = (center - board.size * 0.5).round()
	lap_label.position = board.position
	lap_label.size = Vector2(width, lap_high)
	for i in heads.size():
		heads[i].size = Vector2(head, head)
		heads[i].position = board.position + Vector2(gap + i * (head + gap), lap_high + gap)
	line_label.position = board.position + Vector2(0, lap_high + head + gap * 2.0)
	line_label.size = Vector2(width, line_high)


## A round face in the player's color: a ring, two eyes and a smile.
static func _face(color: Color) -> Texture2D:
	var side := 128
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var r := side * 0.5
	for y in side:
		for x in side:
			# The point, with (0, 0) in the middle and 1 at the rim.
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / r - Vector2.ONE
			var d := p.length()
			var out := color if d > 0.78 else color.lightened(0.45)
			var eye := Vector2(absf(p.x) - 0.28, p.y + 0.1).length() < 0.13
			var smile := p.y > 0.18 and absf((p - Vector2(0, 0.12)).length() - 0.3) < 0.055
			if eye or smile:
				out = Style.INK
			out.a = clampf((1.0 - d) * r, 0.0, 1.0)
			image.set_pixel(x, y, out)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _text(node_name: String, text: String, font: Font) -> Label:
	var label := Style.label(text, font, 16)
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label
