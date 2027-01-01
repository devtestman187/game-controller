## One player's toy on a board of Shape Race, with their animal, face and hat: it walks beside the pointer, carries
## the piece in hand by its edge, strains at a heavy one, grins, is surprised, cheers or claps. A child of the board's
## node, so that it stands in field units. pose() is called once a picture; it builds nothing. Four draws.
extends Node3D

const Hand := preload("res://scripts/shape/shape_hand.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Stance := preload("res://scripts/shape/worker_stance.gd")
const Moments := preload("res://scripts/shape/worker_moments.gd")
const Bits := preload("res://scripts/shape/worker_bits.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")

## Over the board: the feet over every piece, lying or held, the ring under them, the gloves over the held piece but
## under the face.
const BASE_HIGH := 15.0
const GROUND_HIGH := 12.5
const GLOVE_HIGH := 16.5
## In the body's own units: the shoulders and the feet.
const SHOULDER := Vector3(1.85, 3.8, 0.2)
const FOOT := Vector3(1.2, 0.65, 0.7)
## Beside a piece it turns a little toward it, in radians.
const TURN_TO_PIECE := 0.3

## Where it may stand: the board with its tray. See room_too_small().
var room: Rect2:
	get:
		return _stance.room
	set(value):
		_stance.room = value
## The field y no part of it goes over (worker_stance.ceiling), and the field x of the edges it stays between.
var ceiling: float:
	get:
		return _stance.ceiling
	set(value):
		_stance.ceiling = value
var walls: Vector2:
	get:
		return _stance.walls
	set(value):
		_stance.walls = value
## The board being built, whose picture it keeps off.
var board: Rect2:
	get:
		return _stance.board
	set(value):
		_stance.board = value
## Where the other toys of this board stand.
var others: PackedVector2Array:
	get:
		return _stance.others
	set(value):
		_stance.others = value
## How large the held piece is to be drawn, and how far its shadow lies from it: the board's view reads them.
var piece_scale: float:
	get:
		return moments.piece_scale
var shadow_offset: Vector2:
	get:
		return moments.shadow_offset

var moments := Moments.new()
var bits := Bits.new()
var body := MeshInstance3D.new()
var face := MeshInstance3D.new()
var ring := MeshInstance3D.new()

var _stance := Stance.new()
var _look := PlayerLook.new()
var _away := false
## The moment's face that the face's mesh shows; none while away.
var _shown_face := -1
## By moment's face: the meshes this look has worn.
var _faces: Dictionary[int, ArrayMesh] = {}
## Whether it has been posed since configure().
var _posed := false
var _stance_basis := Meshes.lean_back()


func _init() -> void:
	for node: GeometryInstance3D in [ring, body]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.transform = Meshes.head_place()
	body.add_child(face)
	add_child(bits)


## The player's color, animal, face and hat, in the color set in use. Starts a new round. It shows from its first
## pose(). Whatever is not yet built for this look is built here, so that pose() builds nothing: a page that must not
## stall runs toy_meshes.ready_steps(look) ahead, one a picture.
func configure(look: PlayerLook) -> void:
	for step in ToyMeshes.ready_steps(look):
		step.run.call()
	_look = look.copy()
	_faces.clear()
	_stance = _fresh_stance()
	moments.start()
	moments.blink_from = look.color * 0.37
	_dress(false)
	visible = false


## hand is the player's (pointer, weight, turning, what happened, away); held is the held piece's outline on the
## board, empty when the hand is. Away it stands still, but goes where it is sent.
func pose(hand: Hand, held: PackedVector2Array, delta_s: float) -> void:
	visible = true
	if hand.away:
		var going := not _away
		if going:
			_dress(true)
			moments.rest()
		# Gone before its first picture: it still needs a place.
		if not _posed or _stance.sent_to.is_finite():
			_stance.step(hand.pointer, held, delta_s)
			_posed = true
			_draw()
		elif going:
			if held.is_empty():
				_stance.let_go()
			_draw()
		return
	if _away:
		_dress(false)
	var before := _stance.feet
	_stance.step(hand.pointer, held, delta_s)
	moments.step(hand, held, before.distance_to(_stance.feet) if _posed else 0.0, delta_s)
	_posed = true
	_draw()


func cheer() -> void:
	moments.cheer()


func clap() -> void:
	moments.clap()


## From now on its feet stand here, in field units, until the next round.
func stand_at(spot_there: Vector2) -> void:
	_stance.sent_to = spot_there


## Drawn with this material in place of its own; null for its own.
func paint_over(material: Material) -> void:
	for node: GeometryInstance3D in [body, face, bits]:
		node.material_override = material


## Where its feet are, in field units: what the other toys take as `others`.
func spot() -> Vector2:
	return _stance.feet


func room_too_small() -> bool:
	return _stance.too_small()


## The color of the ring at its feet: the player's, or its gray while they are away.
func ring_color() -> Color:
	return _gray(_look.ink()) if _away else _look.ink()


## What of the screen it stands on, in field units: no badge may lie there.
func covers() -> Array[Rect2]:
	var stands := _stance.covers()
	# Long ears, a wide head or a halo go past the usual size.
	var seen := ToyMeshes.seen(body.mesh)
	if seen.has_area():
		stands = stands.merge(Rect2(seen.position + _stance.feet - Vector2(0, _stance.hop_height()), seen.size))
	var out: Array[Rect2] = [stands]
	for glove in _stance.gloves:
		out.append(Rect2(glove, Vector2.ZERO).grow(Bits.GLOVE))
	return out


func _fresh_stance() -> Stance:
	var out := Stance.new()
	out.room = _stance.room
	out.board = _stance.board
	out.others = _stance.others
	out.ceiling = _stance.ceiling
	out.walls = _stance.walls
	_posed = false
	return out


func _dress(away: bool) -> void:
	_away = away
	body.mesh = ToyMeshes.body(_look, _look.animal, _look.face, away)
	var seen := ToyMeshes.seen(body.mesh)
	_stance.tall = maxf(Stance.TALL, -seen.position.y)
	_stance.half_wide = maxf(Stance.HALF_WIDE, maxf(-seen.position.x, seen.end.x))
	ring.mesh = Meshes.ground(_look, away)
	_shown_face = -1
	if away:
		face.mesh = Faces.away(_look.animal)
	else:
		_wear_face()
	var color := _look.ink()
	var arms := color.darkened(0.2)
	var feet := color.darkened(0.42)
	var gloves := Kit.WHITE
	if away:
		arms = _gray(arms)
		feet = _gray(feet)
		gloves = _gray(gloves.darkened(0.15))
	bits.paint(arms, feet, gloves)


## Looked up once for each face this look wears: a look-up builds the whole animal head to learn its name.
func _wear_face() -> void:
	_shown_face = moments.face
	if not _faces.has(_shown_face):
		_faces[_shown_face] = Faces.moment(_look.animal, _look.face, _shown_face)
	face.mesh = _faces[_shown_face]


static func _gray(color: Color) -> Color:
	var light := color.get_luminance()
	return Color(light, light, light).lerp(Color.WHITE, TownMesh.GRAY_LIFT)


func _draw() -> void:
	var feet := _stance.feet
	var up := moments.hop + _stance.hop_height()
	var root := Vector3(feet.x + moments.shake, BASE_HIGH, feet.y - up)
	var turn := _stance_basis * Basis(Vector3.BACK, moments.lean * _stance.side)
	if moments.piece_scale > 1.0:
		turn *= Basis(Vector3.UP, -_stance.side * TURN_TO_PIECE)
	body.transform = Transform3D(turn * Basis.from_scale(Vector3(moments.squash.x, moments.squash.y,
		moments.squash.x)), root)
	if not _away and moments.face != _shown_face:
		_wear_face()
	ring.position = Vector3(feet.x, GROUND_HIGH, feet.y)
	_draw_feet(root)
	_draw_arms(feet, up)
	bits.effects(moments, body.transform * Vector3(0, Meshes.HEAD_HIGH + Meshes.HEAD_R, 0))


func _draw_feet(root: Vector3) -> void:
	for side in 2:
		var x := -1.0 if side == 0 else 1.0
		var raise := maxf(0.0, sin((moments.stride + side) * PI)) * 1.3 if moments.walking else 0.0
		# Legs apart when the piece is heavy.
		var apart := 0.6 if moments.sweat else 0.0
		bits.foot(side, root + _stance_basis * Vector3(x * (FOOT.x + apart), FOOT.y + raise, FOOT.z), _stance_basis)


## The far shoulder takes the lower glove and the near one the upper, so that no arm crosses the face.
func _draw_arms(feet: Vector2, up: float) -> void:
	for side in 2:
		var x := -1.0 if side == 0 else 1.0
		var shoulder := body.transform * Vector3(x * SHOULDER.x, SHOULDER.y, SHOULDER.z)
		var at: Vector2
		match moments.arms:
			Moments.Arms.RAISED:
				at = Vector2(feet.x + x * 4.3, feet.y - up - 8.6)
			Moments.Arms.CLAP:
				at = Vector2(feet.x + x * moments.clap_gap, feet.y - 2.4)
			Moments.Arms.CHEEKS:
				at = Vector2(feet.x + x * 3.7, feet.y - up - 3.4)
			_:
				var near := x != _stance.side
				at = _stance.gloves[0 if near else 1]
		bits.arm(side, shoulder, Vector3(at.x, GLOVE_HIGH, at.y))
