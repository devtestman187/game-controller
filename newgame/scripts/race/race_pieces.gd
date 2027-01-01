## The race's game pieces: the bolts, and the rabbit with its warning sign.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Props := preload("res://scripts/speed_props.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyRabbit := preload("res://scripts/rally/rally_rabbit.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Map := preload("res://scripts/race/race_map.gd")
const View := preload("res://scripts/speed_view.gd")

## Where the rabbit waits and ends up: beside the road, past the curb.
const WAIT_TILES := 1.45
## The sign stands this far before the crossing, so that a car sees it in time.
const SIGN_BEFORE_TILES := 1.0
## Where the road has edges (loop_b) the sign stands behind the hedge at the lower left bend, whichever way the rabbit
## goes: houses and the screen's edge leave no room along the straight itself. There it takes a tree's place, its middle
## past a car at the wall as the bend swings it out, and inside the big screen's picture.
const SIGN_BEHIND_WALL_TILES := 2.0
const SIGN_BEHIND_WALL_BEFORE_TILES := 3.0
## The race for one on a phone has its own spot there, beside the left straight just before the crossing, behind the
## hedge: its cameras follow the car, so the big screen's spot is cut at the bottom edge and passed before the warning.
const SIGN_ALONE_TILES := 2.1
const SIGN_ALONE_BEFORE_TILES := 0.9
## loop_b's board: a red triangle of these half width and half height, its middle this high on the post. It leans back
## and turns to the lower right, toward the cars that come and every camera, with its upright along the big screen's.
const BOARD_HALF_WIDE_UNITS := 1.0
const BOARD_HALF_HIGH_UNITS := 1.05
const BOARD_MIDDLE_UNITS := 2.9
const BOARD_TURN_DEG := 35.0
const BOARD_LEAN_DEG := 35.0
## The light face's half width at its foot, its foot and tip from the board's middle: a red rim all round.
const FACE_HALF_WIDE_UNITS := 0.76
const FACE_FOOT_UNITS := -0.9
const FACE_TIP_UNITS := 0.7
## The "!": a stroke wider at the top (half widths), from and to, and a square dot.
const MARK_TOP_HALF_UNITS := 0.17
const MARK_FOOT_HALF_UNITS := 0.11
const MARK_FROM_UNITS := -0.42
const MARK_TO_UNITS := 0.3
const DOT_HALF_UNITS := 0.15
const DOT_MIDDLE_UNITS := -0.69
## How far each layer stands off the one behind it, so that they don't flicker.
const LAYER_UNITS := 0.04
const SIGN_RED := Color("#d63031")
## Pale, since the leaned face is in half light: the "!" needs the contrast.
const SIGN_YELLOW := Color("#fff08a")
## Lighter than the "!", so that the post does not read as a second stroke.
const POST_GREY := Color("#6d6a7c")
const HOP_HEIGHT := 0.8
const HOPS_PER_S := 3.0

## Bolts by their place in the track's item list.
var bolts: Dictionary[int, MeshInstance3D] = {}
var rabbit: MeshInstance3D
var sign_post: MeshInstance3D
# The taken list the bolts' visibility was set from.
var _shown_taken: Array[int] = []
# What is taken where no car's bolts go: one list, so that it is known again.
var _none_taken: Array[int] = []
var _alone: bool
# The way the rabbit goes, 1 to the right and -1 to the left, that the sign was placed for.
var _sign_way := 0.0


## `alone` is true for the race for one on a phone, which has its own place for the sign where the road has edges.
func _init(kit: Kit, track: RallyTrack, parent: Node, alone := false) -> void:
	_alone = alone
	var mesh := Props.bolt_mesh(kit)
	for i in track.items.size():
		var item := track.items[i]
		if item.kind != ItemSpec.Kind.BOLT:
			continue
		var bolt := kit.instance(mesh, "Bolt%d" % i, false, parent)
		bolt.position = Map.on_road(track, item.progress, item.lateral, 0.0)
		bolts[i] = bolt
	rabbit = kit.instance(Props.rabbit_mesh(kit), "Rabbit", false, parent)
	var board := _sign_mesh(kit) if RallyEdges.of(track) == null else _leaned_sign_mesh(kit)
	sign_post = kit.instance(board, "RabbitSign", false, parent)
	rabbit.visible = false
	sign_post.visible = false


## bolts_of is the car whose collected bolts are gone; "" shows them all, for a screen that several players share.
## at_s is the race's time of the picture being drawn, between two steps; with none it is the rules' own.
func place(sim: RallySim, bolts_of := RaceSession.PLAYER_ID, at_s := -1.0) -> void:
	var taken := _none_taken if bolts_of == "" else sim.car_items[bolts_of].taken_items()
	# The same list means nothing changed (and a new race's car has lists of its own).
	if not is_same(taken, _shown_taken):
		_shown_taken = taken
		for i: int in bolts:
			bolts[i].visible = not taken.has(i)
	_place_rabbit(sim, sim.time_s if at_s < 0.0 else at_s)


func _place_rabbit(sim: RallySim, time: float) -> void:
	var schedule: RallyRabbit = sim.world.rabbit
	var warned := schedule.warning_at(time)
	var crossing := schedule.active_at(time)
	rabbit.visible = warned or crossing
	sign_post.visible = rabbit.visible
	if not rabbit.visible:
		return
	# Which crossing this is; it goes to the right and back to the left in turn.
	var k := floori((time + Rules.RABBIT_WARN_S - schedule.first_start_s) / Rules.RABBIT_PERIOD_S)
	var way := 1.0 if k % 2 == 0 else -1.0
	var share := (time - schedule.start_of(k)) / Rules.RABBIT_CROSS_S if crossing else 0.0
	var at := sim.track.rabbit_progress
	var spot := Map.on_road(sim.track, at, way * lerpf(-WAIT_TILES, WAIT_TILES, share), 0.0)
	var right := Map.on_road(sim.track, at, 1.0, 0.0) - Map.on_road(sim.track, at, 0.0, 0.0)
	var hop := absf(sin(time * PI * HOPS_PER_S)) * HOP_HEIGHT
	# The mesh looks toward +Z, so it looks back along -Z of the basis.
	rabbit.transform = Transform3D(Basis.looking_at(-right * way), spot + Vector3.UP * hop)
	# The sign stands still; all that ever moves it is the side the rabbit comes from.
	if way != _sign_way:
		_sign_way = way
		_place_sign(sim, at, way)


