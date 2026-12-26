## The shelf's sums: the order of its cells, its columns and cell size, and the size of the picture in each cell. Every
## expected number is worked by hand from a 440 point high view: cells at most 74, pad 6, gap 4, between 8.
extends "res://tests/case.gd"

const Shelf := preload("res://scripts/shape/shape_shelf.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const NEAR := 0.05


func _puzzle(shapes: Array[String]) -> Puzzle:
	var list := PackedStringArray()
	for i in shapes.size():
		list.append('{"id": "p%d", "shape": %s, "color": "red", "at": [40, 30]}' % [i, shapes[i]])
	var text := '{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % ", ".join(list)
	var loader := Loader.new()
	var puzzle := loader.parse(text, "t")
	eq(loader.error, "", "test puzzle")
	return puzzle


## Two circles, two 2:1 planks (one stands upright) and a 3:1 post.
func _mixed() -> Puzzle:
	return _puzzle(['{"circle": 5}', '{"rect": [20, 10]}', '{"circle": 10}', '{"rect": [20, 40]}',
		'{"rect": [10, 30]}'])


func _squares(count: int) -> Puzzle:
	var shapes: Array[String] = []
	shapes.resize(count)
	shapes.fill('{"rect": [10, 10]}')
	return _puzzle(shapes)


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR, "%s: got %s, want %s" % [what, got, want])


## Circles first as p0 is one, the larger before the smaller; then the planks, the larger first; then the post.
func test_pieces_of_one_shape_stand_together_the_larger_first() -> void:
	eq(Shelf.order(_mixed()), [2, 0, 3, 1, 4] as Array[int], "order")


## 956 x 440 with a 21 point bottom inset leaves 413 high. 11 pieces: one column has 32.8 a cell, two have
## (413 - 12 - 5 * 4) / 6 = 63.5, so the shelf is 2 * 63.5 + 4 + 12 = 143 wide and the puzzle 100 x 20 gets
## (832 - 143 - 8) / 100 = 6.81 a unit.
func test_two_columns_when_one_cannot_hold_its_cells() -> void:
	var shelf := Shelf.of(_squares(11), Vector2(100, 20), Vector2(832, 413), 440.0, 440.0)
	eq(shelf.columns, 2, "columns")
	_near(shelf.cell, 63.5, "cell")
	_near(shelf.rect.size.x, 143.0, "width")
	_near(shelf.puzzle_scale, 6.81, "scale")
	eq(shelf.cells.size(), 11, "a cell a piece")


## 6 pieces: one column holds (413 - 12 - 20) / 6 = 63.5 and is narrower than two columns of 74, so it wins.
func test_one_column_when_its_puzzle_is_larger() -> void:
	var shelf := Shelf.of(_squares(6), Vector2(100, 20), Vector2(832, 413), 440.0, 440.0)
	eq(shelf.columns, 1, "columns")
	_near(shelf.cell, 63.5, "cell")


## 4 pieces and a tall puzzle that the height binds: 413 / 56 with one column or two.
func test_a_tie_takes_one_column() -> void:
	var shelf := Shelf.of(_squares(4), Vector2(20, 56), Vector2(832, 413), 440.0, 440.0)
	eq(shelf.columns, 1, "columns")
	_near(shelf.cell, 74.0, "cell at its most")


## 640 x 360: unit 295.73, so pad 4.03, gap 2.69 and a cell at most 49.74; 352.3 high. 14 pieces in two columns
## would have (352.3 - 8.07 - 16.13) / 7 = 46.9, under 48, so three columns of 5 rows.
func test_three_columns_when_two_cannot_hold_48_points() -> void:
	var shelf := Shelf.of(_squares(14), Vector2(100, 60), Vector2(632.3, 352.3), 295.73, 360.0)
	eq(shelf.columns, 3, "columns")
	_near(shelf.cell, 49.74, "cell")


## Row by row from the top: 7 pieces in two columns, pad 6, cell 74, gap 4.
func test_cells_fill_row_by_row_from_the_top() -> void:
	var shelf := Shelf.of(_squares(7), Vector2(100, 20), Vector2(832, 413), 440.0, 440.0)
	shelf.move_to(Vector2(600, 10))
	eq(shelf.cells[0], Rect2(606, 16, 74, 74), "first")
	eq(shelf.cells[1], Rect2(684, 16, 74, 74), "second, right of it")
	eq(shelf.cells[2], Rect2(606, 94, 74, 74), "third, below")
	eq(shelf.rect.position, Vector2(600, 10), "moved as a whole")


## A field point is (view - origin) / px: origin (100, 0) and 2 px a unit.
func test_the_shelf_in_field_units() -> void:
	var shelf := Shelf.of(_squares(7), Vector2(100, 20), Vector2(832, 413), 440.0, 440.0)
	shelf.move_to(Vector2(600, 10))
	var got := shelf.in_field(Vector2(100, 0), 2.0)
	eq(got.cells[0], Rect2(253, 8, 37, 37), "first cell")
	eq(got.rect.position, Vector2(250, 5), "rect")


## Cell 100, a margin of 8 each side: 84 for the biggest piece (radius 22.36). The bigger circle (radius 10) would be
## 20 / 44.72 of that in true size and is shown as its square root, 0.669; the small one is half the bigger.
func test_pictures_are_true_within_a_shape_and_a_small_shape_is_shown_larger() -> void:
	var sizes := Shelf.picture_scales(_mixed(), 100.0)
	_near(sizes[3] * 44.72, 84.0, "biggest plank")
	_near(sizes[2] * 20.0, 56.17, "bigger circle")
	_near(sizes[0] * 10.0, 28.09, "smaller circle")
	_near(sizes[1] * 22.36, 42.0, "smaller plank, half the bigger")
	_near(sizes[4] * 31.62, 70.64, "post")


func test_a_cell_holds_its_own_points() -> void:
	var shelf := Shelf.of(_squares(7), Vector2(100, 20), Vector2(832, 413), 440.0, 440.0)
	eq(shelf.cell_at(Vector2(85, 85)), 3, "inside the fourth")
	eq(shelf.cell_at(Vector2(81, 40)), -1, "in the gap")


## 1194 x 834: unit 551.75, whose 74 of 440 is 92.8, under the floor of 48 of 360 of the height, 111.2. Six cells in one
## column have (820 - 15.05 - 25.08) / 6 = 130 of room each, so a cell is the floor.
func test_a_cell_is_the_floor_where_the_control_units_most_is_under_it() -> void:
	var shelf := Shelf.of(_squares(6), Vector2(100, 60), Vector2(1180, 820), 551.75, 834.0)
	eq(shelf.columns, 1, "columns")
	_near(shelf.cell, 111.2, "cell")


## Seven of the floor in a column need 7 * 111.2 + 6 * 5.02 + 15.05 = 823.6, over 820: 14 pieces take three columns.
func test_columns_are_added_until_the_floor_holds() -> void:
	var shelf := Shelf.of(_squares(14), Vector2(100, 60), Vector2(1180, 820), 551.75, 834.0)
	eq(shelf.columns, 3, "columns")
	_near(shelf.cell, 111.2, "cell")
