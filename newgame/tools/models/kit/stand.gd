## The round stand every finished picture has, as the windmill's: a thick ring in the winner's color with grass on it.
## Its top edge is at y = 0 and its foot 4.6 below; the caller sets the mesher's part to the stand's ("extra").
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")

## The pale green the grass's green is mixed toward.
const PALE_GRASS := Color("#B9DDA8")


## The ring and the grass, open in the middle (radius 9) where a wide model covers it.
static func ring_and_grass(m: Mesher) -> void:
	var wood := Palette.TIMBER
	var grass := _grass()
	m.accent = 1.0
	m.lathe([Vector2(23.9, -4.6), Vector2(24.6, -3.9), Vector2(24.6, -0.6)], [wood], 36)
	m.accent = 1.22
	m.lathe([Vector2(24.6, -0.6), Vector2(23.9, 0.1), Vector2(21.9, 0.1)], [wood.lightened(0.18)], 36)
	m.accent = 0.0
	# The grass's edge is in the ring's shade: a lighter one reads as a pale rim between a colored ring and the grass.
	m.lathe([Vector2(21.9, 0.1), Vector2(21.6, 0.5), Vector2(9.0, 0.5)], [grass.darkened(0.18), grass], 36)


## Closes the middle, for a model that does not cover it.
static func grass_middle(m: Mesher) -> void:
	m.lathe([Vector2(9.0, 0.5), Vector2(0.0, 0.5)], [_grass()], 18)


static func _grass() -> Color:
	return Palette.GREEN.lerp(PALE_GRASS, 0.55)
