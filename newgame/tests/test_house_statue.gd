## The small statue of every finished puzzle that stands in a trophy house: at most 500 triangles, every part and color
## still there, and no hole, all seen from the front beside the size that stands on a lawn.
extends "res://tests/case.gd"

const Statue := preload("res://scripts/house/house_statue.gd")
const Finished := preload("res://scripts/shape/shape_finished_models.gd")
const Fit := preload("res://scripts/town/town_fit.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")

const WINNER := Color("#e84393")
## The plan's limit for a prize (section 5, limit 2).
const MOST_TRIANGLES := 500
## The puzzles with a finished model.
const MODELS := 18
## The picture's height in pixels: the close look at a prize.
const HIGH_PX := 140
## The camera of the trophy house looks this far down (plan section 2).
const DOWN_DEG := 6.0
## A part that shows fewer pixels than this from the front is too small to be judged by its pixels.
const PART_SEEN_PX := 40
## A part is still there when it shows at least this share of the pixels it showed before.
const PART_KEPT := 0.35
## Of the pixels well inside the old outline, at most this share may show nothing: a hole, not a moved edge.
const HOLES_MOST := 0.01
## A color seen on this share of the old picture counts as one of the model's colors.
const COLOR_SEEN := 0.02
## How near (red, green, blue apart, added up) a pixel is to count as that color, and how many must be.
const COLOR_NEAR := 0.35
const COLOR_KEPT := 0.25


## What a picture from the front shows: each pixel's color (alpha 0 where nothing is) and part.
class Picture:
	var wide := 0
	var colors := PackedColorArray()
	var parts := PackedInt32Array()
	var depths := PackedFloat32Array()


func _ids() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(Finished.FOLDER):
		var bare := file.trim_suffix(".remap")
		if bare.ends_with(".res"):
			out.append(bare.get_basename())
	return out


# The lawn size as the toy shader and the statue's pose show it, worked out here and not by the code under test:
# paint times the baked shade, the accent in the winner's color, the sails turned, the stand's foot at y = 0.
func _lawn(data: ModelData) -> Array:
	var index: PackedInt32Array = data.light_arrays[Mesh.ARRAY_INDEX]
	var points: PackedVector3Array = data.light_arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data.light_arrays[Mesh.ARRAY_COLOR]
	var marks: PackedVector2Array = data.light_arrays[Mesh.ARRAY_TEX_UV]
	var at := PackedVector3Array()
	var paint := PackedColorArray()
	var part := PackedInt32Array()
	for i in index:
		var p := points[i]
		var number := int(marks[i].x + 0.5)
		if (data.spin_parts >> number) & 1 == 1:
			p = data.hub + (p - data.hub).rotated(data.axle.normalized(), -Fit.SAILS)
		at.append(p + Vector3.UP * data.base_height)
		var accent := marks[i].y
		var c := colors[i]
		var own := Color(c.r, c.g, c.b)
		if accent > 1.0:
			own = WINNER.lerp(Color.WHITE, accent - 1.0)
		elif accent > 0.0:
			own = Color(WINNER.r * accent, WINNER.g * accent, WINNER.b * accent)
		paint.append(Color(own.r * c.a, own.g * c.a, own.b * c.a))
		part.append(number)
	return [at, paint, part]


# A front view with a depth for each pixel; faces that look away are not drawn (Godot's front faces are clockwise).
# `parts` may be empty.
static func _picture(at: PackedVector3Array, paint: PackedColorArray, parts: PackedInt32Array,
		frame: Rect2) -> Picture:
	var out := Picture.new()
	var scale := HIGH_PX / frame.size.y
	out.wide = ceili(frame.size.x * scale)
	out.colors.resize(out.wide * HIGH_PX)
	out.colors.fill(Color(0, 0, 0, 0))
	out.parts.resize(out.wide * HIGH_PX)
	out.parts.fill(-1)
	out.depths.resize(out.wide * HIGH_PX)
	out.depths.fill(-INF)
	var view := Basis(Vector3.RIGHT, deg_to_rad(DOWN_DEG))
	for i in range(0, at.size(), 3):
		var p: Array[Vector3] = [view * at[i], view * at[i + 1], view * at[i + 2]]
		var s: Array[Vector2] = []
		for k in 3:
			s.append(Vector2((p[k].x - frame.position.x) * scale, (frame.end.y - p[k].y) * scale))
		var area := (s[1] - s[0]).cross(s[2] - s[0])
		# Clockwise on a screen whose y grows downward is a positive cross.
		if area <= 0.0001:
			continue
		var low := s[0].min(s[1]).min(s[2]).floor().max(Vector2.ZERO)
		var high := s[0].max(s[1]).max(s[2]).ceil().min(Vector2(out.wide, HIGH_PX))
		for y in range(int(low.y), int(high.y)):
			for x in range(int(low.x), int(high.x)):
				var m := Vector2(x + 0.5, y + 0.5)
				var a := (s[2] - s[1]).cross(m - s[1]) / area
				var b := (s[0] - s[2]).cross(m - s[2]) / area
				var c := 1.0 - a - b
				if a < 0.0 or b < 0.0 or c < 0.0:
					continue
				var depth := a * p[0].z + b * p[1].z + c * p[2].z
				var slot := y * out.wide + x
				if depth <= out.depths[slot]:
					continue
				out.depths[slot] = depth
				out.colors[slot] = paint[i] * a + paint[i + 1] * b + paint[i + 2] * c
				out.colors[slot].a = 1.0
				out.parts[slot] = parts[i] if not parts.is_empty() else -1
	return out


