## The dirt's first draw, made during the count: one piece of each kind, drawn as its pool draws it, where the camera
## looks and under the lawn, so that what a first draw waits for is there before the race. Once one count has run to the
## start, it is not made again.
extends Node3D

const Dirt := preload("res://scripts/race/race_dirt.gd")

## How far under the lawn: the largest piece, a clod, reaches about 1 unit up.
const DEPTH_UNITS := 2.0
## Clods, dust, wheel marks and the hedge's leaves.
const SHAPES := 4

var _drawn := false
var _done := false


## The pieces for this dirt, in place of any before; none for a track without dirt. They show with the next picture.
func make(dirt: Dirt) -> void:
	_clear()
	if _done or dirt == null:
		return
	visible = false
	for pool: MultiMeshInstance3D in [dirt.clods, dirt.dust, dirt.marks, dirt.leaves.many]:
		add_child(_piece(pool))


## One picture, after the camera stands at `eye`: the pieces lie where the middle of the picture meets their depth.
## They are cleared once the count is over.
func picture(counting: bool, eye: Transform3D) -> void:
	if get_child_count() == 0:
		return
	if not counting:
		_done = _drawn
		_clear()
		return
	var ahead := -eye.basis.z
	position = eye.origin + ahead * ((-DEPTH_UNITS - eye.origin.y) / ahead.y)
	visible = true
	_drawn = true


# A MultiMesh of its own, so that no place of the pool is used.
func _piece(pool: MultiMeshInstance3D) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = pool.multimesh.transform_format
	many.use_colors = pool.multimesh.use_colors
	many.mesh = pool.multimesh.mesh
	many.instance_count = 1
	many.set_instance_color(0, Color.WHITE)
	var out := MultiMeshInstance3D.new()
	out.multimesh = many
	out.cast_shadow = pool.cast_shadow
	out.custom_aabb = pool.custom_aabb
	return out


func _clear() -> void:
	for piece in get_children():
		remove_child(piece)
		piece.queue_free()
