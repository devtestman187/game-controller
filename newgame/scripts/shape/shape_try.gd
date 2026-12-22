## One drawing of every piece's start angle, laid in rows: tallest first, from the left. It can be laid in one tray
## after another.
extends RefCounted

const Turned := preload("res://scripts/shape/shape_turned.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")

## In the puzzle's order, as are the places.
var pieces: Array[Turned]
var _places := PackedVector2Array()
## The piece in each layer: the order the rows are filled in, which the tray does not change.
var _order: Array[int] = []


func _init(turned: Array[Turned]) -> void:
	pieces = turned
	_places.resize(pieces.size())
	_order = _tallest_first()


## Tallest first, equals in the puzzle's order, with the engine's own sort and find: a sort with a callable costs as
## much as all the boxes, over thousands of drawings.
func _tallest_first() -> Array[int]:
	var heights := PackedFloat64Array()
	for turned in pieces:
		heights.append(turned.exact[3])
	var sorted := heights.duplicate()
	sorted.sort()
	var out: Array[int] = []
	for k in range(sorted.size() - 1, -1, -1):
		var again := not out.is_empty() and sorted[k] == sorted[k + 1]
		out.append(heights.find(sorted[k], out[-1] + 1 if again else 0))
	return out


## Places the pieces in this tray and returns how far the rows stick out below it, or a piece wider than a row past
## its right side. It gives up, leaving the places half done, once that reaches "enough": such a drawing is not kept.
func lay(tray: Rect2, enough: float = INF) -> float:
	var left := tray.position.x + Constants.TRAY_GAP
	var right := tray.end.x - Constants.TRAY_GAP
	var bottom := tray.end.y - Constants.TRAY_GAP
	var x := left
	var y := tray.position.y + Constants.TRAY_GAP
	var row_height := 0.0
	var overflow := -INF
	for i in _order:
		var box := pieces[i].exact
		if x + box[2] > right and x > left:
			x = left
			y += row_height + Constants.TRAY_GAP
			row_height = 0.0
		overflow = maxf(overflow, maxf(y + box[3] - bottom, x + box[2] - right))
		if overflow >= enough:
			break
		# Past the bottom a piece overlaps the row above rather than leave the tray.
		var top := maxf(tray.position.y, minf(y, bottom - box[3]))
		_places[i] = Vector2(x - box[0], top - box[1])
		x += box[2] + Constants.TRAY_GAP
		row_height = maxf(row_height, box[3])
	return overflow


## The box around a piece where the last lay() put it, in field units.
func box_of(piece: int) -> Rect2:
	var out := pieces[piece].box()
	out.position += _places[piece]
	return out


## Writes each piece's place and layer, as the last lay() left them, into its lie.
func place(lies: Array[Lie]) -> void:
	for layer in _order.size():
		var i := _order[layer]
		lies[i].pos = _places[i]
		lies[i].layer = layer
