## The laughing mouths of DELIGHTED and CHEERING as a camera in front sees them on each animal's head: the skull, the
## snout, the trunk and the face in front of them hide what they cover. Sizes are in units of a head of radius 1.
extends "res://tests/case.gd"

const Faces := preload("res://scripts/toys/faces.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const Head := preload("res://scripts/toys/head.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const DollHead := preload("res://scripts/toys/doll_head.gd")
const Today := preload("res://scripts/shape/worker_faces.gd")
const Alone := preload("res://tests/toy_alone.gd")

const ANIMALS: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]
const LAUGHS: Array[int] = [Today.Face.DELIGHTED, Today.Face.CHEERING]
## The side of one cell of the camera's picture.
const CELL := 0.008
## The brief's numbers: the width near the top against near the bottom, and how much of the mouth must be seen.
const WIDER := 1.3
const SEEN := 0.9
## The corners are this much higher than the middle of the top edge, at least: a quarter of a stroke's width.
const CORNER_UP := 0.015
const TEETH := Color.WHITE
const TONGUE := Color("#f28b8b")


## What one camera cell holds: the depth of the frontmost surface and its color.
class Picture:
	var depth: Dictionary[Vector2i, float] = {}
	var color: Dictionary[Vector2i, Color] = {}

	func add(mesh: ArrayMesh) -> void:
		if mesh.get_surface_count() == 0:
			return
		var arrays := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for first in range(0, points.size(), 3):
			_triangle(points[first], points[first + 1], points[first + 2], colors[first])

	func _triangle(a: Vector3, b: Vector3, c: Vector3, paint: Color) -> void:
		var area := (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
		if absf(area) < 1e-9:
			return
		for i in range(ceili(minf(a.x, minf(b.x, c.x)) / CELL), floori(maxf(a.x, maxf(b.x, c.x)) / CELL) + 1):
			for j in range(ceili(minf(a.y, minf(b.y, c.y)) / CELL), floori(maxf(a.y, maxf(b.y, c.y)) / CELL) + 1):
				var x := i * CELL
				var y := j * CELL
				var u := ((x - a.x) * (c.y - a.y) - (c.x - a.x) * (y - a.y)) / area
				var v := ((b.x - a.x) * (y - a.y) - (x - a.x) * (b.y - a.y)) / area
				if u < -1e-6 or v < -1e-6 or u + v > 1.000001:
					continue
				var z := a.z + u * (b.z - a.z) + v * (c.z - a.z)
				var cell := Vector2i(i, j)
				if z > depth.get(cell, -INF):
					depth[cell] = z
					color[cell] = paint


## The mouth of one animal's face: its own cells, and of those the ones the camera sees.
class Look:
	var mouth := Picture.new()
	var all := Picture.new()
	var seen: Array[Vector2i] = []
	## Cells of the mouth that are not behind the trunk.
	var beside := 0

	func _init(animal: String, face: int) -> void:
		var head := Heads.of(animal)
		var skull := Inked.new()
		skull.ball(Vector3.ZERO, SpeedCars.SKULL, Color.BLUE, DollHead.SKULL_DETAIL)
		HeadMesh.add(skull, head, Color.BLUE)
		HeadMesh.add_details(skull, head, Color.BLUE)
		all.add(skull.mesh(Meshes.material()))
		all.add(Faces.moment(animal, "smile", face))
		mouth.add(Alone.moment_mouth(animal, face))
		var trunk := Picture.new()
		if not head.trunk.is_empty():
			# A head of the trunk alone.
			var only := Head.new()
			only.trunk = head.trunk
			var m := Inked.new()
			HeadMesh.add_details(m, only, Color.BLUE)
			trunk.add(m.mesh(Meshes.material()))
		for cell: Vector2i in mouth.depth:
			beside += 0 if trunk.depth.has(cell) else 1
			if mouth.depth[cell] >= all.depth.get(cell, -INF) - 1e-4:
				seen.append(cell)

	## How wide the seen mouth is in the row this share of its height under its top.
	func width(under_top: float) -> float:
		var low := INF
		var high := -INF
		for cell in seen:
			low = minf(low, cell.y)
			high = maxf(high, cell.y)
		var row := roundi(high - (high - low) * under_top)
		var left := INF
		var right := -INF
		for cell in seen:
			if cell.y == row:
				left = minf(left, cell.x)
				right = maxf(right, cell.x)
		return maxf(0.0, right - left) * CELL

	## The highest seen point of the outer tenth at this side (-1 or 1).
	func corner(side: int) -> float:
		var far := 0
		for cell in seen:
			far = maxi(far, cell.x * side)
		var out := -INF
		for cell in seen:
			if cell.x * side >= far * 0.9:
				out = maxf(out, cell.y * CELL)
		return out

	## The top and the bottom of the whole mouth in its middle column, hidden or not.
	func middle() -> Vector2:
		var out := Vector2(-INF, INF)
		for cell: Vector2i in mouth.depth:
			if cell.x == 0:
				out = Vector2(maxf(out.x, cell.y * CELL), minf(out.y, cell.y * CELL))
		return out


## A look takes a while to rasterize, and every rule asks for the same sixteen.
static var _looks: Dictionary[String, Look] = {}


static func _look(animal: String, face: int) -> Look:
	var key := "%s %d" % [animal, face]
	if not _looks.has(key):
		_looks[key] = Look.new(animal, face)
	return _looks[key]


func _each(rule: Callable) -> void:
	for animal in ANIMALS:
		for face in LAUGHS:
			rule.call(_look(animal, face), "%s %s" % [animal, Today.Face.find_key(face)])


func test_a_laugh_is_wider_near_its_top_than_near_its_bottom() -> void:
	_each(func(look: Look, named: String) -> void:
		var top := look.width(0.2)
		var bottom := look.width(0.8)
		check(bottom > 0.05 and top >= bottom * WIDER, "%s: %.2f at the top, %.2f at the bottom" % [named, top, bottom]))


func test_a_laughs_corners_are_up() -> void:
	_each(func(look: Look, named: String) -> void:
		var middle := look.middle().x
		for side: int in [-1, 1]:
			var corner := look.corner(side)
			check(corner > middle + CORNER_UP, "%s: corner %.3f, middle of the top %.3f" % [named, corner, middle]))


func test_at_least_nine_tenths_of_a_laugh_is_seen() -> void:
	_each(func(look: Look, named: String) -> void:
		# The trunk may hide the middle of the elephant's mouth: the share is of what is beside it.
		var share := float(look.seen.size()) / maxi(look.beside, 1)
		check(look.beside > 100 and share >= SEEN, "%s: %.2f of the mouth is seen" % [named, share]))


func test_the_elephants_laugh_shows_on_both_sides_of_the_trunk() -> void:
	for face in LAUGHS:
		var look := _look("elephant", face)
		var sides: Array[int] = [0, 0]
		for cell in look.seen:
			# The trunk ends before 0.42 to the left and 0.2 to the right of the middle.
			sides[0] += 1 if cell.x * CELL < -0.2 else 0
			sides[1] += 1 if cell.x * CELL > 0.2 else 0
		for count in sides:
			check(count * CELL * CELL > 0.008, "face %d: %d cells beside the trunk" % [face, count])


func test_a_laugh_has_teeth_at_the_top_and_a_tongue_at_the_bottom() -> void:
	_each(func(look: Look, named: String) -> void:
		# The elephant's middle is behind the trunk.
		if named.begins_with("elephant"):
			return
		var ends := look.middle()
		var deep := ends.x - ends.y
		var high: Color = look.all.color.get(Vector2i(0, roundi((ends.x - deep * 0.15) / CELL)), Color.BLACK)
		var low: Color = look.all.color.get(Vector2i(0, roundi((ends.y + deep * 0.2) / CELL)), Color.BLACK)
		check(_near(high, TEETH), "%s: %s at the top, not teeth" % [named, high])
		check(_near(low, TONGUE), "%s: %s at the bottom, not a tongue" % [named, low]))


func test_cheering_laughs_more_widely_than_delighted() -> void:
	for animal in ANIMALS:
		var less := _look(animal, Today.Face.DELIGHTED).seen.size()
		var more := _look(animal, Today.Face.CHEERING).seen.size()
		check(more > less * 1.3, "%s: cheering %d cells, delighted %d" % [animal, more, less])


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02
