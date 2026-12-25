## The outline of the player's car as it is drawn, part by part: body, driver, pointer, wheels and wind-up key, each as
## the convex outline of its mesh's own points. A box round a mesh holds much air (a driver with arms out, a car turned
## on the screen), so it says "behind the HUD" where no pixel is.
extends RefCounted

const RaceWorld := preload("res://scripts/race/race_world.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")


## One part's points and where they stand in the world.
class Part:
	var name: String
	var at: Transform3D
	var points: PackedVector3Array


var _wheel: Mesh
var _key: Mesh
var _hulls: Dictionary[Mesh, PackedVector3Array] = {}


func _init() -> void:
	var meshes := SpeedCars.new(Kit.new())
	_wheel = meshes.wheel_mesh()
	_key = meshes.key_mesh()


## Everything of the player's car as it stands now.
func parts(world: RaceWorld) -> Array[Part]:
	var body := world.cars["you"] as MeshInstance3D
	var out: Array[Part] = [_part("body", body.transform, _hull(body.mesh))]
	for name: String in ["Driver", "Marker"]:
		var mesh := body.get_node(name) as MeshInstance3D
		out.append(_part(name.to_lower(), body.transform * mesh.transform, _hull(mesh.mesh)))
	# Wheels and key are drawn from the cars' own rows: each stands as far turned as in this picture.
	var index: int = world._cars._index["you"]
	for w in CarParts.WHEEL_AT.size():
		out.append(_part("wheel %d" % w, _placed(world._cars._wheel_rows, index * 4 + w), _hull(_wheel)))
	out.append(_part("key", _placed(world._cars._key_rows, index), _hull(_key)))
	return out


## Each part's outline as the camera sees it, in halves of the screen's height from its middle, y up: the same for
## every screen, see on_screen().
static func seen(camera: Camera3D, car: Array[Part]) -> Array[PackedVector2Array]:
	var into := camera.transform.affine_inverse()
	var far := tan(deg_to_rad(camera.fov) * 0.5)
	var out: Array[PackedVector2Array] = []
	for part in car:
		var flat := PackedVector2Array()
		for point: Vector3 in (into * part.at) * part.points:
			flat.append(Vector2(point.x, point.y) / (far * -point.z))
		out.append(Geometry2D.convex_hull(flat))
	return out


## From halves of the screen's height to the pixels of a screen of this size.
static func to_pixels(size: Vector2) -> Transform2D:
	var half := size.y * 0.5
	return Transform2D(Vector2(half, 0), Vector2(0, -half), size * 0.5)


static func around(points: PackedVector2Array) -> Rect2:
	var out := Rect2(points[0], Vector2.ZERO)
	for point in points:
		out = out.expand(point)
	return out


static func _part(name: String, at: Transform3D, points: PackedVector3Array) -> Part:
	var out := Part.new()
	out.name = name
	out.at = at
	out.points = points
	return out


# One place of a multimesh buffer as race_cars.gd writes it: three rows, the origin in the fourth column.
static func _placed(rows: PackedVector4Array, index: int) -> Transform3D:
	var x := rows[index * 3]
	var y := rows[index * 3 + 1]
	var z := rows[index * 3 + 2]
	var turned := Basis(Vector3(x.x, x.y, x.z), Vector3(y.x, y.y, y.z), Vector3(z.x, z.y, z.z))
	return Transform3D(turned.transposed(), Vector3(x.w, y.w, z.w))


# The corners of the mesh's convex hull: seen from anywhere in front, they outline it as all its points would.
func _hull(mesh: Mesh) -> PackedVector3Array:
	if not _hulls.has(mesh):
		_hulls[mesh] = mesh.create_convex_shape(true, false).points
	return _hulls[mesh]
