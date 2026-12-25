## One winner's lot during the moment: its rewards, toy, points and "+2", set from the time alone. It moves the
## nodes the town stands on; what the standing town has no node for (the reward that goes into "+2", the empty stand of
## a first win) is built by the steps and freed at the end.
extends RefCounted

const Layout := preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Win := preload("res://scripts/town/town_moment_win.gd")
const Span := preload("res://scripts/town/town_moment_time.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Fit := preload("res://scripts/town/town_fit.gd")
const Room := preload("res://scripts/town/town_room.gd")
const RewardMaker := preload("res://scripts/town/town_reward.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

## The little hop of a reward that moves up, so it does not slide through things.
const HOP_UNITS := 0.6
## The new reward starts at most this high, falls for this share of its span, then bounces this high.
const DROP_UNITS := 3.0
const FALL_SHARE := 0.6
const BOUNCE_UNITS := 0.5
## It grows in over this share of the drop, so it never pops up.
const GROW_SHARE := 0.2
## Where the picture has no room over it, this share of its height is given up to fall from, growing as it comes down.
const SMALLER_SHARE := 0.35
## How much it flattens as it lands.
const SQUASH := 0.12
## The toy jumps this high, once every JUMP_S; four jumps fill the cheer.
const JUMP_UNITS := 0.35
const JUMP_S := Span.CHEER_S / 4.0
const ARMS_UP_S := 0.35
## How far the raised arms swing back down with each wave, and how many waves.
const WAVE := 0.25
const WAVES := 3
const COUNT_S := 2.0
## A size of nothing: a basis of exact 0 cannot be turned.
const NONE := 0.001


## A node of the lot with where it stands before the moment and after it.
class Moved:
	var node: Node3D
	var from: Vector3
	var from_size: float
	var to: Vector3
	var to_size: float


var _view: View
var _lot: ViewLot
var _win: Win
var _at: Layout.Lot
var _apart: float
var _newest: Moved
## How high above its place the new reward starts.
var _drop := DROP_UNITS
## The room over the new reward (x) and its height (y), where it comes to rest.
var _over := Vector2.ZERO
var _older: Array[Moved] = []
var _leaving: Moved
var _stand: Moved
var _toy: Node3D
var _toy_stands := Vector3.ZERO
## The last one's mesh as it stood when it was the newest (a cup is fuller there) and as it stands after.
var _full: Mesh
var _light: Mesh


func _init(view: View, lot: ViewLot, win: Win, layout: Layout) -> void:
	_view = view
	_lot = lot
	_win = win
	_at = layout.lots[win.lot]
	_apart = layout.apart


## Run after the town's own steps.
func steps() -> Array[Step]:
	var maker := _view.reward_maker()
	var asked: Dictionary[String, bool] = {}
	var out: Array[Step] = []
	var held := _lot.rewards.size() - _win.new_rewards
	if held == 0:
		out.append(Step.new("moment stand", _make_stand))
	else:
		var last := _lot.rewards[held - 1]
		out.append_array(maker.ready_steps(last, _lot.look, true, asked))
		if last.kind == Message.REWARD_CUP:
			out.append(Step.new("moment last", _make_full.bind(last)))
	if held > _at.older.size():
		var gone := _lot.rewards[held - 1 - _at.older.size()]
		out.append_array(maker.ready_steps(gone, _lot.look, false, asked))
		out.append(Step.new("moment leaving", _make_leaving.bind(gone)))
	out.append(Step.new("moment lot", _take_places))
	return out


func _holder() -> Node3D:
	return _view.get_node("Built/Lot%d" % _win.lot) as Node3D


func _make_full(last: Reward) -> void:
	var made := _view.reward_maker().make(last, _lot.look, true)
	_full = (made.get_node("Mesh") as MeshInstance3D).mesh
	made.free()


func _add(node: Node3D, called: String, at: Vector3, size: float) -> Moved:
	node.name = called
	node.visible = false
	_holder().add_child(node)
	var out := Moved.new()
	out.node = node
	out.from = at
	out.from_size = Fit.size_on_lot(node, at.x, size, _at.middle_x, _apart)
	return out


func _make_stand() -> void:
	_stand = _add(_view.reward_maker().stand(_lot.look), "Stand", _at.newest, _at.newest_scale)


func _make_leaving(gone: Reward) -> void:
	var spot := _at.older[_at.older.size() - 1]
	_leaving = _add(_view.reward_maker().make(gone, _lot.look, false), "Leaving", spot, _at.older_scale)
	_leaving.to = _at.more
	_leaving.to_size = 0.0


# The town stands as after the game: that is where everything ends.
func _take_places() -> void:
	var holder := _holder()
	_newest = _standing(holder.get_node("Reward0") as Node3D)
	var held := _lot.rewards.size() - _win.new_rewards
	_older.clear()
	for k in range(1, mini(held, _at.older.size()) + 1):
		var moved := _standing(holder.get_node("Reward%d" % k) as Node3D)
		var spot := _at.newest if k == 1 else _at.older[k - 2]
		if k == 1 and _full != null:
			var mesh := moved.node.get_node("Mesh") as MeshInstance3D
			_light = mesh.mesh
			mesh.mesh = _full
		moved.from = spot
		moved.from_size = Fit.size_on_lot(moved.node, spot.x, _at.newest_scale if k == 1 else _at.older_scale,
			_at.middle_x, _apart)
		if k == 1 and _full != null:
			(moved.node.get_node("Mesh") as MeshInstance3D).mesh = _light
		_older.append(moved)
	_toy = holder.get_node("Toy") as Node3D
	_toy_stands = _toy.position


static func _standing(node: Node3D) -> Moved:
	var out := Moved.new()
	out.node = node
	out.to = node.position
	out.to_size = node.scale.x
	return out


func pose(time_s: float) -> void:
	var shift := Span.eased(time_s, Span.SHIFT_AT_S, Span.SHIFT_S)
	_pose_older(shift)
	_pose_drop(clampf((time_s - Span.DROP_AT_S) / Span.DROP_S, 0.0, 1.0))
	_pose_toy(time_s - Span.CHEER_AT_S)
	_pose_signs(shown_points(time_s), shift > 0.999)


func _pose_older(shift: float) -> void:
	for k in _older.size():
		_slide(_older[k], shift)
	if _full != null and not _older.is_empty():
		(_older[0].node.get_node("Mesh") as MeshInstance3D).mesh = _full if shift < 0.5 else _light
	if _leaving != null:
		_slide(_leaving, shift)
		_leaving.node.visible = shift < 0.999


static func _slide(moved: Moved, share: float) -> void:
	var hop := Vector3.UP * HOP_UNITS * sin(PI * share)
	moved.node.position = moved.from.lerp(moved.to, share) + hop
	moved.node.scale = Vector3.ONE * maxf(lerpf(moved.from_size, moved.to_size, share), NONE)


## The new reward's whole fall stays in the picture seen from `eye`, where it is watched from: it starts no higher
## than the room over it and a part of its own height, and is as much smaller up there as that asks.
func fit_drop(eye: Transform3D) -> void:
	_over = Room.over(_newest.node, eye, Layout.FOV_DEG)
	_drop = minf(DROP_UNITS, _over.x + _over.y * SMALLER_SHARE)


func _pose_drop(share: float) -> void:
	var high := 0.0
	var flat := 0.0
	if share < FALL_SHARE:
		high = _drop * (1.0 - pow(share / FALL_SHARE, 2.0))
	else:
		var bounce := (share - FALL_SHARE) / (1.0 - FALL_SHARE)
		high = 4.0 * minf(BOUNCE_UNITS, _drop) * bounce * (1.0 - bounce)
		flat = SQUASH * sin(PI * minf(bounce * 2.0, 1.0))
	var fits := (_over.x + _over.y - high) / _over.y if _over.y > 0.0 else 1.0
	var size := maxf(_newest.to_size * minf(smoothstep(0.0, GROW_SHARE, share), fits), NONE)
	_newest.node.position = _newest.to + Vector3.UP * high
	_newest.node.scale = Vector3(1.0 + flat * 0.5, 1.0 - flat, 1.0 + flat * 0.5) * size
	_newest.node.visible = share > 0.0001
	if _stand != null:
		var left := 1.0 - smoothstep(0.0, FALL_SHARE, share)
		_stand.node.position = _stand.from
		_stand.node.scale = Vector3.ONE * maxf(_stand.from_size * left, NONE)
		_stand.node.visible = share < FALL_SHARE


# `cheer_s` runs from the start of the cheer; before it the arms hang.
func _pose_toy(cheer_s: float) -> void:
	var jumping := cheer_s > 0.0 and cheer_s < Span.CHEER_S
	var jump := absf(sin(PI * cheer_s / JUMP_S)) if jumping else 0.0
	_toy.position = _toy_stands + Vector3.UP * JUMP_UNITS * jump
	var raised := _raised(cheer_s)
	for side in 2:
		var arm := _toy.get_node("ArmRight" if side == 0 else "ArmLeft") as Node3D
		arm.transform = Toy.arm_at(side, raised, _lot.cheers)


# 0 is hanging, 1 is straight up. It ends as the standing toy holds them.
func _raised(cheer_s: float) -> float:
	var up := Span.eased(cheer_s, 0.0, ARMS_UP_S)
	if not _lot.cheers:
		up = minf(up, 1.0 - Span.eased(cheer_s, Span.CHEER_S - ARMS_UP_S, ARMS_UP_S))
	var wave_s := (Span.CHEER_S - 2.0 * ARMS_UP_S) / WAVES
	var waved := clampf(cheer_s - ARMS_UP_S, 0.0, wave_s * WAVES)
	return up - WAVE * (0.5 - 0.5 * cos(TAU * waved / wave_s))


## What the winner's card says at `time_s`.
func shown_points(time_s: float) -> int:
	var share := Span.eased(time_s - Span.CHEER_AT_S, 0.0, COUNT_S)
	return _win.points_before + floori((_lot.points - _win.points_before) * share + 0.0001)


func _pose_signs(shown: int, shifted: bool) -> void:
	var card := _view.signs.get_node("Card%d" % _win.lot)
	(card.get_node("Points") as Label).text = str(shown)
	var after := _lot.rewards.size() - 1 - _at.older.size()
	if after <= 0:
		return
	var before := after - _win.new_rewards
	var chip := _view.signs.get_node("More%d" % _win.lot) as Control
	(chip.get_node("Text") as Label).text = "+%d" % (after if shifted else before)
	chip.visible = shifted or before > 0


## Frees what the standing town does not have. Only after the last pose.
func drop_extras() -> void:
	for moved: Moved in [_leaving, _stand]:
		if moved != null:
			moved.node.get_parent().remove_child(moved.node)
			moved.node.free()
	_leaving = null
	_stand = null
