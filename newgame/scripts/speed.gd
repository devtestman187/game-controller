## The speed test scene: the Wind-Up Rally loop around a toy town with 8 cars, seen by one fixed camera. Everything
## that moves is placed from the scene time alone (set_time), so the same time gives the same picture.
## Standing things are one merged mesh plus MultiMeshes and have their shade baked on the ground; only what moves
## casts a real shadow.
## Each picture also does the stand-in work of the real game (stand_in.gd). Frame numbers go to speed_log.gd, and the
## final ones stay on screen after --seconds.
extends Node3D

signal finished

const Flags := preload("res://scripts/flags.gd")
const Track := preload("res://scripts/track.gd")
const Models := preload("res://scripts/models.gd")
const StandIn := preload("res://scripts/stand_in.gd")
const Hud := preload("res://scripts/hud.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")

const COLORS: Array[Color] = [Color("#2e86de"), Color("#f08a24"), Color("#8e5cc9"), Color("#1aa59a"),
	Color("#e84393"), Color("#f2c230"), Color("#d63031"), Color("#7cc242")]
const HATS: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "crown", "cap", "bow"]
const INK := Color("#333333")
const GRASS := Color("#b9dda8")
const ROAD := Color("#e9e2d2")
const PLAZA := Color("#e2cfa6")
const CREAM := Color("#fff1d6")
const WOOD := Color("#9a6a3a")
const LEAVES := Color("#6fae66")
const WHITE := Color("#ffffff")

const WHEEL_RADIUS := 0.55
const WHEEL_AT: Array[Vector3] = [Vector3(-0.97, 0.55, -1.25), Vector3(0.97, 0.55, -1.25),
	Vector3(-0.97, 0.55, 1.25), Vector3(0.97, 0.55, 1.25)]
const DRIVER_AT := Vector3(0, 1.05, 0.25)
## Makes the farthest head at least 29 px on an 844x390 phone.
const DRIVER_SCALE := 1.32
## The sun's travel direction: shade falls to the right and toward the viewer.
const SUN := Vector3(0.45, -1.0, 0.35)
const FOV := 30.0
const TILT := 62.0

## Set before the scene enters the tree.
var flags: RefCounted
var time := 0.0
var cars: Array[Node3D] = []
var wheels: MultiMeshInstance3D
var keys: MultiMeshInstance3D
var rabbit: MeshInstance3D
var sun: DirectionalLight3D
var camera: Camera3D
var hud: Hud
var stand_in := StandIn.new()
## The SPEED-FINAL line, empty until --seconds is over.
var final_line := ""

var _log: SpeedLog
var _last_usec := 0
var _drivers: Array[Dictionary] = []
var _states: Array[Dictionary] = []
var _material := StandardMaterial3D.new()
var _old_view := {}
var _time_is_up := false


func _ready() -> void:
	if flags == null:
		flags = Flags.parse([])
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 1.0
	_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_drivers = Track.drivers()
	_build_light()
	_build_standing()
	_build_cars()
	rabbit = _instance(_rabbit_mesh(), "Rabbit", true)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 5.0
	camera.far = 500.0
	add_child(camera)
	camera.make_current()
	hud = Hud.new(COLORS)
	add_child(hud)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	set_time(0.0)
	if not stand_in.open():
		push_error("no loopback sockets: the speed numbers lack the messages")
	_log = SpeedLog.new("speed", {
		"size": Vector2i(get_viewport().get_visible_rect().size), "scale": flags.scale, "msaa": flags.msaa,
		# The renderer in use, which a command line or a fallback can make differ from the project setting.
		"renderer": "%s/%s" % [RenderingServer.get_current_rendering_method(),
			RenderingServer.get_current_rendering_driver_name()],
	})
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _enter_tree() -> void:
	var view := get_viewport()
	var wanted: RefCounted = flags if flags != null else Flags.parse([])
	_old_view = {"msaa": view.msaa_3d, "mode": view.scaling_3d_mode, "scale": view.scaling_3d_scale}
	view.msaa_3d = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}[wanted.msaa]
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = wanted.scale


