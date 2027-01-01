## The three fireworks of the ending, all in one multimesh and one draw: a pink ball with a gold heart, a blue ball with
## a violet ring and crackle, a golden one whose trails hang down. Every spark is written once, here; after that the
## shader moves it, and the script sets one number a picture: the time since the reveal started. So a skip and a stall
## show exactly that moment.
##
## The stage is x right, y up, z toward the viewer, around the board's middle, in board units. The caller turns it flat
## on the board (-90 degrees about x) through this node or a parent, and may move it and scale it evenly. The sparks are
## flat cards in the stage's x-y plane, so the stage has to face the camera.
extends MultiMeshInstance3D

const Same := preload("res://scripts/shape/shape_fireworks.gd")
const SHADER := preload("res://scripts/shape/shape_fireworks.gdshader")
const SparkMesh := preload("res://scripts/shape/shape_spark_mesh.gd")

## The kinds of spark, as the shader numbers them.
enum Kind {STAR, ROCKET, LITTER, CRACKLE, CORE}

## Each firework: middle (x, y), when it opens (s), how far it reaches. They open 0.62 s apart. Places and reaches
## keep every ball, and the ring, on a phone's screen left of the end card. They hold until set_places(); the game's
## closer view opens them wider (shape_burst_places.gd).
const PLACES: Array[Vector4] = [Vector4(-20, 17.5, 2.1, 19), Vector4(15, -3, 2.72, 15), Vector4(11, 19, 3.34, 18)]
## Each firework: brake of the air, weight, length of the tail (s), life (s).
const AIRS: Array[Vector4] = [Vector4(10, 13, 0.1, 1.5), Vector4(11, 12, 0.09, 1.45), Vector4(6.5, 27, 0.75, 1.9)]
## Each firework: grain of the tails, when its crackle starts (s after the pop; 9 never), climb (s), rocket's start y.
const MORES: Array[Vector4] = [Vector4(0, 9, 0.62, -38), Vector4(0, 0.5, 0.62, -38), Vector4(1, 9, 0.62, -38)]
## Each firework's first color, its second (gold heart, violet ring) and its dying ember.
const PAINT_A: Array[Color] = [Color("#ff2650"), Color("#12b8ff"), Color("#ff9a1c")]
const PAINT_B: Array[Color] = [Color("#ffae1f"), Color("#a24dff"), Color("#ffc65a")]
const EMBERS: Array[Color] = [Color("#b3324a"), Color("#3a62c9"), Color("#d2551a")]
## The ring's size beside its ball, and its tilt toward the viewer and sideways (rad).
const RING_REACH := 1.38
const RING_TILT_RAD := Vector2(1.12, 0.42)
## How often a second the grains of the hanging trails and the stars brighten, the slowest and the fastest. A picture
## may flash at most three times a second (WCAG 2.3.1), so neither goes over 3.
const GRAIN_HZ := Vector2(1.0, 2.0)
const STAR_HZ := Vector2(1.6, 2.5)
const LITTER_PER_ROCKET := 26
const CRACKLES := 64
## The box around every spark at every time, in stage units: wider than the widest card of the outermost spark.
const CULL_BOX := AABB(Vector3(-90, -46, -1), Vector3(180, 92, 3))
## The tint on the windmill: its strength, how fast it flares and how fast it fades (per s).
const TINT := 1.7
const TINT_RISE := 14.0
const TINT_FALL := 2.3

## Where they open now, as in PLACES.
var places := PackedVector4Array(PLACES)
var _paint := ShaderMaterial.new()
var _directions := PackedColorArray()
var _numbers := PackedColorArray()


func _init() -> void:
	multimesh = _sparks()
	_paint = _material()
	material_override = _paint
	custom_aabb = CULL_BOX
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_time(0.0)


## t_s: the time since the reveal started. Outside the fireworks nothing is drawn.
func set_time(t_s: float) -> void:
	_paint.set_shader_parameter("now", t_s)
	visible = t_s >= begins_s() and t_s <= ends_s()


## When the first rocket leaves.
static func begins_s() -> float:
	return PLACES[0].z - MORES[0].z


## When the last spark is out.
static func ends_s() -> float:
	return PLACES[2].z + AIRS[2].w


## Where each burst opens, in the world: for the windmill shader's burst_at. The node has to be in the tree.
func burst_at() -> PackedVector3Array:
	return places_through(global_transform)


