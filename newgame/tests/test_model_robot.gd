## The robot's finished model keeps every model's rules (model_case.gd), and its face is a screen with a glowing face on
## it, in three looks of which one is set.
extends "res://tests/model_case.gd"

const FrontView := preload("res://tests/front_view.gd")
const Robot := preload("res://tools/models/robot.gd")
const Screen := preload("res://tools/models/robot_screen.gd")
const EYES: Array[String] = ["eye left", "eye right"]
const LOOKS: Array[Screen.Face] = [Screen.Face.CALM, Screen.Face.DELIGHTED, Screen.Face.CURIOUS]
const PER_UNIT := 6.0
## The head in model units: its picture runs from 27 to 53 across and 16.2 to 32.6 down, 1.08 model units each.
const HEAD_MIDDLE_X := -1.1
const HEAD_HALF_WIDE := 14.0
const HEAD_LOW := 40.9
const HEAD_HIGH := 58.6
## A screen's glass is darker than this (linear luminance), and it takes at least this much of the head's front.
const DARK_GLASS := 0.07
const LEAST_SCREEN_SHARE := 0.45
const LEAST_CONTRAST := 4.5
## At 0.8 px a model unit (a 60 px robot): an eye of 3 by 3 px, a mouth 5 px wide.
const LEAST_EYE := Vector2(4.0, 3.5)
const LEAST_MOUTH_WIDE := 6.0
## Faces over each other need this much between them, or they flicker.
const LEAST_PLANE_GAP := 0.3
## A tenth more than the 4395 triangles of the robot with lenses.
const MOST_TRIANGLES := 4834

static var _built: Dictionary[int, ModelData] = {}


func _id() -> String:
	return "robot"


func _look(look: Screen.Face) -> ModelData:
	if not _built.has(look):
		_built[look] = Robot.build(look)
	return _built[look]


