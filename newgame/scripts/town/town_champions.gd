## The party's champions, large in front of the lots: each their toy with raised arms and a crown, and a cup beside them.
## Built in small steps; a champion is put together in one step, so none ever stands half built.
extends RefCounted

const Layout := preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const RewardMaker := preload("res://scripts/town/town_reward.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const End := preload("res://scripts/town/town_end.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

## What a champion was built from.
const MADE_FROM := "made_from"
const CUP_SCALE := 0.047
## Up to this many champions hold the lots' own cup, with its car and toy; more hold the plain one, for the
## triangles.
const RICH_MOST := 2
## The painted shade under a champion, as (foot radius, height) in the toy's units.
const SHADE := Vector2(0.9, 2.2)

var _under: Node3D
var _toys: Toy
var _rewards: RewardMaker
var _kit: Kit
var _shade: ArrayMesh


func _init(under: Node3D, toys: Toy, rewards: RewardMaker) -> void:
	_kit = Kit.new()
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


## The lots whose own toy stands at home: with a player who did not win.
static func at_home(lots: Array[ViewLot], count: int) -> Array[int]:
	var out: Array[int] = []
	for i in mini(lots.size(), count):
		if not lots[i].champion and not lots[i].free:
			out.append(i)
	return out


func steps(lots: Array[ViewLot], layout: Layout) -> Array[Step]:
	var won := winners(lots, layout.count)
	var out: Array[Step] = []
	for i in Layout.LOTS_MOST:
		if not won.has(i) and _champion(i) != null:
			out.append(Step.new("champion gone", _free.bind(i), true))
	for place in won.size():
		var index := won[place]
		var lot := lots[index]
		var spot := Transform3D(Basis.from_scale(Vector3.ONE * layout.champion_scale), layout.champions[place])
		var rich := won.size() <= RICH_MOST
		var made_from := [lot.look.paint_key(), lot.look.hat, lot.here, rich]
		var old := _champion(index)
		if old != null and old.get_meta(MADE_FROM) == made_from:
			if old.transform != spot:
				out.append(Step.new("champion moved", old.set_transform.bind(spot), true))
			continue
		out.append_array(_toys.ready_steps(lot.look, true, not lot.here, true))
		if rich:
			var asked: Dictionary[String, bool] = {}
			out.append_array(_rewards.ready_steps(Reward.new(Message.REWARD_CUP), lot.look, true, asked))
		else:
			out.append(Step.new("champion cup", _rewards.champion_cup_mesh.bind(lot.look)))
		out.append(Step.new("champion", _make.bind(index, lot, spot, made_from), true))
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
	var toy := _toys.make(lot.look, true, not lot.here, true)
	Crown.put_on(toy, _toys.material(), not lot.here).visible = true
	out.add_child(toy)
	var rich: bool = made_from[3]
	var cup := _rewards.make(Reward.new(Message.REWARD_CUP), lot.look, true) if rich else _rewards.champion_cup(lot.look)
	cup.name = "Cup"
	cup.position = End.CUP_AT
	cup.scale = Vector3.ONE * CUP_SCALE
	out.add_child(cup)
	if _shade == null:
		_shade = Plants.shade(_kit, SHADE.x, SHADE.y, Kit.ROAD)
	_kit.instance(_shade, "Shade", false, out)
	out.transform = spot
	out.set_meta(MADE_FROM, made_from)
	_under.add_child(out)
