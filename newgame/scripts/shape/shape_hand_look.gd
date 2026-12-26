## What stands for a player on a board: their toy (worker_toy.gd), and a small dot in their color at the pointer of
## an empty hand. Who draws the board calls configure() (or steps()) and pose().
extends Node3D

const PlayerLook := preload("res://scripts/player_look.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const Toy := preload("res://scripts/shape/worker_toy.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Step := preload("res://scripts/town/town_step.gd")

## Over every toy's head, so that no toy hides where another player points.
const DOT_HIGH := 30.0
## The dot's ink edge and its color, in field units: small, but seen on a TV.
const DOT_EDGE_RADIUS := 1.8
const DOT_RADIUS := 1.3
const DOT_CORNERS := 20

## There once the steps have run.
var toy: Toy
var dot := MeshInstance3D.new()

## Unlit: the dot keeps its color.
var _flat: StandardMaterial3D


## Looks that share a kit and an unlit material share their materials.
func _init(kit: Kit = null, flat: StandardMaterial3D = null) -> void:
	_flat = unlit(Kit.new() if kit == null else kit) if flat == null else flat
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dot.visible = false
	add_child(dot)


## The kit's material without light and shade.
static func unlit(kit: Kit) -> StandardMaterial3D:
	var out: StandardMaterial3D = kit.material.duplicate()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return out


func configure(look: PlayerLook) -> void:
	for step in steps(look):
		step.run.call()


## configure(), split: the toy's meshes, the dot, then the toy. Starts a new round.
func steps(look: PlayerLook) -> Array[Step]:
	var out := ToyMeshes.ready_steps(look)
	out.append(Step.new("toy dot", func() -> void: _build_dot(look.ink())))
	out.append(Step.new("toy", func() -> void: _dress(look)))
	return out


## held is the held piece's outline on the board, empty when the hand is.
func pose(hand: Hand, held: PackedVector2Array, delta_s: float) -> void:
	toy.pose(hand, held, delta_s)
	dot.visible = held.is_empty() and not hand.away
	dot.position = BoardNode.world_at(hand.pointer, DOT_HIGH)


func _dress(look: PlayerLook) -> void:
	if toy == null:
		toy = Toy.new()
		add_child(toy)
	toy.configure(look)


func _build_dot(color: Color) -> void:
	var m := Models.Mesher.new()
	m.disc(Vector3.ZERO, Vector2.ONE * DOT_EDGE_RADIUS, Shapes.INK, DOT_CORNERS)
	m.disc(Vector3(0, Shapes.PART_STEP, 0), Vector2.ONE * DOT_RADIUS, color, DOT_CORNERS)
	dot.mesh = m.mesh(_flat)
