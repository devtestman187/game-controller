## One piece turned to a start angle, with its boxes: they do not depend on the tray, so each is worked out once.
extends RefCounted

const Outline := preload("res://scripts/shape/shape_outline.gd")

var angle_deg: float
## [left, top, width, height] in 64-bit floats, which the rows are laid with.
var exact: PackedFloat64Array
var _outline: Outline
## Empty until asked for: the game's own deal never needs it.
var _box := Rect2()


func _init(outline: Outline, angle: float) -> void:
	_outline = outline
	angle_deg = angle
	exact = outline.exact_bounds(angle)


## The box around the turned piece, its center at the origin.
func box() -> Rect2:
	if not _box.has_area():
		_box = _outline.bounds(angle_deg)
	return _box