func _place_sign(sim: RallySim, at: float, way: float) -> void:
	var tangent := sim.track.tangent_at(at)
	var turn := Basis.looking_at(Vector3(tangent.x, 0, tangent.y))
	# Across from where the rabbit starts, or behind the outer side's hedge.
	if RallyEdges.of(sim.track) == null:
		sign_post.transform = Transform3D(turn, Map.on_road(sim.track, at - SIGN_BEFORE_TILES, -way * WAIT_TILES, 0.0))
		return
	# Its board is turned in the mesh, so the post stands as built.
	var before := SIGN_ALONE_BEFORE_TILES if _alone else SIGN_BEHIND_WALL_BEFORE_TILES
	var out := SIGN_ALONE_TILES if _alone else SIGN_BEHIND_WALL_TILES
	sign_post.transform = Transform3D(Basis.IDENTITY, Map.on_road(sim.track, at - before, -out, 0.0))


# The board's own axes in the world: x along its foot, y up the sign, z out of its face.
static func _board_basis() -> Basis:
	var turn := deg_to_rad(BOARD_TURN_DEG)
	var lean := deg_to_rad(BOARD_LEAN_DEG)
	var out := Vector3(sin(turn) * cos(lean), sin(lean), cos(turn) * cos(lean))
	var screen_up := Basis(Vector3.RIGHT, deg_to_rad(-View.TILT)) * Vector3.UP
	var up := (screen_up - out * screen_up.dot(out)).normalized()
	return Basis(up.cross(out), up, out)


# A flat four- or three-cornered piece of the board, `layer` layers out of it; corners are (along, up) from its middle.
static func _on_board(m: Models.Mesher, corners: PackedVector2Array, layer: float, color: Color) -> void:
	var basis := _board_basis()
	var points := PackedVector3Array()
	for c in corners:
		points.append(Vector3.UP * BOARD_MIDDLE_UNITS + basis * Vector3(c.x, c.y, layer * LAYER_UNITS))
	var out := basis.z if layer >= 0.0 else -basis.z
	for i in range(2, points.size()):
		m.flat(points[0], points[i - 1], points[i], color, out)


# loop_b's sign: the same triangle and "!", leaned and turned to the cameras, with a red back.
static func _leaned_sign_mesh(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, BOARD_MIDDLE_UNITS * 0.43, 0), Vector3(0.12, 0.12, BOARD_MIDDLE_UNITS * 0.86), POST_GREY, 6)
	var rim := PackedVector2Array([Vector2(-BOARD_HALF_WIDE_UNITS, -BOARD_HALF_HIGH_UNITS),
		Vector2(BOARD_HALF_WIDE_UNITS, -BOARD_HALF_HIGH_UNITS), Vector2(0, BOARD_HALF_HIGH_UNITS)])
	_on_board(m, rim, 0.0, SIGN_RED)
	_on_board(m, rim, -1.0, SIGN_RED)
	_on_board(m, PackedVector2Array([Vector2(-FACE_HALF_WIDE_UNITS, FACE_FOOT_UNITS),
		Vector2(FACE_HALF_WIDE_UNITS, FACE_FOOT_UNITS), Vector2(0, FACE_TIP_UNITS)]), 1.0, SIGN_YELLOW)
	_on_board(m, PackedVector2Array([Vector2(-MARK_FOOT_HALF_UNITS, MARK_FROM_UNITS),
		Vector2(MARK_FOOT_HALF_UNITS, MARK_FROM_UNITS), Vector2(MARK_TOP_HALF_UNITS, MARK_TO_UNITS),
		Vector2(-MARK_TOP_HALF_UNITS, MARK_TO_UNITS)]), 2.0, Kit.INK)
	var low := DOT_MIDDLE_UNITS - DOT_HALF_UNITS
	var high := DOT_MIDDLE_UNITS + DOT_HALF_UNITS
	_on_board(m, PackedVector2Array([Vector2(-DOT_HALF_UNITS, low), Vector2(DOT_HALF_UNITS, low),
		Vector2(DOT_HALF_UNITS, high), Vector2(-DOT_HALF_UNITS, high)]), 2.0, Kit.INK)
	return m.mesh(kit.material)


# A yellow warning triangle with "!" on a post, facing +Z (toward the cars that come).
static func _sign_mesh(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, 1.0, 0), Vector3(0.12, 0.12, 2.0), Kit.INK, 6)
	m.flat(Vector3(-1.4, 1.8, 0.1), Vector3(1.4, 1.8, 0.1), Vector3(0, 4.2, 0.1), Color("#d63031"), Vector3.BACK)
	m.flat(Vector3(-1.0, 2.04, 0.14), Vector3(1.0, 2.04, 0.14), Vector3(0, 3.75, 0.14), Color("#ffd23f"),
		Vector3.BACK)
	m.box(Vector3(0, 2.85, 0.16), Vector3(0.22, 0.75, 0.04), Kit.INK)
	m.box(Vector3(0, 2.28, 0.16), Vector3(0.22, 0.22, 0.04), Kit.INK)
	return m.mesh(kit.material)
