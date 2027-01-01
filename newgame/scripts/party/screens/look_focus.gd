## How a remote or a pad walks the picking page: along the tabs and along the rows of tiles, down from a tab into its
## sheet and from the sheet's foot to "Done", with "Change name" left of both. Rows stop at their ends.
extends RefCounted

const Focus := preload("res://scripts/party/screens/party_focus.gd")
const Cell := preload("res://scripts/party/screens/look_cell.gd")
const Sheet := preload("res://scripts/party/screens/look_sheet.gd")

var tabs: Array[Control] = []
## The open sheet's tiles, taken ones too, and which of them is chosen.
var cells: Array[Cell] = []
var chosen := 0
var open_tab := 0
var rename: Control
var done: Control


func link() -> void:
	var rows := _rows()
	var home := _nearest(rows[0], chosen % Sheet.COLUMNS)
	if not cells[chosen].disabled:
		home = cells[chosen]
	for i in tabs.size():
		var left: Control = rename if i == 0 else tabs[i - 1]
		Focus.neighbors(tabs[i], left, tabs[i], tabs[mini(i + 1, tabs.size() - 1)], home)
	for r in rows.size():
		var row := rows[r]
		for i in row.size():
			var column: int = cells.find(row[i]) % Sheet.COLUMNS
			var up: Control = tabs[open_tab] if r == 0 else _nearest(rows[r - 1], column)
			var down: Control = done if r == rows.size() - 1 else _nearest(rows[r + 1], column)
			var left: Control = rename if i == 0 else row[i - 1]
			var right: Control = row[mini(i + 1, row.size() - 1)]
			Focus.neighbors(row[i], left, up, right, down)
	Focus.neighbors(rename, rename, home, done, rename)
	Focus.neighbors(done, rename, home, done, done)
	_tab_order(rows)


# The rows of tiles a focus can rest on; a row of taken colors only is left out.
func _rows() -> Array[Array]:
	var out: Array[Array] = []
	for first in range(0, cells.size(), Sheet.COLUMNS):
		var row: Array[Control] = []
		for cell: Cell in cells.slice(first, first + Sheet.COLUMNS):
			if not cell.disabled:
				row.append(cell)
		if not row.is_empty():
			out.append(row)
	return out


func _nearest(row: Array, column: int) -> Control:
	var best: Control = row[0]
	var far := Sheet.COLUMNS
	for cell: Cell in row:
		var away := absi(cells.find(cell) % Sheet.COLUMNS - column)
		if away < far:
			far = away
			best = cell
	return best


# The keyboard's Tab key, through everything in reading order.
func _tab_order(rows: Array[Array]) -> void:
	var order: Array[Control] = []
	order.append_array(tabs)
	for row in rows:
		order.append_array(row)
	order.append(done)
	order.append(rename)
	Focus.ring(order)
