## The player's own toy as a button, in "Play here": a press opens the picking page. It stands as high as Start in the
## bottom left corner, on the lobby and on setup.
extends RefCounted

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

## The toy's share of its frame left free on each side, and how many times a head's size it is painted.
const INSET := 0.08
const PAINT_TIMES := 2
## The frame's text size, as a share of the safe height; the button has no words, but its frame is drawn to it.
const TEXT := 0.075


static func make() -> Button:
	var toy := Parts.button("MyHead", "")
	var head := TextureRect.new()
	head.name = "Head"
	head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toy.add_child(head)
	return toy


static func show_look(toy: Button, look: PlayerLook) -> void:
	var head: TextureRect = toy.get_node("Head")
	head.texture = Face.paint(look.ink(), CarParts.worn(look.drawn_hat()), false, PAINT_TIMES)


static func place(toy: Button, area: Rect2) -> void:
	var start := Parts.main_rect(area)
	var side := start.size.y
	var at := Vector2(area.position.x + area.size.x * Parts.CORNER_SIDE, start.position.y)
	Parts.place(toy, Rect2(at, Vector2(side, side)), TEXT, area)
	var head: TextureRect = toy.get_node("Head")
	head.position = Vector2.ONE * side * INSET
	head.size = Vector2.ONE * side * (1.0 - INSET * 2.0)
