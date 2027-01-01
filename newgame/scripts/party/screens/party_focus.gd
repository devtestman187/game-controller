## How a remote, a pad or a keyboard goes from button to button on the party's pages. A page says only its own shape.
## A neighbor that is the control itself is an edge that stops.
extends RefCounted


static func neighbors(from: Control, left: Control, up: Control, right: Control, down: Control) -> void:
	from.focus_neighbor_left = from.get_path_to(left)
	from.focus_neighbor_top = from.get_path_to(up)
	from.focus_neighbor_right = from.get_path_to(right)
	from.focus_neighbor_bottom = from.get_path_to(down)


## The Tab key goes through these in order and round.
static func ring(order: Array[Control]) -> void:
	for i in order.size():
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[i - 1])


## Lines of buttons, top to bottom: left and right stop at a line's ends, up and down go to the nearest of the next
## line; up into the top line is always `home`. Returns them all in reading order, for ring().
static func lines(rows: Array[Array], home: Control) -> Array[Control]:
	var all: Array[Control] = []
	for row: Array in rows:
		all.append_array(row)
	for r in rows.size():
		var row: Array = rows[r]
		for c in row.size():
			var b: Control = row[c]
			var over: Control = b if r == 0 else (home if r == 1 else nearest(b, rows[r - 1]))
			var under: Control = b if r == rows.size() - 1 else nearest(b, rows[r + 1])
			var left: Control = row[maxi(c - 1, 0)]
			var right: Control = row[mini(c + 1, row.size() - 1)]
			neighbors(b, left, over, right, under)
	return all


## The one of `row` whose middle is nearest to that of `from`, left to right.
static func nearest(from: Control, row: Array) -> Control:
	var x := from.get_global_rect().get_center().x
	var best: Control = row[0]
	for b: Control in row:
		if absf(b.get_global_rect().get_center().x - x) < absf(best.get_global_rect().get_center().x - x):
			best = b
	return best


## One column: up and down go through it and stop at the ends, left and right do nothing, Tab goes round.
static func column(order: Array[Control]) -> void:
	for i in order.size():
		neighbors(order[i], order[i], order[maxi(i - 1, 0)], order[i], order[mini(i + 1, order.size() - 1)])
	ring(order)
