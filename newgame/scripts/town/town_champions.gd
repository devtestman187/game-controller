## The party's champions, large in front of the lots: each their toy with raised arms and a crown, and a cup beside them.
## Built in small steps; a champion is put together in one step, so none ever stands half built.
extends RefCounted

const Layout := preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const RewardMaker := preload("res://scripts/town/town_reward.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

## What a champion was built from.
const MADE_FROM := "made_from"
## The cup beside the toy, in the toy's units: at its right foot and in front, under the raised hand.
const CUP_AT := Vector3(1.7, 0, 0.9)
const CUP_SCALE := 0.047

var _under: Node3D
var _toys: Toy
var _rewards: RewardMaker


func _init(under: Node3D, toys: Toy, rewards: RewardMaker) -> void:
	_under = under
	_toys = toys
	_rewards = rewards


## The lots that won, by number. A lot without a player never wins.
static func winners(lots: Array[ViewLot], count: int) -> Array[int]:
	var out: Array[int] = []
	for i in mini(lots.size(), count):
		if lots[i].champion and not lots[i].free:
			out.append(i)
	return out


func steps(lots: Array[ViewLot], layout: Layout) -> Array[Step]:
	var won := winners(lots, layout.count)
	var out: Array[Step] = []
	for i in Layout.LOTS_MOST:
		if not won.has(i) and _champion(i) != null:
			out.append(Step.new("champion gone", _free.bind(i)))
	var cup := Reward.new(Message.REWARD_CUP)
	# Meshes two champions share are asked for once.
	var asked: Dictionary[String, bool] = {}
	for place in won.size():
		var index := won[place]
		var lot := lots[index]
		var spot := Transform3D(Basis.from_scale(Vector3.ONE * layout.champion_scale), layout.champions[place])
		var made_from := [lot.look.color, lot.look.hat, lot.here]
		var old := _champion(index)
		if old != null and old.get_meta(MADE_FROM) == made_from:
			if old.transform != spot:
				out.append(Step.new("champion moved", old.set_transform.bind(spot)))
			continue
		out.append_array(_toys.ready_steps(lot.look, true, not lot.here))
		out.append_array(_rewards.ready_steps(cup, lot.look, false, asked))
		out.append(Step.new("champion", _make.bind(index, lot, spot, made_from)))
	return out


func _champion(index: int) -> Node3D:
	return _under.get_node_or_null("Champ%d" % index) as Node3D


func _free(index: int) -> void:
	var old := _champion(index)
	_under.remove_child(old)
	old.free()


func _make(index: int, lot: ViewLot, spot: Transform3D, made_from: Array) -> void:
	if _champion(index) != null:
		_free(index)
	var out := Node3D.new()
	out.name = "Champ%d" % index
	var toy := _toys.make(lot.look, true, not lot.here)
	Crown.put_on(toy, _toys.material(), not lot.here).visible = true
	out.add_child(toy)
	var cup := _rewards.make(Reward.new(Message.REWARD_CUP), lot.look, false)
	cup.name = "Cup"
	cup.position = CUP_AT
	cup.scale = Vector3.ONE * CUP_SCALE
	out.add_child(cup)
	out.transform = spot
	out.set_meta(MADE_FROM, made_from)
	_under.add_child(out)
