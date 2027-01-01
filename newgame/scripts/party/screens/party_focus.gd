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


## One column: up and down go through it and stop at the ends, left and right do nothing, Tab goes round.
static func column(order: Array[Control]) -> void:
	for i in order.size():
		neighbors(order[i], order[i], order[maxi(i - 1, 0)], order[i], order[mini(i + 1, order.size() - 1)])
	ring(order)
