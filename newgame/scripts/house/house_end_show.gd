## What the end of a party does to the standing town, `seconds` after it was seen: a crown for each winner comes down
## from the one place in the sky onto their toy, and when it sits the winners cheer, without the hat that would be
## under the crown. The other toys hang their arms. No toy is made anew: its meshes are changed, and leave() gives
## them back. A child of the town while the end page shows it.
extends Node

const HouseTown := preload("res://scripts/house/house_town.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const HouseEnd := preload("res://scripts/house/house_end.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Step := preload("res://scripts/town/town_step.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## A toy's meta: the pose this show last gave it.
const POSED := &"end_pose"
## The crown waits with its middle this far down the screen, where there is sky: the camera is the board's and does not
## step back for it.
const SKY_SHARE := 0.24
## From the crown's foot to its middle, in town units, as large as it is in the sky.
const CROWN_HALF_HIGH := 1.6

var _view: HouseTown
var _lots: Array[ViewLot] = []
## The places in _lots whose players win the crown.
var _winners: Array[int] = []
var _toys := Toy.new(Kit.new())
## The meshes a pose will need, made one a picture while the crown is on its way.
var _ahead: Array[Step] = []


func setup(view: HouseTown, lots: Array[ViewLot], winners: Array[int]) -> void:
	_view = view
	_lots = lots
	_winners = winners
	_ahead.clear()
	for i in _lots.size():
		var lot := _lots[i]
		if lot.free:
			continue
		_ahead.append_array(_toys.ready_steps(lot.look, false, not lot.here))
		if _winners.has(i):
			_ahead.append_array(_toys.ready_steps(_bare(lot.look), true, not lot.here))


func play(seconds: float) -> void:
	if not _ahead.is_empty():
		var next: Step = _ahead.pop_front()
		next.run.call()
	var sits := HouseEnd.sits(seconds)
	for i in _lots.size():
		var toy := _view.toy_of(i)
		if _lots[i].free or toy == null:
			continue
		var wins := sits and _winners.has(i)
		if toy.get_meta(POSED, "") != str(wins):
			_toys.pose(toy, _bare(_lots[i].look) if wins else _lots[i].look, wins, not _lots[i].here)
			toy.set_meta(POSED, str(wins))
	_place_crowns(HouseEnd.down(seconds))


## The town is every page's: the toys are dressed as they were and the one crown is left.
func leave() -> void:
	for i in _lots.size():
		var toy := _view.toy_of(i)
		if toy != null and toy.has_meta(POSED):
			_toys.pose(toy, _lots[i].look, _lots[i].cheers, not _lots[i].here)
			toy.remove_meta(POSED)
	var surround := _surround()
	if surround == null:
		return
	(surround.get_node("Crown") as Node3D).visible = false
	for n in range(1, _lots.size()):
		var extra := surround.get_node_or_null("Crown%d" % n)
		if extra != null:
			surround.remove_child(extra)
			extra.free()


func _surround() -> Node3D:
	return _view.get_node_or_null("Built/Surroundings") as Node3D


# One crown's mesh, drawn once for each winner: they start as one and part on the way down.
func _place_crowns(share: float) -> void:
	var surround := _surround()
	if surround == null:
		return
	var first := surround.get_node("Crown") as Node3D
	# drop() hangs the crown over a house of this height.
	var from := _sky_foot() - Layout.TOY_HIGH - Surround.CROWN_GAP
	var n := 0
	for i: int in _winners:
		var toy := _view.toy_of(i)
		if toy == null:
			continue
		var called := "Crown" if n == 0 else "Crown%d" % n
		var crown := surround.get_node_or_null(called) as Node3D
		if crown == null:
			crown = first.duplicate() as Node3D
			crown.name = called
			surround.add_child(crown)
		var onto := (toy.get_parent() as Node3D).position + toy.position + Vector3(0, Surround.HEAD_HIGH, 0)
		crown.visible = true
		Surround.drop(crown, share, from, onto)
		n += 1


# The height of the waiting crown's foot: in the sky, and never under the toys.
func _sky_foot() -> float:
	var camera := _view.camera
	var screen := camera.get_viewport().get_visible_rect().size
	var at := Vector2(screen.x * 0.5, screen.y * SKY_SHARE)
	var from := camera.project_ray_origin(at)
	var way := camera.project_ray_normal(at)
	var seen := from.y - way.y * from.z / way.z
	return maxf(seen - CROWN_HALF_HIGH, _view.tallest() + Layout.TOY_HIGH + Surround.CROWN_GAP)


static func _bare(look: PlayerLook) -> PlayerLook:
	return PlayerLook.new(look.color, "")
