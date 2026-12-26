## --scene=houses: a self-running speed trial of the trophy street (plan section 6, T0), never part of the game. It
## shows 4 houses of 5 floors and 8 of 8, each still and with the camera gliding to one house while its newest floor
## falls in, and prints one SPEED-FINAL line a part. --seconds=N sets a part's length, --moves=0 stops the prizes'
## own movement, --shots=<folder> saves pictures on a PC.
extends Node3D

signal finished
signal back_requested

const Parts := preload("res://scripts/house_trial/trial_parts.gd")
const Street := preload("res://scripts/house_trial/trial_street.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const HouseSky := preload("res://scripts/house/house_sky.gd")
const Paint := preload("res://scripts/house/house_paint.gd")
const Light := preload("res://scripts/house/house_light.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Flags := preload("res://scripts/flags.gd")
const Graphics := preload("res://scripts/graphics.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

## The trial's own name for holding the prizes still (--moves=0).
const HOLD := &"trial"
## The TV's picture, which a PC's window is scaled to.
const SIZE := Vector2i(1920, 1080)
## The house the camera goes to, counted from the left.
const CHOSEN := 1
## When in a gliding part the camera moves, the roof rises and the floor falls, as shares of the part.
const GLIDE: Vector2 = Vector2(0.15, 0.45)
const RISE: Vector2 = Vector2(0.15, 0.3)
const FALL: Vector2 = Vector2(0.3, 0.45)
## How far the crown climbs while the camera goes close, in the town's units.
const CROWN_LEAVES := 6.0
## Where in a part --shots takes its pictures.
const SHOTS: Array[float] = [0.02, 0.3, 0.38, 0.9]

var flags: Flags
var safe: Variant = null
var graphics: Graphics
var results: SpeedResults = null
## The SPEED-FINAL lines so far, one a part.
var lines: Array[String] = []

var _kit := Kit.new()
var _camera := Camera3D.new()
var _street: Street
var _surround: Node3D
var _part := -1
var _at_s := 0.0
var _ms: Array[float] = []
var _most := {"triangles": 0, "draws": 0}
var _sums := Vector2.ZERO
var _last_usec := 0
var _shot := 0
var _scaled := []


func _enter_tree() -> void:
	if flags == null:
		flags = Flags.parse([])
	if graphics == null:
		graphics = Graphics.new()
	graphics.use_flags(flags)
	graphics.apply(get_viewport())


func _ready() -> void:
	var window := get_window()
	_scaled = [window.content_scale_mode, window.content_scale_size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_size = SIZE
	_light()
	_camera.fov = Layout.FOV_DEG
	_camera.far = 500.0
	add_child(_camera)
	_camera.make_current()
	_surround = HouseSky.build(self, _kit)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_next_part()


func _exit_tree() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)
	Paint.release(HOLD)
	graphics.restore()
	var window := get_window()
	window.content_scale_mode = _scaled[0]
	window.content_scale_size = _scaled[1]


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_usec) / 1000.0 if _last_usec > 0 else 0.0
	_last_usec = now
	advance(ms)


## One picture that took `ms`: counts it once the part has settled, moves the scene on, and ends the part.
func advance(ms: float) -> void:
	if _part >= Parts.PARTS.size():
		return
	_at_s += ms / 1000.0
	var length := _length()
	if _at_s > Parts.SETTLE_S:
		_count(ms)
	var share := clampf((_at_s - Parts.SETTLE_S) / length, 0.0, 1.0)
	_pose(share)
	_take_shot(share)
	if _at_s >= Parts.SETTLE_S + length:
		_end_part()


func _length() -> float:
	return float(flags.seconds) if flags.given.has("--seconds") else Parts.PART_S


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = HouseSky.SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Light.AIR_COLOR
	env.ambient_light_energy = Light.AIR_ENERGY
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Light.SUN_COLOR
	sun.light_energy = Light.SUN_ENERGY
	sun.shadow_enabled = false
	sun.basis = Basis.looking_at(Plants.SUN_WAY.normalized())
	add_child(sun)


func _next_part() -> void:
	_part += 1
	_at_s = 0.0
	_shot = 0
	_ms.clear()
	_most = {"triangles": 0, "draws": 0}
	_sums = Vector2.ZERO
	if _part >= Parts.PARTS.size():
		_finish()
		return
	var count: int = Parts.PARTS[_part][0]
	if _street == null or _street.houses.size() != count:
		if _street != null:
			_street.free()
		_street = Street.new()
		add_child(_street)
		_street.build(count, Parts.FLOORS_OF[count], _kit)
	# After the street: the hold of the one taken down ended with its last house.
	if not flags.moves:
		Paint.hold(HOLD)
	# Building took time that belongs to no picture of the part.
	_last_usec = 0
	_pose(0.0)


# The camera and the chosen house at `share` of the part.
func _pose(share: float) -> void:
	var count := _street.houses.size()
	var view := Vector2(get_viewport().get_visible_rect().size)
	var area := SafeArea.of(get_viewport(), safe)
	var whole := HouseSky.start_camera(count, _street.tallest(), view, area)
	var gliding: bool = Parts.PARTS[_part][1]
	var near := smoothstep(GLIDE.x, GLIDE.y, share) if gliding else 0.0
	# The crown climbs out of the closer view, which would cut it in half.
	HouseSky.show_crown(_surround, true, _street.tallest() + CROWN_LEAVES * near)
	if not gliding:
		_street.drop(CHOSEN, 1.0, 1.0)
		_camera.transform = whole
		return
	var floors := Street.floors_of(CHOSEN, Parts.FLOORS_OF[count])
	var feet: Array[Vector3] = [Layout.places(count)[CHOSEN]]
	var close := Layout.close(feet, Layout.shown_from(floors, Layout.PHONE_FLOORS), _street.tallest(), view, area)
	_camera.transform = whole.interpolate_with(close, near)
	_street.drop(CHOSEN, smoothstep(RISE.x, RISE.y, share), smoothstep(FALL.x, FALL.y, share))


func _count(ms: float) -> void:
	_ms.append(ms)
	var sample := SpeedLog.sample(get_viewport())
	_most.triangles = maxi(_most.triangles, sample.prims)
	_most.draws = maxi(_most.draws, sample.draws)
	_sums += Vector2(sample.gpu_ms, sample.cpu_ms)


func _end_part() -> void:
	var n := maxi(_ms.size(), 1)
	var shown := {"triangles": _most.triangles, "draws": _most.draws, "gpu_ms": "%.2f" % (_sums.x / n),
		"cpu_ms": "%.2f" % (_sums.y / n), "moves": int(flags.moves)}
	var drawn := graphics.drawn_size(get_viewport().get_visible_rect().size)
	shown.merge({"size": "%dx%d" % [drawn.x, drawn.y], "msaa": graphics.msaa(), "renderer": "%s/%s" % [
		RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()]})
	var glide: bool = Parts.PARTS[_part][1]
	lines.append(SpeedLog.put(Parts.line(Parts.name_of(Parts.PARTS[_part][0], glide), _ms, shown)))
	_next_part()


# The lines stay on the screen, to be read from a photo too.
func _finish() -> void:
	var rows: Array[String] = []
	for line in lines:
		var words := line.split(" ")
		rows.append(" ".join(words.slice(2, 8)))
		rows.append(" ".join(words.slice(8, 13)))
	var layer := CanvasLayer.new()
	add_child(layer)
	var area := SafeArea.of(get_viewport(), safe)
	layer.add_child(SpeedLog.panel(rows, get_viewport().get_visible_rect().size, area))
	var back := SpeedLog.corner_button("Back", area, 0)
	back.pressed.connect(back_requested.emit)
	layer.add_child(back)
	finished.emit()


func _take_shot(share: float) -> void:
	if flags.shots == "" or _shot >= SHOTS.size() or share < SHOTS[_shot]:
		return
	var path := "%s/%s_%d.png" % [flags.shots,Parts.name_of(Parts.PARTS[_part][0], Parts.PARTS[_part][1]), _shot]
	_shot += 1
	var error := get_viewport().get_texture().get_image().save_png(path)
	if error != OK:
		push_error("no picture at %s: %d" % [path, error])
