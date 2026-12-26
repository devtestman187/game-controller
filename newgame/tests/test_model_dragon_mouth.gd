## The finished dragon's chin and mouth: a shallow jaw close under the muzzle and a small happy smile inside it.
extends "res://tests/case.gd"

const Dragon := preload("res://tools/models/dragon.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")
const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")
const FrontView := preload("res://tests/front_view.gd")
const Carved := preload("res://tools/models/kit/carved_skin.gd")

## Before the change the jaw reached 6 under the muzzle of a head 24 high, a quarter: at most half of that.
const MOST_JAW_SHARE := 0.125
## The mouth with its tongue, top to bottom, in model units; the old roar was 7 high.
const MOST_MOUTH_HIGH := 5.0
## A dark rim of at least this much shows under the tongue, so that it lies in the mouth and does not hang.
const LEAST_RIM := 0.4
## Air between the scarf and the chin.
const LEAST_SCARF_GAP := 1.0
## At 0.8 px a model unit (a 60 px trophy) this many square units are six pixels.
const LEAST_MOUTH_SEEN := 10.0
const STEP := 0.1


## A point of the model as the head sees it: the head's middle at 0, its front +z.
func _local(at: Vector3) -> Vector3:
	return Basis(Vector3.UP, Dragon.HEAD_TURN_RAD).inverse() * (at - Dragon.HEAD_AT)


## The first height, going from "from" toward "to", at which a column of the skin is inside it.
func _column(skin: Carved, at: Vector2, from: float, to: float) -> float:
	var turn := Basis(Vector3.UP, Dragon.HEAD_TURN_RAD)
	var y := from
	while absf(y - to) > STEP:
		if skin.far(Dragon.HEAD_AT + turn * Vector3(at.x, y, at.y)) < 0.0:
			return y
		y += STEP * signf(to - from)
	return to


## The skin's lowest (from below) or highest (from above) height.
func _reach(skin: Carved, from: float, to: float) -> float:
	var out := to
	for x in range(-9, 10):
		for z in range(-4, 15):
			var y := _column(skin, Vector2(x, z), from, to)
			out = minf(out, y) if from < to else maxf(out, y)
	return out


func _data() -> ModelData:
	return FinishedModels.load_data("dragon") as ModelData


## The corners painted in one color.
func _painted(color: Color) -> PackedVector3Array:
	var data := _data()
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data.arrays[Mesh.ARRAY_COLOR]
	var out := PackedVector3Array()
	for i in points.size():
		if Color(colors[i], 1.0).to_html(false) == color.to_html(false):
			out.append(_local(points[i]))
	return out


## (lowest, highest) of the points, head's frame.
func _heights(points: PackedVector3Array) -> Vector2:
	var out := Vector2(INF, -INF)
	for p in points:
		out = Vector2(minf(out.x, p.y), maxf(out.y, p.y))
	return out


func test_the_jaw_reaches_little_under_the_muzzle() -> void:
	var head := Dragon.head_skin()
	var low := _reach(head, -18.0, 0.0)
	var high := _reach(head, 16.0, 0.0)
	var muzzle := _reach(Dragon.muzzle_skin(), -18.0, 0.0)
	var share := (muzzle - low) / (high - low)
	check(share <= MOST_JAW_SHARE, "jaw under the muzzle: got %.3f of the head (%.1f of %.1f), want %.3f or less"
		% [share, muzzle - low, high - low, MOST_JAW_SHARE])


func test_the_mouth_is_small_and_the_tongue_lies_inside_it() -> void:
	var mouth := _heights(_painted(Dragon.MOUTH))
	var tongue := _heights(_painted(Dragon.TONGUE))
	check(tongue.x < tongue.y, "a tongue: got none")
	var high := mouth.y - minf(mouth.x, tongue.x)
	check(high <= MOST_MOUTH_HIGH, "mouth height: got %.1f, want %.1f or less" % [high, MOST_MOUTH_HIGH])
	check(tongue.x - mouth.x >= LEAST_RIM, "dark under the tongue: got %.2f, want %.2f or more"
		% [tongue.x - mouth.x, LEAST_RIM])


func test_the_chin_stays_clear_of_the_scarf() -> void:
	var data := _data()
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	var stand := data.parts.find(ModelData.STAND)
	var jaw := Dragon.jaw_skin()
	var near := INF
	for i in points.size():
		# The scarf is all of the dragon that takes the winner's color beside its stand.
		if marks[i].y > 0.0 and marks[i].y <= 1.0 and int(marks[i].x + 0.5) != stand and points[i].y < Dragon.HEAD_AT.y:
			if _local(points[i]).z > 0.0 and points[i].x > 0.0:
				near = minf(near, jaw.far(points[i]))
	check(near >= LEAST_SCARF_GAP and near < INF, "scarf to chin: got %.2f, want %.1f or more" % [near, LEAST_SCARF_GAP])


## As the stand holds it (leaned 16.5 degrees, turned 18), seen from the camera.
func test_the_mouth_is_seen_from_the_games_camera() -> void:
	var data := _data()
	var pose := Basis(Vector3.RIGHT, deg_to_rad(16.5)) * Basis(Vector3.UP, deg_to_rad(18.0))
	var arrays := data.arrays.duplicate()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	arrays[Mesh.ARRAY_VERTEX] = Transform3D(pose, Vector3.ZERO) * points
	var parts := PackedInt32Array(range(data.parts.size()))
	var view := FrontView.new(arrays, parts, 4.0)
	var seen := 0
	for y in view.cells.y:
		for x in view.cells.x:
			var c := view.at(view.low + Vector2(x + 0.5, y + 0.5) / view.fine)
			var hex := c.to_html(false)
			seen += int(c.a > 0.0 and (hex == Dragon.MOUTH.to_html(false) or hex == Dragon.TONGUE.to_html(false)))
	var area := seen / (view.fine * view.fine)
	check(area >= LEAST_MOUTH_SEEN, "mouth seen: got %.1f square units, want %.1f or more" % [area, LEAST_MOUTH_SEEN])