## The same through a transform of the caller's, which needs no tree.
func places_through(to: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for place in places:
		out.append(to * Vector3(place.x, place.y, 0.0))
	return out


## Opens them elsewhere; the opening times stay.
func set_places(to: PackedVector4Array) -> void:
	places = to
	_paint.set_shader_parameter("place", to)


## Each burst's color times its strength at t_s, for the windmill shader's burst_light; black is none. dark is how far
## the evening has fallen, 0 day to 1 dusk: by day the bursts tint nothing.
func burst_light(t_s: float, dark: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for n in PLACES.size():
		var since := t_s - PLACES[n].z
		var strong := 0.0
		if since > 0.0:
			strong = TINT * (1.0 - exp(-since * TINT_RISE)) * exp(-since * TINT_FALL) * dark
		out.append(Vector3(PAINT_A[n].r, PAINT_A[n].g, PAINT_A[n].b) * strong)
	return out


## One spark with the fireworks' shader and numbers. Drawing it once, inside the camera's view, compiles the shader
## before the ending. The caller owns the node.
static func warm_up_node() -> MultiMeshInstance3D:
	var out := MultiMeshInstance3D.new()
	out.name = "FireworksWarmUp"
	out.multimesh = _sparks_of(PackedColorArray([Color(0, 0, 1, 0)]), PackedColorArray([Color(Kind.CORE, 0, 0, 1)]))
	out.material_override = _material()
	out.custom_aabb = CULL_BOX
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _material() -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = SHADER
	# Over the other see-through things on the board.
	out.render_priority = 2
	out.set_shader_parameter("place", PackedVector4Array(PLACES))
	out.set_shader_parameter("air", PackedVector4Array(AIRS))
	out.set_shader_parameter("more", PackedVector4Array(MORES))
	out.set_shader_parameter("paint_a", _colors(PAINT_A))
	out.set_shader_parameter("paint_b", _colors(PAINT_B))
	out.set_shader_parameter("ember", _colors(EMBERS))
	out.set_shader_parameter("grain_hz", GRAIN_HZ)
	out.set_shader_parameter("star_hz", STAR_HZ)
	return out


static func _colors(list: Array[Color]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for color in list:
		out.append(Vector3(color.r, color.g, color.b))
	return out


## The mesh each spark is drawn on, and the two numbers of each spark (the shader's INSTANCE_CUSTOM and COLOR).
static func _sparks_of(directions: PackedColorArray, numbers: PackedColorArray) -> MultiMesh:
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_3D
	out.use_colors = true
	out.use_custom_data = true
	out.mesh = SparkMesh.mesh()
	out.instance_count = directions.size()
	for i in directions.size():
		out.set_instance_transform(i, Transform3D.IDENTITY)
		out.set_instance_custom_data(i, directions[i])
		out.set_instance_color(i, numbers[i])
	return out


## These fireworks' sparks; house_end_burst.gd has its own and shares them.
func _sparks() -> MultiMesh:
	_write_sparks()
	return _sparks_of(_directions, _numbers)


func _write_sparks() -> void:
	_ball(0, 116, 1.0, false)
	_ball(0, 46, 0.52, true)
	_ball(1, 100, 1.0, false)
	_ring(1, 46, RING_REACH, true)
	_ball(2, 96, 1.0, false)
	for n in PLACES.size():
		_add(Color(0, 0, 0, 0), Color(Kind.ROCKET, n * 2, 0.5, 1.0))
		_add(Color(0, 0, 0, 0), Color(Kind.CORE, n * 2, 0.5, 1.0))
		for i in LITTER_PER_ROCKET:
			var way := _on_ball(i, LITTER_PER_ROCKET)
			_add(Color(way.x, way.y, way.z, 1.0), Color(Kind.LITTER, n * 2, (i + 0.5) / LITTER_PER_ROCKET, 1.0))
	# The crackle belongs to the second firework, in both its colors by turns.
	for i in CRACKLES:
		_add(Color(0, 0, 0, 1.0), Color(Kind.CRACKLE, 2 + i % 2, _dice(i, 5), 1.0))


## Sparks in all directions of a ball, evenly but not regularly.
func _ball(n: int, count: int, reach: float, second: bool) -> void:
	for i in count:
		var scatter := Vector3(_dice(i, 1) - 0.5, _dice(i, 2) - 0.5, _dice(i, 3) - 0.5) * 0.22
		var way := (_on_ball(i, count) + scatter).normalized()
		var speed := reach * lerpf(0.9, 1.06, _dice(i, 4))
		var chance := _dice(i, 7 if second else 6)
		_add(Color(way.x, way.y, way.z, speed),
			Color(Kind.STAR, n * 2 + int(second), chance, lerpf(0.8, 1.2, _dice(i, 9))))


## A ring around the ball, tilted toward the viewer.
func _ring(n: int, count: int, reach: float, second: bool) -> void:
	var tilt := Basis(Vector3.BACK, RING_TILT_RAD.y) * Basis(Vector3.RIGHT, RING_TILT_RAD.x)
	for i in count:
		var around := TAU * (i + 0.3 * _dice(i, 11)) / count
		var way := tilt * Vector3(cos(around), sin(around), 0)
		var speed := reach * lerpf(0.985, 1.015, _dice(i, 12))
		_add(Color(way.x, way.y, way.z, speed), Color(Kind.STAR, n * 2 + int(second), _dice(i, 13), 1.0))


## direction: a way (x, y, z) and a speed. numbers: kind, firework * 2 + second color, own chance, size.
func _add(direction: Color, numbers: Color) -> void:
	_directions.append(direction)
	_numbers.append(numbers)


static func _on_ball(i: int, count: int) -> Vector3:
	var z := 1.0 - 2.0 * (i + 0.5) / count
	# The golden angle spreads the points evenly.
	var around := i * 2.399963
	return Vector3(sqrt(1.0 - z * z) * cos(around), sqrt(1.0 - z * z) * sin(around), z)


## A number from 0 to 1 that is the same on every device and at every start.
static func _dice(n: int, kind: int) -> float:
	return fposmod(sin(n * 127.1 + kind * 311.7 + 1.7) * 43758.5453, 1.0)
