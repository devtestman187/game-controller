## The meshes of the toy that carries the pieces in Shape Race, in field units. The toy is four draws: its body (torso,
## head and hat in one), one face, the ring at its feet, and one ball drawn many times for arms, gloves, feet and the
## drops, puffs and stars. The ink outline is part of each mesh (a second skin turned inside out), so it costs no draw.
## Every mesh is made once and kept.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Faces := preload("res://scripts/shape/worker_faces.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")

## The outline's width in field units: wide enough to show on a TV.
const EDGE := 0.22
## The head's size and the height of its middle over the feet, in field units. With the hat a toy is about 12 high and
## 8.5 wide, the room shape_big_layout keeps for it.
const HEAD_R := 3.3
const HEAD_HIGH := 6.3
## The face is turned up a little more than the body, to the camera above.
const HEAD_TIP_DEG := -16.0
const TORSO_AT := Vector3(0, 2.7, 0)
const TORSO := Vector3(2.3, 2.25, 1.9)
## Segments and rings. Few, so that one toy stays under 2,500 triangles with its outline.
const SKULL_DETAIL := Vector2i(11, 7)
const TORSO_DETAIL := Vector2i(10, 5)
const BALL_DETAIL := Vector2i(8, 4)
## The ring at the feet: outer and inner radius of the ink band, then of the color, and how flat it looks.
const RING_INK := Vector2(4.3, 2.9)
const RING_PAINT := Vector2(4.05, 3.2)
const RING_FLAT := 0.62
const RING_SEGMENTS := 20
## The soft shade under the toy.
const SHADE := Color(0.2, 0.12, 0.2, 0.22)
const SHADE_SIZE := Vector2(4.0, 2.4)
const SHADE_AT := Vector3(0.4, -0.1, 0.3)

static var _built: Dictionary[String, ArrayMesh] = {}
static var _paint: StandardMaterial3D
static var _flat: StandardMaterial3D


## Shaded, colored by vertex: the body, the faces and the balls.
static func material() -> StandardMaterial3D:
	if _paint == null:
		_paint = Kit.new().material
	return _paint


## Unshaded and see-through, for the ring and the shade under it.
static func ground_material() -> StandardMaterial3D:
	if _flat == null:
		_flat = material().duplicate()
		_flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _flat


static func forget() -> void:
	_built.clear()


## What is still to be built for a toy of this look, each a step of its own.
static func steps(look: PlayerLook) -> Array[Step]:
	var out: Array[Step] = []
	if not _built.has("ball"):
		out.append(Step.new("worker ball", ball))
	for away: bool in [false, true]:
		if not _built.has(_key("body", look, away)):
			out.append(Step.new("worker body", body.bind(look, away)))
			out.append(Step.new("worker ring", ground.bind(look, away)))
	if not _built.has("plain ring"):
		out.append(Step.new("worker plain ring", plain_ground))
	out.append_array(Faces.steps())
	return out


## A ball of radius 1 with its outline: stretched and colored by each draw of it.
static func ball() -> ArrayMesh:
	if not _built.has("ball"):
		var m := Inked.new()
		m.ball(Vector3.ZERO, Vector3.ONE, Kit.WHITE, BALL_DETAIL)
		# A ball is stretched to about 1 where it is drawn: the outline's width in its own units.
		m.outline(EDGE)
		_built["ball"] = m.mesh(material())
	return _built["ball"]


## The body with its head and hat, standing on the origin and facing +Z.
static func body(look: PlayerLook, away: bool) -> ArrayMesh:
	var key := _key("body", look, away)
	if not _built.has(key):
		var color := look.ink()
		var m := Inked.new()
		m.ball(TORSO_AT, TORSO, color, TORSO_DETAIL)
		var head := m.corners()
		m.ball(SpeedCars.HEAD_AT, SpeedCars.SKULL, color.lightened(0.45), SKULL_DETAIL)
		SpeedCars.add_hat(m, color, CarParts.worn(look.drawn_hat()))
		m.move(head, head_place() * Transform3D(Basis.IDENTITY, -SpeedCars.HEAD_AT))
		m.outline(EDGE)
		if away:
			m.gray()
		_built[key] = m.mesh(material())
	return _built[key]


## Where a head of radius 1 round the origin sits on the body: the faces go there too.
static func head_place() -> Transform3D:
	var turn := Basis(Vector3.RIGHT, deg_to_rad(HEAD_TIP_DEG)) * Basis.from_scale(Vector3.ONE * HEAD_R)
	return Transform3D(turn, Vector3(0, HEAD_HIGH, 0))


## The ring in the player's color and the shade, lying at the feet.
static func ground(look: PlayerLook, away: bool) -> ArrayMesh:
	var key := _key("ring", look, away)
	if not _built.has(key):
		var m := _ring(look.ink())
		if away:
			m.gray()
		_built[key] = m.mesh(ground_material())
	return _built[key]


## The same ring with white for the player's color: drawn many times, each copy tinted (worker_rings.gd).
static func plain_ground() -> ArrayMesh:
	if not _built.has("plain ring"):
		_built["plain ring"] = _ring(Kit.WHITE).mesh(ground_material())
	return _built["plain ring"]


static func _ring(paint: Color) -> Inked:
	var m := Inked.new()
	m.disc(SHADE_AT, SHADE_SIZE, SHADE, RING_SEGMENTS)
	_band(m, RING_INK, 0.0, Inked.EDGE_INK)
	_band(m, RING_PAINT, 0.05, paint)
	return m


static func _key(part: String, look: PlayerLook, away: bool) -> String:
	return "%s %s %s %s" % [part, look.paint_key(), look.hat, away]


static func _band(m: Models.Mesher, radius: Vector2, high: float, color: Color) -> void:
	for i in RING_SEGMENTS:
		var a := Vector3(cos(TAU * i / RING_SEGMENTS), 0, sin(TAU * i / RING_SEGMENTS) * RING_FLAT)
		var b := Vector3(cos(TAU * (i + 1) / RING_SEGMENTS), 0, sin(TAU * (i + 1) / RING_SEGMENTS) * RING_FLAT)
		var up := Vector3(0, high, 0)
		m.quad([a * radius.x + up, b * radius.x + up, b * radius.y + up, a * radius.y + up], color)
