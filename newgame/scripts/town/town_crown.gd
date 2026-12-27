## The gold crown a toy wears: an open carved ring with six points and jewels, on the head over whatever hat is there.
## It is a child of the toy, so it goes where the toy goes. Put on hidden; who leads decides whether it is seen.
## While it is seen, the toy's hat is worn as it goes under a crown.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")

const GOLD := Color("#ffd23f")
## The inside and the edges, darker, so that the carving shows.
const DEEP := Color("#d99a12")
const JEWEL := Color("#e5484d")
## The crown's foot on the toy: the top of the head, which is where the hats sit.
const HEAD_TOP: float = Toy.NECK_HIGH + SpeedCars.HEAD_AT.y + SpeedCars.SKULL.y
## The band, from a little under the head's top: its outer radius at the foot and at the upper edge, and its thickness.
## It is open and wide enough that a tall pointed hat goes up through it.
const FOOT := -0.2
const RIM := 0.3
const FOOT_RADIUS := 0.8
const RIM_RADIUS := 0.9
const THICK := 0.08
## Six points, each over two of the band's twelve flat sides, with a ball on its tip.
const SIDES := 12
const POINTS := 6
const TIP := 0.8
const TIP_BALL := 0.13
## The jewels sit on the front half: how far round from the front each is, in radians.
const JEWELS_AT: Array[float] = [-0.9, 0.0, 0.9]
const JEWEL_SIZE := Vector3(0.13, 0.15, 0.13)

static var _built: Dictionary[bool, ArrayMesh] = {}


## Puts a hidden crown on the toy, as its child "Crown"; gray for an away player's toy.
static func put_on(toy: Node3D, material: Material, away := false) -> MeshInstance3D:
	if not _built.has(away):
		var mesh := _carved(material)
		_built[away] = TownMesh.gray(mesh, material) if away else mesh
	var out := TownMesh.node(toy, "Crown", _built[away])
	var place: Transform3D = toy.get_meta(Toy.CROWN_PLACE, Transform3D.IDENTITY)
	out.transform = Transform3D(Basis.IDENTITY, Vector3(0, HEAD_TOP, 0)) * place
	out.visible = false
	_dress_under(toy, out)
	return out


# The toy's body follows whether the crown is seen, whoever shows or hides it. A crown shown before the toy is in the
# tree tells nobody, so its coming into the tree counts too.
static func _dress_under(toy: Node3D, crown: MeshInstance3D) -> void:
	var body := toy.get_node_or_null("Body") as MeshInstance3D
	if body == null or not body.has_meta(Toy.UNDER_CROWN):
		return
	var bare := body.mesh
	var under: Mesh = body.get_meta(Toy.UNDER_CROWN)
	var dress := func() -> void: body.mesh = under if crown.visible else bare
	crown.visibility_changed.connect(dress)
	crown.tree_entered.connect(dress)


# A place on the ring: `turn` in radians from the front (+Z).
static func _at(turn: float, radius: float, high: float) -> Vector3:
	return Vector3(sin(turn) * radius, high, cos(turn) * radius)


static func _carved(material: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	for i in SIDES:
		_side(m, TAU * i / SIDES, TAU * (i + 1) / SIDES)
	for i in POINTS:
		_point(m, TAU * i / POINTS)
	for turn in JEWELS_AT:
		var middle := (FOOT + RIM) * 0.5
		m.ball(_at(turn, (FOOT_RADIUS + RIM_RADIUS) * 0.5, middle), JEWEL_SIZE, JEWEL, Vector2i(6, 3))
	return m.mesh(material)


# One flat side of the band: outside, inside, and its two edges.
static func _side(m: Models.Mesher, from: float, to: float) -> void:
	var out := _at((from + to) * 0.5, 1.0, 0.0)
	var low: Array[Vector3] = [_at(from, FOOT_RADIUS, FOOT), _at(to, FOOT_RADIUS, FOOT)]
	var high: Array[Vector3] = [_at(from, RIM_RADIUS, RIM), _at(to, RIM_RADIUS, RIM)]
	var low_in: Array[Vector3] = [_at(from, FOOT_RADIUS - THICK, FOOT), _at(to, FOOT_RADIUS - THICK, FOOT)]
	var high_in: Array[Vector3] = [_at(from, RIM_RADIUS - THICK, RIM), _at(to, RIM_RADIUS - THICK, RIM)]
	m.quad([low[0], low[1], high[1], high[0]], GOLD, out)
	m.quad([low_in[0], low_in[1], high_in[1], high_in[0]], DEEP, -out)
	m.quad([high[0], high[1], high_in[1], high_in[0]], DEEP, Vector3.UP)
	m.quad([low[0], low[1], low_in[1], low_in[0]], DEEP, Vector3.DOWN)


# A point as wide as two sides, standing on the upper edge, with its ball.
static func _point(m: Models.Mesher, turn: float) -> void:
	var half := TAU / SIDES
	var tip := _at(turn, RIM_RADIUS - THICK * 0.5, TIP)
	var out := _at(turn, 1.0, 0.0)
	for side: float in [-1.0, 1.0]:
		var corner := _at(turn + half * side, RIM_RADIUS, RIM)
		var inner := _at(turn + half * side, RIM_RADIUS - THICK, RIM)
		var middle := _at(turn, RIM_RADIUS, RIM)
		m.flat(corner, middle, tip, GOLD, out)
		m.flat(_at(turn, RIM_RADIUS - THICK, RIM), inner, tip, DEEP, -out)
		m.flat(corner, inner, tip, DEEP, _at(turn + half * side, 1.0, 0.0))
	m.ball(tip, Vector3.ONE * TIP_BALL, GOLD, Vector2i(6, 3))
