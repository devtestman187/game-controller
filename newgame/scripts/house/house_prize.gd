## One raw prize of a trophy house, before a floor takes it: pressed flat, its foot at 0 and its middle over the origin,
## each piece set back so far that it can turn (house_turn.gd).
extends RefCounted

const HousePrize := preload("res://scripts/house/house_prize.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const HouseMotion := preload("res://scripts/house/house_motion.gd")
const HouseTurn := preload("res://scripts/house/house_turn.gd")

## A position and a normal of 12 bytes each and a color of 16 a corner, and the two numbers of 8 its turn measures.
const CORNER_BYTES := 56

## Mesh arrays (vertex, normal, color; three corners a triangle); nobody may change them.
var arrays: Array = []
## How wide it stands while it faces the front.
var wide := 0.0
var turn: HouseTurn


## The prize from these corners, the first `cup` of them a piece of its own (0: all are one). They are shared with
## others, so nothing is written into them.
static func of(source: Array, cup: int) -> HousePrize:
	var out := HousePrize.new()
	var press := Basis.from_scale(Vector3(1.0, 1.0, HouseMotion.DEPTH_KEPT))
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	points = Transform3D(press, Vector3.ZERO) * points
	var box := HouseStatue.box_of(points)
	var middle := box.get_center()
	points = Transform3D(Basis.IDENTITY, Vector3(-middle.x, -box.position.y, -middle.z)) * points
	out.wide = box.size.x
	out.turn = HouseTurn.of(points, cup)
	# A pressed face's normal turns toward the front.
	var light := Basis.from_scale(Vector3(1.0, 1.0, HouseMotion.LIGHT_DEPTH)).inverse()
	var facing: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var normals := PackedVector3Array()
	normals.resize(facing.size())
	for i in facing.size():
		normals[i] = (light * facing[i]).normalized()
	out.arrays = source.duplicate()
	out.arrays[Mesh.ARRAY_VERTEX] = out.turn.stood(points)
	out.arrays[Mesh.ARRAY_NORMAL] = normals
	return out


func corners() -> PackedVector3Array:
	return arrays[Mesh.ARRAY_VERTEX]


func bytes() -> int:
	return corners().size() * CORNER_BYTES
