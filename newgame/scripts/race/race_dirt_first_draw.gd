## The first draw of the dirt's shapes, made before any race in a picture of its own that no screen shows: the graphics
## driver is slow once for each, and the shapes are kept (race_kept_meshes.gd), so it is not made again. It stands under
## a light like the race's, one shape more in each step.
extends SubViewport

const Dirt := preload("res://scripts/race/race_dirt.gd")
const DirtWarmUp := preload("res://scripts/race/race_dirt_warm_up.gd")
const Drift := preload("res://scripts/race/race_drift.gd")
const Light := preload("res://scripts/race/race_party_light.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const Vehicles := preload("res://scripts/vehicles/vehicle_meshes.gd")
const PodiumCast := preload("res://scripts/race/race_podium_cast.gd")

## Any size draws; a small one costs next to nothing.
const SIDE_PX := 16
## Looking straight down from this high.
const EYE_UP_UNITS := 10.0

var _eye := Camera3D.new()
var _shapes := DirtWarmUp.new()
## The lit parts of a vehicle wear a material of their own (vehicle_pen.gd).
var _lit_part := Vehicles.lit_sample()


func _init() -> void:
	name = "DirtFirstDraw"
	size = Vector2i(SIDE_PX, SIDE_PX)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_eye.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, EYE_UP_UNITS, 0))
	add_child(_eye)
	var lit := Node3D.new()
	add_child(lit)
	Light.add(lit)
	add_child(_shapes)
	_lit_part.visible = false
	add_child(_lit_part)


## To run in order, one a picture, once this viewport is in the tree; the last one frees it.
func steps() -> Array[Callable]:
	var out: Array[Callable] = [_make]
	for i in DirtWarmUp.SHAPES:
		out.append(_show_one.bind(i))
	out.append(_lit_part.show)
	# The letters of the ending's large figures are drawn up here too: once made, the font keeps them.
	var spots := PodiumCast.spots(PodiumCast.HIGH.size())
	for i in spots.size():
		out.append(_show_figure.bind(i, spots[i]))
	out.append(queue_free)
	return out


# No car throws it, so its pools have no place: only their meshes and how they are drawn are taken.
func _make() -> void:
	var holder := Node3D.new()
	var none: Dictionary[String, Node3D] = {}
	_shapes.make(Dirt.new(Kept.kit(), holder, none).pools() + Drift.new(Kept.kit(), holder, none).pools())
	holder.free()
	for shape: Node3D in _shapes.get_children():
		shape.visible = false
	_shapes.picture(true, _eye.transform)


func _show_figure(place: int, spot: Vector2) -> void:
	var figure := PodiumCast.number(place, spot)
	figure.position = Vector3.ZERO
	add_child(figure)


func _show_one(index: int) -> void:
	(_shapes.get_child(index) as Node3D).visible = true
