## Rally's prizes for a floor of a trophy house, as plain arrays like a statue's (HouseStatue), so that the house treats
## every prize alike: a gold or silver cup beside the player's car with their toy at the wheel, or the car alone.
## Few and large shapes, at most 500 triangles a cup or car: they are seen about 50 to 140 px high.
## What these functions return is built once a look and shared: read it, never write into it.
extends RefCounted

const HouseStatue := preload("res://scripts/house/house_statue.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Stand := preload("res://scripts/town/town_stand.gd")

## Silver is darker than gold by far more than its missing hue, so that the two differ for every eye.
const GOLD: Array[Color] = [Color("#ffc21a"), Color("#ffda55"), Color("#e39a12"), Color("#fff3b8")]
const SILVER: Array[Color] = [Color("#7d89a3"), Color("#adb9cf"), Color("#545f78"), Color("#e4ebf7")]
## The tones of a metal: the body, the rims that catch the light, the shaded parts and the shine.
enum Tone { BODY, LIGHT, DEEP, SHINE }

## A car is built in the race's car units and made this much larger: a little lower than a cup, which is the prize.
const CAR_SCALE := 8.2
## The car's nose points to the left and toward the viewer; the toy looks out of the picture.
const CAR_TURN_DEG := 122.0
const HEAD_TURN_DEG := -18.0
## The head's middle in car units, and its half sizes: large, to be a face at 50 px.
const HEAD_AT := Vector3(0, 2.6, 0.3)
const HEAD := Vector3(1.38, 1.3, 1.3)
## Between the cup and the car, in cup units.
const GAP := 4.0

static var _built: Dictionary[String, HouseStatue] = {}


## The prize of a floor won with this many stars: 3 the gold cup and the car, 2 the silver cup and the car, 1 the car.
static func of(stars: int, look: PlayerLook) -> HouseStatue:
	if stars <= 1:
		return car(look)
	var key := "floor %d %s %s" % [stars, look.paint_key(), look.hat]
	if not _built.has(key):
		_built[key] = _side_by_side(gold(look.ink()) if stars >= 3 else silver(look.ink()), car(look))
	return _built[key]


static func gold(ink: Color) -> HouseStatue:
	return _cup(GOLD, ink)


static func silver(ink: Color) -> HouseStatue:
	return _cup(SILVER, ink)


## The player's car with their toy at the wheel, in their color and hat.
static func car(look: PlayerLook) -> HouseStatue:
	var key := "car %s %s" % [look.paint_key(), look.hat]
	if not _built.has(key):
		_built[key] = _car(look.ink(), CarParts.worn(look.drawn_hat()))
	return _built[key]


static func _cup(metal: Array[Color], ink: Color) -> HouseStatue:
	var key := "cup %s %s" % [metal[Tone.BODY].to_html(), ink.to_html()]
	if _built.has(key):
		return _built[key]
	var m := Models.Mesher.new()
	# A dish in the player's color with a green top, as the town's stands have.
	_turned(m, Vector3(17.0, 16.0, 3.4), 0.0, ink, 14)
	m.disc(Vector3(0, 3.5, 0), Vector2(13.5, 13.5), Stand.GRASS, 14)
	_turned(m, Vector3(11.0, 7.0, 4.6), 3.4, metal[Tone.DEEP], 12)
	_turned(m, Vector3(4.0, 4.0, 6.0), 8.0, metal[Tone.BODY], 8)
	_turned(m, Vector3(5.0, 14.0, 9.0), 14.0, metal[Tone.BODY], 14)
	_turned(m, Vector3(14.0, 16.0, 13.0), 23.0, metal[Tone.BODY], 14)
	_turned(m, Vector3(18.0, 18.0, 3.6), 36.0, metal[Tone.LIGHT], 14)
	m.disc(Vector3(0, 39.7, 0), Vector2(14.5, 14.5), metal[Tone.DEEP], 14)
	for side: float in [-1.0, 1.0]:
		_handle(m, side, metal[Tone.LIGHT])
	_star(m, Vector3(0, 27.0, 16.6), 7.0)
	_shine(m, metal[Tone.SHINE])
	_built[key] = _taken(m)
	return _built[key]


# A round piece whose foot is at `foot`; shape is (bottom radius, top radius, height).
static func _turned(m: Models.Mesher, shape: Vector3, foot: float, color: Color, sides: int) -> void:
	m.cylinder(Vector3(0, foot + shape.z * 0.5, 0), shape, color, sides)


static func _handle(m: Models.Mesher, side: float, color: Color) -> void:
	var path: Array[Vector3] = [Vector3(15.0, 34.5, 0), Vector3(23.0, 34.0, 0), Vector3(23.5, 27.0, 0),
		Vector3(19.0, 21.0, 0), Vector3(11.0, 19.0, 0)]
	for i in path.size() - 1:
		var from := path[i] * Vector3(side, 1, 1)
		var way := path[i + 1] * Vector3(side, 1, 1) - from
		# A little longer than the step, so that the bends stay closed.
		m.cylinder(from + way * 0.5, Vector3(2.4, 2.4, way.length() + 1.6), color, 4,
			Basis(Quaternion(Vector3.UP, way.normalized())))


# A bright stripe down the bowl, left of the star: what makes it read as shiny metal.
static func _shine(m: Models.Mesher, color: Color) -> void:
	var low_left := Vector2.from_angle(deg_to_rad(128.0)) * 15.0
	var low_right := Vector2.from_angle(deg_to_rad(119.0)) * 15.0
	var high_left := low_left * 1.1
	var high_right := low_right * 1.1
	m.quad([Vector3(low_left.x, 25.0, low_left.y), Vector3(low_right.x, 25.0, low_right.y),
		Vector3(high_right.x, 35.0, high_right.y), Vector3(high_left.x, 35.0, high_left.y)], color, Vector3.BACK)


# A white five-pointed star facing the front.
static func _star(m: Models.Mesher, middle: Vector3, radius: float) -> void:
	for i in 10:
		var a := Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * radius * (1.0 if i % 2 == 0 else 0.48)
		var b := Vector2.from_angle(PI / 2.0 + TAU * (i + 1) / 10.0) * radius * (0.48 if i % 2 == 0 else 1.0)
		m.flat(middle + Vector3(0, 0, 0.8), middle + Vector3(a.x, a.y, 0), middle + Vector3(b.x, b.y, 0), Kit.WHITE,
			Vector3.BACK)


static func _car(ink: Color, hat: String) -> HouseStatue:
	var body := Models.Mesher.new()
	_body(body, ink)
	for at: Vector3 in CarParts.WHEEL_AT:
		_wheel(body, at)
	body.cylinder(Vector3(0, 1.45, HEAD_AT.z), Vector3(0.7, 0.5, 0.6), ink.darkened(0.15), 6)
	var head := Models.Mesher.new()
	_face(head, ink)
	_hat(head, ink.darkened(0.2), hat)
	var turn := Basis(Vector3.UP, deg_to_rad(CAR_TURN_DEG)).scaled(Vector3.ONE * CAR_SCALE)
	var head_turn := Basis(Vector3.UP, deg_to_rad(HEAD_TURN_DEG)).scaled(Vector3.ONE * CAR_SCALE)
	var out := _empty()
	_append(out, _taken(body), Transform3D(turn, Vector3.ZERO))
	_append(out, _taken(head), Transform3D(head_turn, turn * HEAD_AT))
	return _standing(out)


# The toy car's body, nose toward -z: eight sides and a soft edge round the top.
static func _body(m: Models.Mesher, ink: Color) -> void:
	var rim := _eight(Vector2(1.0, 2.05), 0.55)
	var inner := _eight(Vector2(0.78, 1.83), 0.45)
	for i in rim.size():
		var j := (i + 1) % rim.size()
		var out := Vector3(rim[i].x + rim[j].x, 0, rim[i].y + rim[j].y)
		var low: Array[Vector3] = [Vector3(rim[i].x, 0.4, rim[i].y), Vector3(rim[j].x, 0.4, rim[j].y)]
		var high: Array[Vector3] = [Vector3(rim[i].x, 1.05, rim[i].y), Vector3(rim[j].x, 1.05, rim[j].y)]
		var top: Array[Vector3] = [Vector3(inner[i].x, 1.3, inner[i].y), Vector3(inner[j].x, 1.3, inner[j].y)]
		m.quad([low[0], low[1], high[1], high[0]], ink, out)
		m.quad([high[0], high[1], top[1], top[0]], ink, out + Vector3.UP)
		m.flat(Vector3(0, 1.3, 0), top[0], top[1], ink, Vector3.UP)
	m.box(Vector3(0, 1.33, -1.15), Vector3(0.5, 0.1, 1.2), Kit.WHITE)
	m.box(Vector3(0, 1.32, 0.35), Vector3(1.5, 0.12, 1.6), ink.darkened(0.3))
	m.box(Vector3(0, 0.55, -2.05), Vector3(1.4, 0.28, 0.25), Kit.INK)
	for x: float in [-0.5, 0.5]:
		m.ball(Vector3(x, 0.92, -2.02), Vector3(0.27, 0.27, 0.16), Color("#fff6b0"), Vector2i(4, 2))


static func _eight(half: Vector2, corner: float) -> Array[Vector2]:
	return [Vector2(half.x, half.y - corner), Vector2(half.x - corner, half.y), Vector2(corner - half.x, half.y),
		Vector2(-half.x, half.y - corner), Vector2(-half.x, corner - half.y), Vector2(corner - half.x, -half.y),
		Vector2(half.x - corner, -half.y), Vector2(half.x, corner - half.y)]


# A dark tire with a pale hub on its outer side.
static func _wheel(m: Models.Mesher, at: Vector3) -> void:
	var radius := CarParts.WHEEL_RADIUS * 1.15
	var middle := Vector3(at.x * 1.12, radius, at.z)
	m.cylinder(middle, Vector3(radius, radius, 0.5), Kit.INK, 7, Basis(Vector3.BACK, PI / 2.0))
	var out := Vector3(signf(at.x), 0, 0)
	var hub := middle + out * 0.27
	for i in 6:
		var a := Vector2.from_angle(TAU * i / 6.0) * radius * 0.52
		var b := Vector2.from_angle(TAU * (i + 1) / 6.0) * radius * 0.52
		m.flat(hub, hub + Vector3(0, a.y, a.x), hub + Vector3(0, b.y, b.x), Kit.CREAM, out)


# The head around its own middle, the face toward +z.
static func _face(m: Models.Mesher, ink: Color) -> void:
	m.ball(Vector3.ZERO, HEAD, ink.lightened(0.45), Vector2i(10, 5))
	for x: float in [-0.48, 0.48]:
		m.ball(Vector3(x, 0.1, 1.19), Vector3(0.23, 0.3, 0.12), Kit.INK, Vector2i(5, 3))
		m.flat(Vector3(x - 0.09, 0.2, 1.33), Vector3(x + 0.07, 0.24, 1.33), Vector3(x, 0.09, 1.33), Kit.WHITE,
			Vector3.BACK)
		m.ball(Vector3(x * 1.68, -0.28, 1.03), Vector3(0.19, 0.12, 0.1), Color("#f28b8b"), Vector2i(5, 2))
	var smile: Array[Vector2] = [Vector2(-0.32, -0.36), Vector2(-0.12, -0.5), Vector2(0.12, -0.5),
		Vector2(0.32, -0.36)]
	for i in smile.size() - 1:
		var a := smile[i]
		var b := smile[i + 1]
		m.quad([Vector3(a.x, a.y, 1.27), Vector3(b.x, b.y, 1.27), Vector3(b.x, b.y - 0.1, 1.25),
			Vector3(a.x, a.y - 0.1, 1.25)], Kit.INK, Vector3.BACK)


static func _hat(m: Models.Mesher, deep: Color, hat: String) -> void:
	var top := Vector3(0, HEAD.y, 0)
	match hat:
		"ears":
			for x: float in [-0.9, 0.9]:
				m.ball(top + Vector3(x, -0.1, 0), Vector3(0.48, 0.6, 0.25), deep, Vector2i(8, 3))
		"antenna":
			m.cylinder(top + Vector3(0, 0.35, 0), Vector3(0.11, 0.11, 0.8), Kit.INK, 4)
			m.ball(top + Vector3(0, 0.95, 0), Vector3.ONE * 0.32, Kit.WHITE, Vector2i(6, 4))
		"bow":
			for x: float in [-1.0, 1.0]:
				m.cylinder(top + Vector3(x * 0.45, 0.2, 0), Vector3(0.06, 0.45, 0.8), Kit.WHITE, 6,
					Basis(Vector3.BACK, -x * PI / 2.0))
			m.ball(top + Vector3(0, 0.2, 0), Vector3.ONE * 0.26, deep, Vector2i(6, 3))
		CarParts.CAP_SIDE:
			m.ball(Vector3(0, 0.6, 0), Vector3(1.42, 0.95, 1.36), deep, Vector2i(8, 3), PI / 2.0)
			m.box(Vector3(1.45, 0.72, 0.2), Vector3(0.9, 0.18, 1.1), deep)
		"tuft":
			for i in 5:
				var lean := Basis(Vector3.BACK, (i - 2) * 0.55)
				m.cylinder(top + lean * Vector3(0, 0.4, 0), Vector3(0.28, 0.0, 1.0), Kit.WOOD, 5, lean)
		"party":
			for i in 3:
				var low := 0.85 * (1.0 - i / 3.0)
				m.cylinder(top + Vector3(0, -0.2 + 0.45 * (i + 0.5), 0), Vector3(low, low - 0.85 / 3.0, 0.45),
					Kit.WHITE if i == 1 else deep, 6)
			m.ball(top + Vector3(0, 1.2, 0), Vector3.ONE * 0.3, Kit.WHITE, Vector2i(6, 3))


static func _empty() -> HouseStatue:
	var out := HouseStatue.new()
	out.arrays.resize(Mesh.ARRAY_MAX)
	out.arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	out.arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	out.arrays[Mesh.ARRAY_COLOR] = PackedColorArray()
	return out


# What a mesher holds, as a prize.
static func _taken(m: Models.Mesher) -> HouseStatue:
	var arrays := m.mesh(null).surface_get_arrays(0)
	var out := _empty()
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		out.arrays[slot] = arrays[slot]
	out.bounds = _box(arrays[Mesh.ARRAY_VERTEX])
	return out


static func _points_of(prize: HouseStatue) -> PackedVector3Array:
	var points: PackedVector3Array = prize.arrays[Mesh.ARRAY_VERTEX]
	return points


static func _box(points: PackedVector3Array) -> AABB:
	var out := AABB(points[0], Vector3.ZERO)
	for p in points:
		out = out.expand(p)
	return out


# Adds `part`, moved to its place, to `out`; the caller sets the bounds when all is in.
static func _append(out: HouseStatue, part: HouseStatue, place: Transform3D) -> void:
	var points: PackedVector3Array = out.arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = out.arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = out.arrays[Mesh.ARRAY_COLOR]
	points.append_array(place * _points_of(part))
	for n: Vector3 in part.arrays[Mesh.ARRAY_NORMAL]:
		normals.append((place.basis * n).normalized())
	var added: PackedColorArray = part.arrays[Mesh.ARRAY_COLOR]
	colors.append_array(added)
	out.arrays[Mesh.ARRAY_VERTEX] = points
	out.arrays[Mesh.ARRAY_NORMAL] = normals
	out.arrays[Mesh.ARRAY_COLOR] = colors


# The same prize with its foot at y = 0 and its middle at x = 0 and z = 0.
static func _standing(prize: HouseStatue) -> HouseStatue:
	var box := _box(_points_of(prize))
	var middle := box.get_center()
	var out := _empty()
	_append(out, prize, Transform3D(Basis.IDENTITY, Vector3(-middle.x, -box.position.y, -middle.z)))
	out.bounds = _box(_points_of(out))
	return out


# The cup on the left and the car on the right, the two together in the middle.
static func _side_by_side(cup: HouseStatue, toy_car: HouseStatue) -> HouseStatue:
	var out := _empty()
	_append(out, cup, Transform3D(Basis.IDENTITY, Vector3(-GAP * 0.5 - cup.bounds.end.x, 0, 0)))
	_append(out, toy_car, Transform3D(Basis.IDENTITY, Vector3(GAP * 0.5 - toy_car.bounds.position.x, 0, 0)))
	var box := _box(_points_of(out))
	var moved := Transform3D(Basis.IDENTITY, Vector3(-box.get_center().x, 0, 0))
	var centered := _empty()
	_append(centered, out, moved)
	centered.bounds = moved * box
	return centered