func _exit_tree() -> void:
	var view := get_viewport()
	view.msaa_3d = _old_view.msaa
	view.scaling_3d_mode = _old_view.mode
	view.scaling_3d_scale = _old_view.scale
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), false)
	stand_in.close()
	if view.size_changed.is_connected(_fit_camera):
		view.size_changed.disconnect(_fit_camera)


func _process(delta: float) -> void:
	StandIn.busy(flags.work_ms)
	stand_in.exchange()
	# The frame time is read from the clock: the engine's delta is smoothed.
	var now := Time.get_ticks_usec()
	if _last_usec > 0 and not _time_is_up:
		_log.add((now - _last_usec) / 1000.0, SpeedLog.sample(get_viewport()), _extra())
	_last_usec = now
	advance(delta)


## Moves the scene on. Once, when --seconds is over, puts the final numbers up and sends finished. The picture keeps
## running.
func advance(delta: float) -> void:
	set_time(time + delta)
	if not _time_is_up and time >= flags.seconds:
		_time_is_up = true
		_show_final()
		finished.emit()


func _extra() -> Dictionary:
	return {"sent": stand_in.sent, "received": stand_in.received, "trip_ms": "%.3f" % stand_in.trip_ms(),
		"work_ms": flags.work_ms, "shadows": int(flags.shadows)}


func _show_final() -> void:
	final_line = _log.finish(_extra())
	var rows := _log.screen_rows()
	rows.append("sent %d  received %d  trip %.2f ms" % [stand_in.sent, stand_in.received, stand_in.trip_ms()])
	hud.add_child(SpeedLog.panel(rows, get_viewport().get_visible_rect().size))


func set_time(t: float) -> void:
	time = t
	for i in cars.size():
		var state := Track.car(_drivers[i], t)
		_states[i] = state
		var road := Track.at(state.s, state.lateral)
		var basis := Basis.looking_at(road.forward) * Basis(Vector3.RIGHT, state.pitch) * Basis(Vector3.BACK, state.lean)
		var car := cars[i]
		car.transform = Transform3D(basis, road.pos + Vector3.UP * state.height)
		# The driver's face stays toward the viewer whichever way the car drives.
		(car.get_node("Driver") as Node3D).basis = (basis.inverse() * Basis(Vector3.RIGHT, -0.6)).scaled_local(
			Vector3.ONE * DRIVER_SCALE)
		var spin := Basis(Vector3.RIGHT, -fposmod(state.s / WHEEL_RADIUS, TAU))
		for w in 4:
			wheels.multimesh.set_instance_transform(i * 4 + w, car.transform * Transform3D(spin, WHEEL_AT[w]))
		var wind := Basis(Vector3.BACK, fposmod(t * 4.0 + i, TAU))
		keys.multimesh.set_instance_transform(i, car.transform * Transform3D(wind, Vector3(0, 1.0, 2.25)))
	var hop := Track.rabbit(t)
	rabbit.transform = Transform3D(Basis(Vector3.UP, hop.heading), hop.pos)
	var order := places()
	hud.show_race(lap(order[0]), order)


func airborne(car: int) -> bool:
	return _states[car].airborne


## Laps finished plus one, from 1.
func lap(car: int) -> int:
	return maxi(1, floori((_states[car].s - Track.FINISH) / Track.LAP) + 1)


## Car numbers, the leader first.
func places() -> Array[int]:
	var order: Array[int] = []
	for i in cars.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return _states[a].s > _states[b].s)
	return order


func _build_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = GRASS
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e8eeff")
	# Compatibility draws a shadowed light as a second pass and adds the two as screen colors, which comes out far
	# brighter than the linear sum of the other renderers (and of its own with shadows off). So it gets less light.
	var added: bool = flags.shadows and RenderingServer.get_current_rendering_method() == "gl_compatibility"
	env.ambient_light_energy = 0.27 if added else 0.5
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	sun = DirectionalLight3D.new()
	sun.basis = Basis.looking_at(SUN.normalized())
	sun.light_color = Color("#fff2da")
	sun.light_energy = 0.22 if added else 0.62
	sun.shadow_enabled = flags.shadows
	sun.shadow_opacity = 0.9
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)


