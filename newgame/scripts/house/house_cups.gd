## Rally's prizes for a floor of a trophy house, as plain arrays like a statue's (HouseStatue), so that the house treats
## every prize alike: a gold or silver cup beside the player's car with their toy at the wheel, or the car alone. The
## car is the vehicle of the player's animal.
## Few and large shapes, at most 500 triangles a cup or car: they are seen about 50 to 140 px high.
## What these functions return is built once a look and shared: read it, never write into it.
extends RefCounted

const HouseStatue := preload("res://scripts/house/house_statue.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Stand := preload("res://scripts/town/town_stand.gd")
const KeptFew := preload("res://scripts/kept_few.gd")
## Loaded by name when the first car is built: the title's houses bring this script but show no car.
const SMALL_HEAD := "res://scripts/toys/small_head.gd"
## The winner's vehicle, loaded by name for the same reason.
const LIGHT_BODIES := "res://scripts/vehicles/light_bodies.gd"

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
## The head's middle in car units, and its radius: large, to be a face at 50 px.
const HEAD_AT := Vector3(0, 2.6, 0.3)
const HEAD_SIZE := 1.36
## Between the cup and the car, in cup units.
const GAP := 4.0
## The tall floor's car: its size, and on the dish, right of the stem, its back this far before it.
const FOOT_CAR := 0.55
const FOOT_AT := Vector3(11.0, 3.5, 8.0)

## Gold and silver cups of eight colors and eight cars are 2 MB; a floor's prize put together is taken at once.
static var _built := KeptFew.new(2500000)


## The prize of a floor won with this many stars: 3 the gold cup and the car, 2 the silver cup and the car, 1 the car.
## In the tall floor (`tall`) it is one big cup with the car small at its foot: side by side the floor's width would
## hold them to a plain floor's size.
static func of(stars: int, look: PlayerLook, tall := false) -> HouseStatue:
	if stars <= 1:
		return car(look)
	var key := "floor %d %s %s %s" % [stars, look.paint_key(), look.hat, tall]
	if not _built.has(key):
		var cup := gold(look.ink()) if stars >= 3 else silver(look.ink())
		_keep(key, _at_foot(cup, car(look)) if tall else _side_by_side(cup, car(look)))
	return _built.take(key)


static func gold(ink: Color) -> HouseStatue:
	return _cup(GOLD, ink)


static func silver(ink: Color) -> HouseStatue:
	return _cup(SILVER, ink)


## The player's car with their toy at the wheel, in their color, animal, face and hat.
static func car(look: PlayerLook) -> HouseStatue:
	var key := _car_key(look)
	if not _built.has(key):
		_keep(key, _car(look))
	return _built.take(key)


## Makes the head at the wheel for the next car of that look, unless that car is kept: a step of its own, a third of
## the car's work.
static func head_ahead(look: PlayerLook) -> void:
	if not _built.has(_car_key(look)) and not _built.has(_head_key(look)):
		_keep(_head_key(look), _head(look))


static func _car_key(look: PlayerLook) -> String:
	return "car %s %s" % [look.paint_key(), look.hat]


static func _head_key(look: PlayerLook) -> String:
	return "head %s %s" % [look.paint_key(), look.hat]


static func _head(look: PlayerLook) -> HouseStatue:
	var head := Models.Mesher.new()
	(load(SMALL_HEAD) as GDScript).call("add", head, look)
	return _taken(head)


static func _keep(key: String, prize: HouseStatue) -> void:
	# A position and a normal of 12 bytes each and a color of 16 a corner.
	_built.put(key, prize, _points_of(prize).size() * 40)


static func _cup(metal: Array[Color], ink: Color) -> HouseStatue:
	var key := "cup %s %s" % [metal[Tone.BODY].to_html(), ink.to_html()]
	if _built.has(key):
		return _built.take(key)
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
	_keep(key, _taken(m))
	return _built.take(key)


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


static func _car(look: PlayerLook) -> HouseStatue:
	var ink := look.ink()
	var body := Models.Mesher.new()
	(load(LIGHT_BODIES) as GDScript).call("add", body, look.animal, ink)
	body.cylinder(Vector3(0, 1.45, HEAD_AT.z), Vector3(0.7, 0.5, 0.6), ink.darkened(0.15), 6)
	var head: HouseStatue = _built.take(_head_key(look)) if _built.has(_head_key(look)) else _head(look)
	_built.drop(_head_key(look))
	var turn := Basis(Vector3.UP, deg_to_rad(CAR_TURN_DEG)).scaled(Vector3.ONE * CAR_SCALE)
	var head_turn := Basis(Vector3.UP, deg_to_rad(HEAD_TURN_DEG)).scaled(Vector3.ONE * CAR_SCALE * HEAD_SIZE)
	var out := _empty()
	_append(out, _taken(body), Transform3D(turn, Vector3.ZERO))
	_append(out, head, Transform3D(head_turn, turn * HEAD_AT))
	return _standing(out)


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
	out.bounds = HouseStatue.box_of(arrays[Mesh.ARRAY_VERTEX])
	return out


static func _points_of(prize: HouseStatue) -> PackedVector3Array:
	var points: PackedVector3Array = prize.arrays[Mesh.ARRAY_VERTEX]
	return points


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
	var box := HouseStatue.box_of(_points_of(prize))
	var middle := box.get_center()
	var out := _empty()
	_append(out, prize, Transform3D(Basis.IDENTITY, Vector3(-middle.x, -box.position.y, -middle.z)))
	out.bounds = HouseStatue.box_of(_points_of(out))
	return out


# The cup where it was, and the small car on its foot; both stand with their foot at 0.
static func _at_foot(cup: HouseStatue, toy_car: HouseStatue) -> HouseStatue:
	var out := _empty()
	var at := FOOT_AT
	at.z += toy_car.bounds.size.z * FOOT_CAR * 0.5
	_append(out, cup, Transform3D.IDENTITY)
	_append(out, toy_car, Transform3D(Basis.from_scale(Vector3.ONE * FOOT_CAR), at))
	out.bounds = HouseStatue.box_of(_points_of(out))
	return out


# The cup on the left and the car on the right, the two together in the middle.
static func _side_by_side(cup: HouseStatue, toy_car: HouseStatue) -> HouseStatue:
	var out := _empty()
	_append(out, cup, Transform3D(Basis.IDENTITY, Vector3(-GAP * 0.5 - cup.bounds.end.x, 0, 0)))
	_append(out, toy_car, Transform3D(Basis.IDENTITY, Vector3(GAP * 0.5 - toy_car.bounds.position.x, 0, 0)))
	var box := HouseStatue.box_of(_points_of(out))
	var moved := Transform3D(Basis.IDENTITY, Vector3(-box.get_center().x, 0, 0))
	var centered := _empty()
	_append(centered, out, moved)
	centered.bounds = moved * box
	return centered
