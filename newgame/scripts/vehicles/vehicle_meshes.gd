## The vehicles' bodies, each one surface colored by vertex, made once and kept with the race's other meshes. Their
## wheels are the race's one wheel mesh, set and scaled by vehicle_table.gd.
extends RefCounted

const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")
const Road := preload("res://scripts/vehicles/road_bodies.gd")
const Fast := preload("res://scripts/vehicles/fast_bodies.gd")
const Odd := preload("res://scripts/vehicles/odd_bodies.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")


## The body of this animal's vehicle in this color; today's car, the very mesh the race keeps, for an unknown animal.
static func body_mesh(animal: String, ink: Color) -> ArrayMesh:
	if not Table.has(animal):
		return Kept.mesh(_key(animal, ink), func() -> ArrayMesh: return SpeedCars.new(Kept.kit()).body_mesh(ink))
	return Kept.mesh(_key(animal, ink), func() -> ArrayMesh: return _build(animal, ink))


## The same body as pieces short enough to hide one in a picture: its shapes, then its mesh. None where it is kept
## already; today's car is one piece.
static func body_pieces(animal: String, ink: Color) -> Array[Callable]:
	var out: Array[Callable] = []
	if Kept.has(_key(animal, ink)):
		return out
	if not Table.has(animal):
		out.append(body_mesh.bind(animal, ink))
		return out
	var m := Pen.new()
	out.append(draw.bind(m, animal, ink))
	out.append(_keep.bind(m, animal, ink))
	return out


## One lit triangle, for the first draws that make the shader of the lit parts before a race.
static func lit_sample() -> MeshInstance3D:
	var m := Pen.new()
	m.flat(Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 0.5), Vector3(0, 0, -0.5), Color.BLACK, Vector3.UP)
	m.light_since(0, 1)
	var out := MeshInstance3D.new()
	out.name = "LitSample"
	out.mesh = m.mesh(Kept.kit().material)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _key(animal: String, ink: Color) -> Array:
	if not Table.has(animal):
		return [&"car", ink]
	return [&"vehicle", animal, ink]


static func _build(animal: String, ink: Color) -> ArrayMesh:
	var m := Pen.new()
	draw(m, animal, ink)
	return m.mesh(Kept.kit().material)


# Keeps the mesh of a pen whose shapes are drawn.
static func _keep(m: Pen, animal: String, ink: Color) -> void:
	Kept.mesh(_key(animal, ink), m.mesh.bind(Kept.kit().material))


## Adds the animal's body to a pen, for a picture that builds it with other parts; nothing for an unknown animal.
static func draw(m: Pen, animal: String, ink: Color) -> void:
	match animal:
		"bear":
			Road.truck(m, ink)
		"cat":
			Fast.electric(m, ink)
		"bunny":
			Fast.f1(m, ink)
		"dog":
			Road.car(m, ink)
		"frog":
			Odd.boat(m, ink)
		"elephant":
			Road.tractor(m, ink)
		"lion":
			Fast.motorcycle(m, ink)
		"dino":
			Odd.jet(m, ink)