## The closest place on the fixed viewing angle from which the whole road is on the screen.
func _fit_camera() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var tan_v := tan(deg_to_rad(FOV) * 0.5) * 0.97
	var tan_h := tan_v * size.x / size.y
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-TILT))
	var edge: Array[Vector3] = []
	for i in 96:
		var p: Vector3 = Track.at(Track.LAP * i / 96.0, -Track.ROAD_HALF - 0.4).pos
		edge.append(p)
		edge.append(p + Vector3.UP * 3.5)
	var distance := func(shift: float) -> float:
		var far := 0.0
		for p in edge:
			var c := basis.inverse() * (p - Vector3(0, 0, shift))
			far = maxf(far, c.z + maxf(absf(c.x) / tan_h, absf(c.y) / tan_v))
		return far
	var low := -10.0
	var high := 10.0
	for i in 30:
		var third := (high - low) / 3.0
		if distance.call(low + third) < distance.call(high - third):
			high -= third
		else:
			low += third
	var far: float = distance.call(low)
	# Where the width decides the distance there is room left above and below: share it evenly.
	var top := -INF
	var bottom := INF
	for p in edge:
		var c := basis.inverse() * (p - Vector3(0, 0, low))
		top = maxf(top, c.y / (far - c.z))
		bottom = minf(bottom, c.y / (far - c.z))
	camera.transform = Transform3D(basis, Vector3(0, 0, low) + basis.z * far + basis.y * (top + bottom) * 0.5 * far)
	sun.directional_shadow_max_distance = far + 25.0
	hud.layout(size, camera.unproject_position(Vector3.ZERO))


func _instance(mesh: Mesh, node_name: String, casts: bool, parent: Node = self) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = node_name
	out.mesh = mesh
	out.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	parent.add_child(out)
	return out


func _multi(mesh: Mesh, node_name: String, places_at: Array, casts: bool) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places_at.size()
	for i in places_at.size():
		multi.set_instance_transform(i, places_at[i])
	var out := MultiMeshInstance3D.new()
	out.name = node_name
	out.multimesh = multi
	out.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Cars drive the whole loop, so a moving MultiMesh is never culled by where it started.
	out.custom_aabb = AABB(Vector3(-50, -5, -35), Vector3(100, 20, 70))
	add_child(out)
	return out


func _build_cars() -> void:
	var blank: Array = []
	blank.resize(Track.CARS * 4)
	blank.fill(Transform3D.IDENTITY)
	wheels = _multi(_wheel_mesh(), "Wheels", blank, true)
	keys = _multi(_key_mesh(), "Keys", blank.slice(0, Track.CARS), true)
	for i in Track.CARS:
		var car := _instance(_body_mesh(COLORS[i]), "Car%d" % i, true)
		var driver := _instance(_driver_mesh(COLORS[i], HATS[i]), "Driver", true, car)
		driver.position = DRIVER_AT
		cars.append(car)
		_states.append({})


