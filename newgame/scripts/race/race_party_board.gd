## What stands on one track in the big screen's party race, built in short pieces: the town, the countryside round it,
## the game pieces and the whale's fountain, and after them the shapes every race wears, whoever drives.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Surround := preload("res://scripts/race/race_party_surround.gd")
const Pieces := preload("res://scripts/race/race_pieces.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Grounds := preload("res://scripts/race/race_grounds.gd")
const EffectMeshes := preload("res://scripts/race/race_effect_meshes.gd")
const DirtMeshes := preload("res://scripts/race/race_dirt_meshes.gd")
const Leaves := preload("res://scripts/race/race_leaves.gd")

## Holds everything built; its owner puts it into the tree.
var node := Node3D.new()
var track: RallyTrack
## Null until their pieces have run; the fountain also on a track without one.
var pieces: Pieces
var whale: Whale

var _kit: Kit
var _todo: Array[Callable] = []


func _init(kit: Kit, rally_track: RallyTrack) -> void:
	_kit = kit
	track = rally_track
	var town := Scenery.new(kit, track)
	# A town not kept yet is made in its own pieces. Lambdas hold on to the Scenery, which a bound method would not.
	for i in town.pieces_left():
		_todo.append(func() -> void: town.keep_piece())
	_todo.append(func() -> void: town.build(node))
	# loop_b's own woods reach the screen's edges; far trees at random would stand on its open lawn.
	if track.id != "loop_b":
		_todo.append(func() -> void: Surround.build(_kit, node))
	_todo.append_array([_add_pieces, _add_whale])
	# The shapes that are not kept yet, one a piece, for the cars to wear.
	_todo.append_array([Cars.wheel_mesh, Cars.key_mesh, Grounds.shade_mesh, Grounds.disc_mesh,
		EffectMeshes.kept_arrow, EffectMeshes.kept_star, EffectMeshes.kept_puff, DirtMeshes.kept_clod,
		DirtMeshes.kept_dust, DirtMeshes.kept_mark, Leaves.kept_leaf])


## One piece; nothing once all are done.
func step() -> void:
	if not _todo.is_empty():
		var piece: Callable = _todo.pop_front()
		piece.call()


## The pieces still to do; a piece may add more.
func left() -> int:
	return _todo.size()


func _add_pieces() -> void:
	pieces = Pieces.new(_kit, track, node)


# The fountain's own pieces come next, before anything queued after it.
func _add_whale() -> void:
	whale = Whale.for_track(_kit, track, node, false)
	if whale != null:
		var rest := whale.build_steps(_kit)
		rest.append_array(_todo)
		_todo = rest