static func _frame(at: PackedVector3Array) -> Rect2:
	var view := Basis(Vector3.RIGHT, deg_to_rad(DOWN_DEG))
	var out := Rect2(Vector2((view * at[0]).x, (view * at[0]).y), Vector2.ZERO)
	for p in at:
		var q := view * p
		out = out.expand(Vector2(q.x, q.y))
	return out.grow(1.0)


# True where the pixel and all within two of it show something: moved edges are not holes.
static func _inside(picture: Picture, x: int, y: int) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var at := Vector2i(x + dx, y + dy)
			if at.x < 0 or at.y < 0 or at.x >= picture.wide or at.y >= HIGH_PX:
				return false
			if picture.colors[at.y * picture.wide + at.x].a == 0.0:
				return false
	return true


func _check_holes(id: String, old: Picture, new: Picture) -> void:
	var inside := 0
	var holes := 0
	for y in HIGH_PX:
		for x in old.wide:
			if _inside(old, x, y):
				inside += 1
				holes += int(new.colors[y * old.wide + x].a == 0.0)
	check(holes <= inside * HOLES_MOST, "%s: %d of %d pixels inside show a hole" % [id, holes, inside])


func _check_parts(id: String, data: ModelData, old: Picture, new: Picture) -> void:
	for part in data.parts.size():
		var before := old.parts.count(part)
		var after := 0
		# The statue's arrays carry no part numbers, so a part is looked for where it was.
		for slot in old.parts.size():
			if old.parts[slot] == part and new.colors[slot].a > 0.0 \
					and _apart(new.colors[slot], old.colors[slot]) <= COLOR_NEAR:
				after += 1
		if before >= PART_SEEN_PX:
			check(after >= before * PART_KEPT, "%s part %s: %d of %d pixels left" % [id, data.parts[part], after,
				before])


static func _apart(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


# The old picture's colors, gathered in coarse steps; each wide-spread one must still be seen somewhere.
func _check_colors(id: String, old: Picture, new: Picture) -> void:
	var sums: Dictionary[Vector3i, Color] = {}
	var counts: Dictionary[Vector3i, int] = {}
	var shown := 0
	for c in old.colors:
		if c.a == 0.0:
			continue
		shown += 1
		var key := Vector3i(int(c.r * 4.0), int(c.g * 4.0), int(c.b * 4.0))
		sums[key] = sums.get(key, Color(0, 0, 0, 0)) + c
		counts[key] = counts.get(key, 0) + 1
	for key in counts:
		if counts[key] < shown * COLOR_SEEN:
			continue
		var color: Color = sums[key] / counts[key]
		var still := 0
		for c in new.colors:
			still += int(c.a > 0.0 and _apart(c, color) <= COLOR_NEAR)
		check(still >= counts[key] * COLOR_KEPT, "%s color %s: on %d pixels, was %d" % [id, color.to_html(false),
			still, counts[key]])


func test_every_puzzle_has_a_prize_of_at_most_500_triangles() -> void:
	var ids := _ids()
	eq(ids.size(), MODELS, "finished models")
	for id in ids:
		var prize := Statue.of(id, WINNER)
		check(prize != null, "%s: got no statue" % id)
		if prize == null:
			continue
		var at: PackedVector3Array = prize.arrays[Mesh.ARRAY_VERTEX]
		var triangles := at.size() / 3
		check(triangles >= 1 and triangles <= MOST_TRIANGLES, "%s: got %d triangles, want 1 to %d" % [id,
			triangles, MOST_TRIANGLES])
		var colors: PackedColorArray = prize.arrays[Mesh.ARRAY_COLOR]
		var normals: PackedVector3Array = prize.arrays[Mesh.ARRAY_NORMAL]
		eq(colors.size(), at.size(), "%s colors" % id)
		eq(normals.size(), at.size(), "%s normals" % id)


func test_every_prize_keeps_its_parts_colors_and_has_no_hole() -> void:
	for id in _ids():
		var data := Finished.load_data(id)
		var prize := Statue.of(id, WINNER)
		var at: PackedVector3Array = prize.arrays[Mesh.ARRAY_VERTEX]
		if at.is_empty():
			check(false, "%s: got an empty statue" % id)
			continue
		var lawn := _lawn(data)
		var frame := _frame(lawn[0])
		var old := _picture(lawn[0], lawn[1], lawn[2], frame)
		var new := _picture(at, prize.arrays[Mesh.ARRAY_COLOR], PackedInt32Array(), frame)
		_check_holes(id, old, new)
		_check_parts(id, data, old, new)
		_check_colors(id, old, new)


func test_the_prize_stands_on_the_ground_and_its_bounds_hold_it() -> void:
	for id in _ids():
		var prize := Statue.of(id, WINNER)
		var at: PackedVector3Array = prize.arrays[Mesh.ARRAY_VERTEX]
		if at.is_empty():
			check(false, "%s: got an empty statue" % id)
			continue
		var box := AABB(at[0], Vector3.ZERO)
		for p in at:
			box = box.expand(p)
		check(box.is_equal_approx(prize.bounds), "%s bounds: got %s, want %s" % [id, prize.bounds, box])
		check(absf(box.position.y) < 0.01, "%s: foot at %s, want 0" % [id, box.position.y])


func test_the_stand_wears_the_winners_color_and_a_puzzle_without_model_has_no_statue() -> void:
	for id in _ids():
		var colors: PackedColorArray = Statue.of(id, WINNER).arrays[Mesh.ARRAY_COLOR]
		var found := false
		for c in colors:
			found = found or _apart(c, WINNER) < 0.05
		check(found, "%s: no corner in the winner's color" % id)
	check(Statue.of("no such puzzle", WINNER) == null, "unknown puzzle: got a statue, want none")