func _body_mesh(color: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.block(Vector3.ZERO, Vector2(1.9, 4.0), 0.35, 1.2, 0.75, 0.25, color)
	m.block(Vector3(0, 0, -1.15), Vector2(0.5, 1.3), 1.15, 1.27, 0.2, 0.05, WHITE)
	m.block(Vector3(0, 0, 0.35), Vector2(1.5, 1.5), 1.15, 1.35, 0.5, 0.1, color.darkened(0.3))
	m.box(Vector3(0, 0.5, -2.0), Vector3(1.4, 0.25, 0.2), INK)
	for x: float in [-0.55, 0.55]:
		m.ball(Vector3(x, 0.85, -1.97), Vector3(0.22, 0.22, 0.14), Color("#fff6b0"), 8, 4)
	return m.mesh(_material)


## Built around the neck, the face toward +Z. The head is big so it reads from across the room.
func _driver_mesh(color: Color, hat: String) -> ArrayMesh:
	var m := Models.Mesher.new()
	var head := Vector3(0, 1.25, 0)
	m.cylinder(Vector3(0, 0.3, 0), 0.62, 0.42, 0.6, color.darkened(0.15))
	m.ball(head, Vector3(1.0, 0.95, 0.95), color.lightened(0.45), 14, 9)
	for x: float in [-0.34, 0.34]:
		m.ball(head + Vector3(x, 0.08, 0.9), Vector3(0.15, 0.19, 0.09), INK, 8, 4)
		m.ball(head + Vector3(x * 1.7, -0.2, 0.77), Vector3(0.14, 0.09, 0.08), Color("#f28b8b"), 6, 3)
	m.ball(head + Vector3(0, -0.34, 0.87), Vector3(0.24, 0.09, 0.09), INK, 8, 4)
	var top := head + Vector3(0, 0.95, 0)
	var deep := color.darkened(0.2)
	match hat:
		"ears":
			for x: float in [-0.65, 0.65]:
				m.ball(top + Vector3(x, -0.1, 0), Vector3(0.34, 0.45, 0.2), deep, 8, 5)
		"antenna":
			m.cylinder(top + Vector3(0, 0.3, 0), 0.07, 0.07, 0.6, INK, 6)
			m.ball(top + Vector3(0, 0.68, 0), Vector3.ONE * 0.22, WHITE, 8, 5)
		"bow":
			for x: float in [-1.0, 1.0]:
				m.cylinder(top + Vector3(x * 0.32, 0.12, 0), 0.04, 0.3, 0.55, WHITE, 8,
					Basis(Vector3.BACK, -x * PI / 2.0))
			m.ball(top + Vector3(0, 0.12, 0), Vector3.ONE * 0.16, deep, 8, 4)
		"cap":
			m.ball(head + Vector3(0, 0.45, 0), Vector3(1.03, 0.68, 0.98), deep, 12, 4, Basis.IDENTITY, PI / 2.0)
			m.box(head + Vector3(0, 0.5, 0.95), Vector3(0.9, 0.12, 0.6), deep)
		"tuft":
			for x: float in [-1.0, 0.0, 1.0]:
				m.cylinder(top + Vector3(x * 0.24, 0.18, 0), 0.18, 0.0, 0.6, WOOD, 7, Basis(Vector3.BACK, -x * 0.5))
		"crown":
			var gold := Color("#ffd23f")
			m.cylinder(top + Vector3(0, 0.02, 0), 0.55, 0.62, 0.3, gold, 10)
			for i in 5:
				var a := TAU * i / 5.0 + PI / 2.0
				m.cylinder(top + Vector3(cos(a) * 0.48, 0.33, sin(a) * 0.48), 0.17, 0.0, 0.4, gold, 6)
	return m.mesh(_material)


func _wheel_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	var side := Basis(Vector3.BACK, PI / 2.0)
	m.cylinder(Vector3.ZERO, WHEEL_RADIUS, WHEEL_RADIUS, 0.45, INK, 12, side)
	m.cylinder(Vector3.ZERO, 0.25, 0.25, 0.5, CREAM, 8, side)
	m.box(Vector3.ZERO, Vector3(0.54, 0.09, 0.8), Color("#8a8a86"))
	return m.mesh(_material)


## The wind-up key at the back of a car; it turns around its stem.
func _key_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	var metal := Color("#c9ced6")
	m.cylinder(Vector3.ZERO, 0.11, 0.11, 0.6, metal, 6, Basis(Vector3.RIGHT, PI / 2.0))
	for x: float in [-0.35, 0.35]:
		m.ball(Vector3(x, 0, 0.35), Vector3(0.34, 0.26, 0.09), metal, 8, 4)
	return m.mesh(_material)


func _rabbit_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	# Faces +X or, turned round, -X; it crosses the road along Z looking at the viewer's side.
	m.ball(Vector3(0, 0.6, -0.15), Vector3(0.55, 0.55, 0.75), WHITE, 10, 6)
	m.ball(Vector3(0, 1.3, 0.4), Vector3.ONE * 0.45, WHITE, 10, 6)
	for x: float in [-0.2, 0.2]:
		m.ball(Vector3(x, 2.0, 0.3), Vector3(0.12, 0.5, 0.1), WHITE, 8, 4)
		m.ball(Vector3(x * 0.9, 1.38, 0.82), Vector3.ONE * 0.07, INK, 6, 3)
	m.ball(Vector3(0, 0.75, -0.9), Vector3.ONE * 0.24, Color("#f3efe6"), 8, 4)
	return m.mesh(_material)


## Ground, road, ramps, pads, buildings, fence and all baked shade in one mesh; trees, bushes and bolts repeated.
func _build_standing() -> void:
	var m := Models.Mesher.new()
	m.quad(Vector3(-200, 0, -150), Vector3(200, 0, -150), Vector3(200, 0, 150), Vector3(-200, 0, 150), GRASS)
	_road(m)
	for ramp in Track.RAMPS:
		_ramp(m, ramp.at, ramp.side)
	for s: float in [Track.STRAIGHT_X + Track.ARC + 4.0, Track.LAP - Track.ARC - 4.0]:
		_pad(m, s)
	_town(m)
	_instance(m.mesh(_material), "Standing", false)

	var trees: Array = []
	for at: Vector2 in [Vector2(-18, -6), Vector2(-18.5, 0), Vector2(-17.5, 6), Vector2(18, -6), Vector2(18.5, 0.5),
			Vector2(17.5, 6), Vector2(-4.5, -6.5), Vector2(4.5, -6.5), Vector2(0, 6), Vector2(-30, -16),
			Vector2(-31, -5), Vector2(-30, 9), Vector2(30, -14), Vector2(31, 2), Vector2(29, 14), Vector2(-14, -20),
			Vector2(3, -19.5), Vector2(18, -20)]:
		trees.append(Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.y)))
	_multi(_tree_mesh(), "Trees", trees, false)
	var bushes: Array = []
	for at: Vector2 in [Vector2(-16, -7), Vector2(-11, -7), Vector2(11, -7), Vector2(16, -7), Vector2(-16, 7),
			Vector2(-3.5, 6.8), Vector2(3.5, 6.8), Vector2(16, 7), Vector2(-10, 0), Vector2(10, 0), Vector2(-29, 1),
			Vector2(29, -6), Vector2(-7, -19), Vector2(11, -19), Vector2(-24, -17), Vector2(25, -17)]:
		bushes.append(Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.y)))
	_multi(_bush_mesh(), "Bushes", bushes, false)
	var bolts: Array = []
	for spot: Vector2 in [Vector2(26, -1.4), Vector2(29, -1.4), Vector2(36, 1.4), Vector2(39, 1.4), Vector2(56, -1.4),
			Vector2(59, 1.4), Vector2(90, -1.6), Vector2(93, -1.6), Vector2(100, 1.4), Vector2(103, 1.4),
			Vector2(123, -1.4), Vector2(126, 1.4)]:
		var road := Track.at(spot.x, spot.y)
		bolts.append(Transform3D(Basis(Vector3.UP, spot.x), road.pos))
	_multi(_bolt_mesh(), "Bolts", bolts, false)


