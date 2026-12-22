## One screen the puzzle checker measures on.
extends RefCounted

const NO_SPLIT := -1.0

var name: String
var screen: Vector2i
var px_per_unit: float
var split_scale: float
## False when the game found no zoom for the puzzle on this screen and would draw the whole board instead.
var holds_every_deal := true


func _init(layout_name: String, screen_px: Vector2i, scale: float, split: float = NO_SPLIT) -> void:
	name = layout_name
	screen = screen_px
	px_per_unit = scale
	split_scale = split