static func _luminance(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


static func _contrast(a: Color, b: Color) -> float:
	var x := _luminance(a)
	var y := _luminance(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


## The indices of the corners of one part that shine like a window.
static func _glowing(data: ModelData, id: String) -> PackedInt32Array:
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	var more: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV2]
	var part := data.parts.find(id)
	var out := PackedInt32Array()
	for i in marks.size():
		if int(marks[i].x + 0.5) == part and more[i].y > 0.9:
			out.append(i)
	return out


## The box of these corners as seen from the front.
static func _box_of(data: ModelData, corners: PackedInt32Array) -> Rect2:
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	if corners.is_empty():
		return Rect2()
	var out := Rect2(points[corners[0]].x, points[corners[0]].y, 0, 0)
	for i in corners:
		out = out.expand(Vector2(points[i].x, points[i].y))
	return out


static func _head_view(data: ModelData) -> FrontView:
	return FrontView.new(data.arrays, PackedInt32Array([data.parts.find("head")]), PER_UNIT)


## The glass between the eyes' height and the middle.
func _glass(data: ModelData) -> Color:
	return _head_view(data).at(Vector2(HEAD_MIDDLE_X, 52.6))


## The head's glowing corners within the screen, lower than the eyes: the mouth and cheeks. Pink ones or the others.
func _low_face(data: ModelData, pink: bool) -> PackedInt32Array:
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data.arrays[Mesh.ARRAY_COLOR]
	var out := PackedInt32Array()
	for i in _glowing(data, "head"):
		if absf(points[i].x - HEAD_MIDDLE_X) < 12.0 and points[i].y < 50.0 and points[i].y > HEAD_LOW:
			if (colors[i].r > colors[i].b) == pink:
				out.append(i)
	return out


func test_a_dark_screen_takes_most_of_the_heads_front() -> void:
	for look in LOOKS:
		var view := _head_view(_look(look))
		var dark := 0
		var all := 0
		for x in range(int(-HEAD_HALF_WIDE * 2), int(HEAD_HALF_WIDE * 2)):
			for y in range(int(HEAD_LOW * 2), int(HEAD_HIGH * 2)):
				var c := view.at(Vector2(HEAD_MIDDLE_X + x * 0.5 + 0.25, y * 0.5 + 0.25))
				all += 1
				dark += int(c.a > 0.0 and _luminance(c) < DARK_GLASS)
		var share := float(dark) / all
		check(share >= LEAST_SCREEN_SHARE, "look %d: dark glass got %.2f of the head's front, want %.2f or more"
			% [look, share, LEAST_SCREEN_SHARE])


func test_each_eye_shines_on_the_screen_and_is_large_enough() -> void:
	for look in LOOKS:
		var data := _look(look)
		var glass := _glass(data)
		var colors: PackedColorArray = data.arrays[Mesh.ARRAY_COLOR]
		for id in EYES:
			var shining := _glowing(data, id)
			var size := _box_of(data, shining).size
			check(size.x >= LEAST_EYE.x and size.y >= LEAST_EYE.y, "look %d %s: glowing part got %s, want %s or more"
				% [look, id, size, LEAST_EYE])
			var least := 99.0
			for i in shining:
				least = minf(least, _contrast(Color(colors[i], 1.0), glass))
			check(least >= LEAST_CONTRAST and least < 99.0, "look %d %s: contrast got %.1f, want %.1f or more"
				% [look, id, least, LEAST_CONTRAST])


func test_the_mouth_shines_under_the_eyes() -> void:
	for look in LOOKS:
		var data := _look(look)
		var glass := _glass(data)
		var colors: PackedColorArray = data.arrays[Mesh.ARRAY_COLOR]
		var mouth := _low_face(data, false)
		var wide := _box_of(data, mouth).size.x
		check(wide >= LEAST_MOUTH_WIDE, "look %d: mouth width got %.1f, want %.1f or more" % [look, wide, LEAST_MOUTH_WIDE])
		var least := 99.0
		for i in mouth:
			least = minf(least, _contrast(Color(colors[i], 1.0), glass))
		check(least >= LEAST_CONTRAST and least < 99.0, "look %d mouth: contrast got %.1f, want %.1f or more"
			% [look, least, LEAST_CONTRAST])


func test_only_the_delighted_and_curious_looks_have_pink_cheeks() -> void:
	for look in LOOKS:
		var data := _look(look)
		var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
		var left := 0
		var right := 0
		for i in _low_face(data, true):
			# A tongue lies in the middle, a cheek far from it.
			if absf(points[i].x - HEAD_MIDDLE_X) > 6.0:
				left += int(points[i].x < HEAD_MIDDLE_X)
				right += int(points[i].x > HEAD_MIDDLE_X)
		var want := look != Screen.Face.CALM
		check((left > 0 and right > 0) == want, "look %d: cheek corners got %d and %d, want some: %s"
			% [look, left, right, want])


func test_the_faces_layers_are_far_enough_apart_not_to_flicker() -> void:
	for look in LOOKS:
		var data := _look(look)
		var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data.arrays[Mesh.ARRAY_NORMAL]
		var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
		var parts := PackedInt32Array([data.parts.find("head")])
		for id in EYES:
			parts.append(data.parts.find(id))
		var planes: Array[float] = []
		for i in points.size():
			var at := points[i]
			var on_screen := absf(at.x - HEAD_MIDDLE_X) < 12.0 and at.y > 43.0 and at.y < 56.0 and at.z > 7.9
			if on_screen and normals[i].z > 0.999 and parts.has(int(marks[i].x + 0.5)):
				var z := snappedf(at.z, 0.01)
				if not planes.has(z):
					planes.append(z)
		planes.sort()
		check(planes.size() >= 3, "look %d: flat layers got %s, want the head, glass and eyes" % [look, planes])
		for i in planes.size() - 1:
			check(planes[i + 1] - planes[i] >= LEAST_PLANE_GAP - 0.001, "look %d: layers got %.2f and %.2f, want %.1f apart"
				% [look, planes[i], planes[i + 1], LEAST_PLANE_GAP])


func test_each_side_has_a_round_ear_cap_with_a_glowing_middle() -> void:
	var data := _look(Screen.Face.DELIGHTED)
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	for side: float in [-1.0, 1.0]:
		var ys := Vector2(INF, -INF)
		var zs := Vector2(INF, -INF)
		for i in _glowing(data, "head"):
			if (points[i].x - HEAD_MIDDLE_X) * side > HEAD_HALF_WIDE:
				ys = Vector2(minf(ys.x, points[i].y), maxf(ys.y, points[i].y))
				zs = Vector2(minf(zs.x, points[i].z), maxf(zs.y, points[i].z))
		var tall := maxf(ys.y - ys.x, 0.0)
		var deep := maxf(zs.y - zs.x, 0.0)
		check(tall >= 3.0 and absf(tall - deep) < 0.6, "ear %d: glowing middle got %.1f by %.1f, want round and 3 or more"
			% [side, tall, deep])


func test_the_robot_grew_by_a_tenth_of_its_triangles_at_most() -> void:
	for look in LOOKS:
		var got := _look(look).triangles
		check(got <= MOST_TRIANGLES, "look %d: triangles got %d, want %d or less" % [look, got, MOST_TRIANGLES])