## A point of the road: s along it, lateral across, y up.
func _on_road(s: float, lateral: float, y: float) -> Vector3:
	return Track.at(s, lateral).pos + Vector3.UP * y


func _strip(m: RefCounted, from: float, to: float, left: float, right: float, y: float, color: Color) -> void:
	m.quad(_on_road(from, left, y), _on_road(to, left, y), _on_road(to, right, y), _on_road(from, right, y), color)


func _road(m: RefCounted) -> void:
	var half := Track.ROAD_HALF
	var steps := 160
	for i in steps:
		var a := Track.LAP * i / steps
		var b := Track.LAP * (i + 1) / steps
		_strip(m, a, b, -half - 0.35, half + 0.35, 0.02, Color("#6d6a62"))
		_strip(m, a, b, -half, half, 0.04, ROAD)
	for i in 32:
		var a := Track.LAP * i / 32.0
		_strip(m, a, a + 1.8, -0.12, 0.12, 0.06, WHITE)
	for row in 2:
		for i in 8:
			var left := -half + i * half / 4.0
			var from := Track.FINISH + row * 0.7
			_strip(m, from, from + 0.7, left, left + half / 4.0, 0.08, INK if (i + row) % 2 == 0 else WHITE)


func _ramp(m: RefCounted, at: float, side: float) -> void:
	var near := 0.0
	var far := side * Track.ROAD_HALF
	var end := at + Track.RAMP_LENGTH
	var high := Track.RAMP_HEIGHT
	var top := Color("#8e6bd1")
	var deep := Color("#5b3f98")
	var a := _on_road(at, near, 0.08)
	var b := _on_road(at, far, 0.08)
	var c := _on_road(end, far, high)
	var d := _on_road(end, near, high)
	m.quad(a, b, c, d, top)
	var c0 := _on_road(end, far, 0.0)
	var d0 := _on_road(end, near, 0.0)
	var forward: Vector3 = Track.at(at).forward
	var inward: Vector3 = Track.at(at).inward
	m.quad(d, c, c0, d0, deep, forward)
	m.flat(b, c0, c, deep, inward * side)
	m.flat(a, d0, d, deep, -inward * side)
	for k in 2:
		var u := 0.25 + 0.35 * k
		var middle := far * 0.5
		for wing: float in [-1.0, 1.0]:
			var tip := _on_road(at + (u + 0.25) * Track.RAMP_LENGTH, middle, high * (u + 0.25) + 0.12)
			var tail := _on_road(at + u * Track.RAMP_LENGTH, middle + wing * 0.9, high * u + 0.12)
			var back := _on_road(at + (u - 0.12) * Track.RAMP_LENGTH, middle + wing * 0.9, high * (u - 0.12) + 0.12)
			var notch := _on_road(at + (u + 0.13) * Track.RAMP_LENGTH, middle, high * (u + 0.13) + 0.12)
			m.quad(tip, tail, back, notch, WHITE)


