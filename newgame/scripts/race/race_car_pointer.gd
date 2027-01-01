## The pointer over the player's car: a gold pin with a white cap, standing over the crown of their driver's head. The car
## keeps its crown as a meta value, which the camera reads to lean the pointer back to face the view from above.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const EffectMeshes := preload("res://scripts/race/race_effect_meshes.gd")

## The pointer over the player's car: the crown of their driver's head, and how far over it the pointer's middle is.
## Its point hangs 0.16 over the crown: higher up it looks like a thing on the road ahead. The crown is this high at
## least; long ears or a hat that reach higher where the pointer hangs raise it (crown_of()).
const MARKER_CROWN := Vector3(0, 3.14, CarParts.DRIVER_AT.z)
const CROWN_META := "crown"
## How far from the head's upright middle something counts as under the pointer, in car units: a bunny's ears do, a
## bear's do not. And how much of it, an ink line's worth, may reach up without moving the pointer.
const CROWN_REACH := 0.47
const CROWN_SLACK := 0.1
const MARKER_OVER := 0.485

var _marker: MeshInstance3D
var _marker_crown := MARKER_CROWN


## A pointer on `body`, the player's car, over the crown that set_crown() gave it, upright at the start.
func _init(kit: Kit, body: Node3D) -> void:
	var m := Models.Mesher.new()
	m.cylinder(Vector3.ZERO, Vector3(0.0, 0.38, 0.65), EffectMeshes.GOLD, 8)
	m.cylinder(Vector3(0, 0.355, 0), Vector3(0.38, 0.38, 0.06), Kit.WHITE, 8)
	_marker = kit.instance(m.mesh(kit.material), "Marker", false, body)
	_marker_crown = crown_of(body)
	stand_marker(0.0)


## Gives a car the crown its driver's `driver` mesh needs, drawn at `driver_scale` (race_cars.gd's DRIVER_SCALE).
static func set_crown(car: Node3D, driver: Mesh, driver_scale: float) -> void:
	car.set_meta(CROWN_META, Vector3(0, _crown_high(driver, driver_scale), MARKER_CROWN.z))


static func _crown_high(driver: Mesh, driver_scale: float) -> float:
	var points: PackedVector3Array = driver.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := 0.0
	for p in points:
		if Vector2(p.x, p.z).length() * driver_scale < CROWN_REACH:
			top = maxf(top, p.y)
	return maxf(MARKER_CROWN.y, CarParts.DRIVER_AT.y + top * driver_scale - CROWN_SLACK)


## The crown of this car's driver, in the car's space.
static func crown_of(car: Node3D) -> Vector3:
	return car.get_meta(CROWN_META, MARKER_CROWN)


## Upright over the head however far the car's nose is up: tipped back, it shows only its cap and looks like a hat.
func stand_marker(pitch: float) -> void:
	var upright := Basis(Vector3.RIGHT, -pitch)
	_marker.transform = Transform3D(upright, _marker_crown + upright * Vector3(0, MARKER_OVER, 0))
