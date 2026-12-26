## What stands for a player on a board: their head in a ring of their color, gray while they are away. Who draws
## the board only calls configure() (or steps()) and pose(), so that a character can take this file's place.
extends Node3D

const PlayerLook := preload("res://scripts/player_look.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Cars := preload("res://scripts/speed_cars.gd")
const Step := preload("res://scripts/town/town_step.gd")

## The ring and head of a player who is away.
const AWAY_GRAY := Color("#9a9a9a")
const RING_INNER := 3.0
const RING_OUTER := 4.4
const RING_EDGE := 0.5
const RING_CORNERS := 32
## The head is this many times its size in the car, so that it fits inside the ring.
const HEAD_SCALE := 2.4
## The head's middle in the driver mesh.
const HEAD_AT := Vector3(0, 1.25, 0)

var ring := MeshInstance3D.new()
var head := MeshInstance3D.new()
## The world height the ring floats at.
var height := 0.0

var _kit: Kit
## Unlit: the ring keeps its color.
var _flat: StandardMaterial3D
var _ring_here: ArrayMesh
var _ring_away: ArrayMesh
var _head_here: ArrayMesh
var _head_away: ArrayMesh


## Looks that share a kit and an unlit material share their materials.
func _init(kit: Kit = null, flat: StandardMaterial3D = null) -> void:
	_kit = Kit.new() if kit == null else kit
	_flat = unlit(_kit) if flat == null else flat
	for node: MeshInstance3D in [ring, head]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	# Tipped back, so that the camera above sees the face, with the hat at the top of the screen.
	head.basis = Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3.ONE * HEAD_SCALE)


## The kit's material without light and shade.
static func unlit(kit: Kit) -> StandardMaterial3D:
	var out: StandardMaterial3D = kit.material.duplicate()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return out


func configure(look: PlayerLook) -> void:
	for step in steps(look):
		step.run.call()


## configure(), split: the rings and each head by itself.
func steps(look: PlayerLook) -> Array[Step]:
	return [
		Step.new("rings", func() -> void: _build_rings(look.ink())),
		Step.new("head", func() -> void: _build_head(look)),
		Step.new("away head", func() -> void: _head_away = _driver(AWAY_GRAY, look.hat))]


## Stands the ring and head over the hand's pointer. The piece in hand, its weight, turning and what happened are for
## a character; a ring shows none of them.
func pose(hand: Hand, _held: Outline, _delta_s: float) -> void:
	ring.mesh = _ring_away if hand.away else _ring_here
	head.mesh = _head_away if hand.away else _head_here
	ring.position = BoardNode.world_at(hand.pointer, height)
	head.position = BoardNode.world_at(hand.pointer, height + 1.0) - head.basis * HEAD_AT


func _build_rings(color: Color) -> void:
	_ring_here = _ring_mesh(color)
	_ring_away = _ring_mesh(AWAY_GRAY)
	ring.mesh = _ring_here


func _build_head(look: PlayerLook) -> void:
	_head_here = _driver(look.ink(), look.hat)
	head.mesh = _head_here


func _driver(color: Color, hat: String) -> ArrayMesh:
	return Cars.new(_kit).driver_mesh(color, hat)


func _ring_mesh(color: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	var bands: Array[Vector3] = [Vector3(RING_OUTER + RING_EDGE, RING_INNER - RING_EDGE, 0.0),
		Vector3(RING_OUTER, RING_INNER, 0.1)]
	for n in bands.size():
		var band := bands[n]
		var paint := Shapes.INK if n == 0 else color
		for i in RING_CORNERS:
			var a := Vector3(cos(TAU * i / RING_CORNERS), 0, sin(TAU * i / RING_CORNERS))
			var b := Vector3(cos(TAU * (i + 1) / RING_CORNERS), 0, sin(TAU * (i + 1) / RING_CORNERS))
			var up := Vector3(0, band.z, 0)
			m.quad([a * band.x + up, b * band.x + up, b * band.y + up, a * band.y + up], paint)
	return m.mesh(_flat)
