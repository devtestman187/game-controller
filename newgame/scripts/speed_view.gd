## The speed scene's light and its one fixed camera.
extends RefCounted

const Track := preload("res://scripts/track.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## The sun's travel direction: shade falls to the right and toward the viewer.
const SUN := Vector3(0.45, -1.0, 0.35)
const FOV := 30.0
const TILT := 62.0
## The sun's and the sky light's energy where the renderer adds them in linear light.
const SUN_ENERGY := 0.62
const AIR_ENERGY := 0.5
## Compatibility draws a shadowed light as a second pass and adds the two as screen colors, which comes out far
## brighter than the linear sum of the other renderers (and of its own with shadows off). So it gets less light.
const SUN_ENERGY_TWO_PASSES := 0.22
const AIR_ENERGY_TWO_PASSES := 0.27

var sun := DirectionalLight3D.new()
var camera := Camera3D.new()
## Kept, like the sun, for a scene that lights itself a little differently.
var env := Environment.new()


func build_light(parent: Node, shadows: bool) -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Kit.GRASS
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e8eeff")
	var added := shadows and RenderingServer.get_current_rendering_method() == "gl_compatibility"
	env.ambient_light_energy = AIR_ENERGY_TWO_PASSES if added else AIR_ENERGY
	var world := WorldEnvironment.new()
	world.environment = env
	parent.add_child(world)
	sun.basis = Basis.looking_at(SUN.normalized())
	sun.light_color = Color("#fff2da")
	sun.light_energy = SUN_ENERGY_TWO_PASSES if added else SUN_ENERGY
	sun.shadow_enabled = shadows
	sun.shadow_opacity = 0.9
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	parent.add_child(sun)


func build_camera(parent: Node) -> void:
	camera.fov = FOV
	camera.near = 5.0
	camera.far = 500.0
	parent.add_child(camera)
	camera.make_current()


## The closest place on the fixed viewing angle from which the whole road is on the screen.
func fit(size: Vector2) -> void:
	sun.directional_shadow_max_distance = stand(camera, _road_edge(), size) + 25.0


## Puts the camera, on the fixed viewing angle, as close as holds every point on a screen of that size, and returns
## how far off that is. The race's big screen frames its loop with it too.
static func stand(eye: Camera3D, edge: Array[Vector3], size: Vector2) -> float:
	var tan_v := tan(deg_to_rad(FOV) * 0.5) * 0.97
	var tan_h := tan_v * size.x / size.y
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-TILT))
	var shift := _best_shift(edge, basis, tan_h, tan_v)
	var far := _distance(edge, basis, tan_h, tan_v, shift)
	# Where the width decides the distance there is room left above and below: share it evenly.
	var top := -INF
	var bottom := INF
	for p in edge:
		var c := basis.inverse() * (p - Vector3(0, 0, shift))
		top = maxf(top, c.y / (far - c.z))
		bottom = minf(bottom, c.y / (far - c.z))
	eye.transform = Transform3D(basis,
		Vector3(0, 0, shift) + basis.z * far + basis.y * (top + bottom) * 0.5 * far)
	return far


## Points that must be in view: the road's outer edge, on the ground and as high as a car.
static func _road_edge() -> Array[Vector3]:
	var edge: Array[Vector3] = []
	for i in 96:
		var p: Vector3 = Track.at(Track.LAP * i / 96.0, -Track.ROAD_HALF - 0.4).pos
		edge.append(p)
		edge.append(p + Vector3.UP * 3.5)
	return edge


## The distance along the viewing angle that holds every point, aiming shift units toward the viewer.
static func _distance(edge: Array[Vector3], basis: Basis, tan_h: float, tan_v: float, shift: float) -> float:
	var far := 0.0
	for p in edge:
		var c := basis.inverse() * (p - Vector3(0, 0, shift))
		far = maxf(far, c.z + maxf(absf(c.x) / tan_h, absf(c.y) / tan_v))
	return far


## The shift that needs the smallest distance, by ternary search.
static func _best_shift(edge: Array[Vector3], basis: Basis, tan_h: float, tan_v: float) -> float:
	var low := -10.0
	var high := 10.0
	for i in 30:
		var third := (high - low) / 3.0
		if _distance(edge, basis, tan_h, tan_v, low + third) < _distance(edge, basis, tan_h, tan_v, high - third):
			high -= third
		else:
			low += third
	return low