func _pad(m: RefCounted, s: float) -> void:
	_strip(m, s, s + 3.0, -2.6, 0.2, 0.07, Color("#f08a24"))
	for k in 2:
		var from := s + 0.5 + k * 1.1
		for wing: float in [-2.1, -0.3]:
			m.quad(_on_road(from + 0.9, -1.2, 0.09), _on_road(from + 0.3, wing, 0.09), _on_road(from, wing, 0.09),
				_on_road(from + 0.5, -1.2, 0.09), WHITE)


func _town(m: RefCounted) -> void:
	m.disc(Vector3(0, 0.02, 0), Vector2(7.0, 4.0), PLAZA, 24)
	# The fountain, on its shade.
	m.disc(Vector3(0.4, 0.04, 0.3), Vector2(2.0, 2.0), PLAZA.darkened(0.18))
	m.cylinder(Vector3(0, 0.3, 0), 1.7, 1.7, 0.6, CREAM, 14)
	m.cylinder(Vector3(0, 0.62, 0), 1.4, 1.4, 0.08, Color("#6fb7e9"), 14)
	m.cylinder(Vector3(0, 1.1, 0), 0.3, 0.22, 1.1, CREAM, 8)
	m.ball(Vector3(0, 1.8, 0), Vector3.ONE * 0.45, Color("#6fb7e9"), 8, 5)
	var lots: Array[Vector3] = [Vector3(-13.5, 0, -3.8), Vector3(-8.5, 0, -4.6), Vector3(0, 0, -5.8),
		Vector3(8.5, 0, -4.6), Vector3(13.5, 0, -3.8), Vector3(-13.5, 0, 3.4), Vector3(13.5, 0, 3.4),
		Vector3(-7.5, 0, 4.6)]
	for i in lots.size():
		_house(m, lots[i], COLORS[(i + 2) % COLORS.size()], 2.6 + 0.3 * (i % 3))
	# A bench stand on the last lot.
	m.disc(Vector3(8.2, 0.04, 5.0), Vector2(2.0, 1.0), GRASS.darkened(0.2))
	m.box(Vector3(7.6, 0.6, 4.6), Vector3(3.0, 0.25, 0.9), WOOD)
	m.box(Vector3(7.6, 1.1, 4.2), Vector3(3.0, 0.6, 0.2), WOOD)
	for x: float in [6.4, 8.8]:
		m.box(Vector3(x, 0.25, 4.6), Vector3(0.25, 0.5, 0.8), INK)
	_fence(m, Vector2(-19.7, -7.9), Vector2(19.7, -7.9))
	_fence(m, Vector2(-19.7, 7.9), Vector2(19.7, 7.9))


