## The tractor's finished model keeps every model's rules (model_case.gd), and its wheels stand on its stand.
extends "res://tests/model_case.gd"

## A lug may sink this little into the grass or hover this little above it (model units) before it shows.
const TOUCH := 0.3


func _id() -> String:
	return "tractor"


func test_every_wheel_stands_on_the_stand() -> void:
	var data := _data()
	if data == null:
		return
	var stand := _faces(data, ModelData.STAND)
	var reach := _box(stand)
	for id: String in ["front wheel", "rear wheel", "fender"]:
		var box := _box(_faces(data, id))
		check(reach.position.x <= box.position.x and reach.end.x >= box.end.x,
			"%s: got x %.1f to %.1f, the stand only %.1f to %.1f" % [id, box.position.x, box.end.x,
			reach.position.x, reach.end.x])
	for id: String in ["front wheel", "rear wheel"]:
		var wheel := _box(_faces(data, id))
		var middle := data.middles[data.parts.find(id)]
		for z: float in [-middle.z, middle.z]:
			var ground := _top(stand, Vector2(middle.x, z))
			check(absf(wheel.position.y - ground) < TOUCH,
				"%s at z %.1f: lowest point %.2f, the stand under it %.2f" % [id, z, wheel.position.y, ground])


## The corners of a part's triangles, three after three.
func _faces(data: ModelData, id: String) -> PackedVector3Array:
	var part := data.parts.find(id)
	var points: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
	var out := PackedVector3Array()
	for i: int in data.arrays[Mesh.ARRAY_INDEX]:
		if int(marks[i].x + 0.5) == part:
			out.append(points[i])
	return out


func _box(points: PackedVector3Array) -> AABB:
	var out := AABB(points[0], Vector3.ZERO)
	for point in points:
		out = out.expand(point)
	return out


## The height of the highest face over or under a spot (x, z), or -INF where there is none.
func _top(faces: PackedVector3Array, spot: Vector2) -> float:
	var best := -INF
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(spot.x, 100.0, spot.y), Vector3.DOWN,
			faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			var at: Vector3 = hit
			best = maxf(best, at.y)
	return best