func _house(m: RefCounted, at: Vector3, roof: Color, width: float) -> void:
	var depth := 2.4
	var wall := 2.0
	m.disc(at + Vector3(0.9, 0.04, 0.8), Vector2(width * 0.75, depth * 0.75), GRASS.darkened(0.2), 16)
	m.box(at + Vector3(0, wall * 0.5, 0), Vector3(width, wall, depth), CREAM)
	var x := width * 0.5 + 0.25
	var z := depth * 0.5 + 0.25
	var ridge_left := at + Vector3(-x, wall + 1.3, 0)
	var ridge_right := at + Vector3(x, wall + 1.3, 0)
	for side: float in [-1.0, 1.0]:
		m.quad(at + Vector3(-x, wall, side * z), at + Vector3(x, wall, side * z), ridge_right, ridge_left, roof,
			Vector3(0, 1, side))
	for end: float in [-1.0, 1.0]:
		var ridge := ridge_right if end > 0.0 else ridge_left
		m.flat(at + Vector3(end * x, wall, -z), at + Vector3(end * x, wall, z), ridge, roof.darkened(0.2),
			Vector3(end, 0, 0))
	var front := at + Vector3(0, 0, depth * 0.5 + 0.03)
	m.box(front + Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.06), WOOD)
	for side: float in [-1.0, 1.0]:
		m.box(front + Vector3(side * width * 0.3, 1.2, 0), Vector3(0.55, 0.55, 0.06), Color("#7cc8f8"))


func _fence(m: RefCounted, from: Vector2, to: Vector2) -> void:
	var a := Vector3(from.x, 0, from.y)
	var b := Vector3(to.x, 0, to.y)
	var posts := int(a.distance_to(b) / 2.0)
	for i in posts + 1:
		var p := a.lerp(b, float(i) / posts)
		m.box(p + Vector3(0, 0.45, 0), Vector3(0.25, 0.9, 0.25), CREAM)
	m.box((a + b) * 0.5 + Vector3(0, 0.65, 0), Vector3(a.distance_to(b), 0.16, 0.1), CREAM)
	m.quad(a + Vector3(0, 0.03, 0.1), b + Vector3(0, 0.03, 0.1), b + Vector3(0.3, 0.03, 0.55),
		a + Vector3(0.3, 0.03, 0.55), GRASS.darkened(0.18))


func _tree_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	m.disc(Vector3(0.9, 0.05, 0.7), Vector2(1.5, 1.1), GRASS.darkened(0.2))
	m.cylinder(Vector3(0, 0.6, 0), 0.3, 0.22, 1.2, WOOD, 6)
	m.ball(Vector3(0, 2.0, 0), Vector3(1.3, 1.2, 1.3), LEAVES, 10, 6)
	m.ball(Vector3(0.2, 3.0, 0.1), Vector3(0.8, 0.75, 0.8), LEAVES.lightened(0.12), 8, 5)
	return m.mesh(_material)


func _bush_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	m.disc(Vector3(0.45, 0.05, 0.35), Vector2(1.1, 0.75), GRASS.darkened(0.2))
	m.ball(Vector3(-0.3, 0.45, 0), Vector3(0.65, 0.55, 0.65), LEAVES, 8, 5)
	m.ball(Vector3(0.4, 0.35, 0.15), Vector3(0.5, 0.42, 0.5), LEAVES.lightened(0.12), 8, 5)
	return m.mesh(_material)


## A nut-like bolt standing on the road, with its shade.
func _bolt_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	m.disc(Vector3(0.25, 0.07, 0.2), Vector2(0.55, 0.45), ROAD.darkened(0.22), 8)
	m.cylinder(Vector3(0, 0.3, 0), 0.55, 0.55, 0.35, Color("#ffd23f"), 6)
	m.cylinder(Vector3(0, 0.55, 0), 0.22, 0.18, 0.15, WHITE, 8)
	return m.mesh(_material)
