## The lots' own things: one holder for each lot, "Lot0" on. A lot is built anew only when what stands on it changes,
## beside the old one and swapped in by its last step, so that a list cancelled half way leaves the old lot standing.
## Another number of lots only moves what stands.
extends RefCounted

## A new lot took its place and is shown.
signal stood(index: int, holder: Node3D)

const Layout:= preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Pieces := preload("res://scripts/town/town_pieces.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const RewardMaker := preload("res://scripts/town/town_reward.gd")
const Shelf := preload("res://scripts/town/town_shelf.gd")
const ShelfPlace := preload("res://scripts/town/town_shelf_place.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Fit := preload("res://scripts/town/town_fit.gd")
const Message := preload("res://scripts/join/message.gd")

## A holder's meta: what stands in it (set by its last step) and for how many lots it was placed.
const STANDS := "stands"
const PLACED := "placed"

var _under: Node3D
var _toys: Toy
var _rewards: RewardMaker


func _init(under: Node3D, toys: Toy, rewards: RewardMaker) -> void:
	_under = under
	_toys = toys
	_rewards = rewards


## The steps from what stands to these lots; none when all of it stands.
func steps(lots: Array[ViewLot], layout: Layout, pieces: Pieces) -> Array[Step]:
	_drop_unfinished()
	var out: Array[Step] = []
	var count := mini(lots.size(), layout.count)
	for i in Layout.LOTS_MOST:
		var holder := _holder("Lot%d" % i)
		if i >= count:
			if holder != null:
				out.append(Step.new("gone", _free.bind(holder), true))
		elif holder == null or holder.get_meta(STANDS) != _key(lots[i]):
			out.append_array(_lot_steps(i, lots[i], layout, pieces))
		else:
			if holder.get_meta(PLACED) != layout.count:
				out.append(Step.new("moved", _place.bind(holder, i, lots[i], layout, pieces), true))
			# The lead is no part of what stands: it only shows or hides the crown the toy already has.
			# Nor is a champion's walk: their toy is hidden while they stand in front, and then comes back.
			var toy := holder.get_node_or_null("Toy") as Node3D
			if toy != null and toy.visible == lots[i].champion:
				out.append(Step.new("toy walks", _walk.bind(toy, i, lots[i].champion, pieces), true))
			var crown := holder.get_node_or_null("Toy/Crown") as Node3D
			if crown != null and crown.visible != lots[i].leads:
				out.append(Step.new("crown", crown.set_visible.bind(lots[i].leads), true))
	return out


# What a cancelled list left half built. The first build of a lot has its name already, but no key yet.
func _drop_unfinished() -> void:
	for child in _under.get_children():
		var next := child.name.begins_with("Next")
		if next or (child.name.begins_with("Lot") and not child.has_meta(STANDS)):
			_free(child as Node3D)


func _holder(called: String) -> Node3D:
	return _under.get_node_or_null(called) as Node3D


func _free(holder: Node3D) -> void:
	_under.remove_child(holder)
	holder.free()


static func _key(lot: ViewLot) -> Array:
	if lot.free:
		return ["free"]
	var won: Array = []
	for reward in lot.rewards:
		won.append([reward.kind, reward.puzzle])
	return [lot.look.paint_key(), lot.look.hat, lot.here, lot.cheers, won]


static func _shelf(at: Layout.Lot, lot: ViewLot) -> Shelf:
	var won: Array[RewardMaker.Reward] = []
	if not lot.free:
		won = lot.rewards
	return Shelf.of(at, won)


func _lot_steps(index: int, lot: ViewLot, layout: Layout, pieces: Pieces) -> Array[Step]:
	var holder := Node3D.new()
	var standing := _holder("Lot%d" % index) != null
	holder.name = ("Next%d" if standing else "Lot%d") % index
	holder.visible = not standing
	_under.add_child(holder)
	var shelf := _shelf(layout.lots[index], lot)
	var look: RewardMaker.PlayerLook = null if lot.free else lot.look
	# Meshes two rewards share are asked for once.
	var asked: Dictionary[String, bool] = {}
	var out: Array[Step] = []
	if shelf.places.is_empty():
		out.append(Step.new("reward", _stand.bind(holder, look)))
	for n in shelf.places.size():
		var place := shelf.places[n]
		out.append_array(_rewards.ready_steps(place.reward, look, place.newest, asked))
		if place.reward.kind == Message.REWARD_STATUE:
			out.append(Step.new("warm", _rewards.warm.bind(_under, place.reward, look)))
		out.append(Step.new("reward", _reward.bind(holder, look, place.reward, place.newest)))
	if not lot.free:
		out.append_array(_toys.ready_steps(lot.look, lot.cheers, not lot.here, true))
		out.append(Step.new("toy", _toy.bind(holder, lot)))
	out.append(Step.new("lot", _finish.bind(holder, index, lot, layout, pieces), true))
	return out


static func _put(holder: Node3D, node: Node3D, node_name: String) -> void:
	node.name = node_name
	# Not seen before it has its place.
	node.visible = false
	holder.add_child(node)


func _stand(holder: Node3D, look: RewardMaker.PlayerLook) -> void:
	_put(holder, _rewards.stand(look), "Reward0")


func _reward(holder: Node3D, look: RewardMaker.PlayerLook, reward: RewardMaker.Reward, newest: bool) -> void:
	_put(holder, _rewards.make(reward, look, newest), "Reward%d" % holder.get_child_count())


func _toy(holder: Node3D, lot: ViewLot) -> void:
	var toy := _toys.make(lot.look, lot.cheers, not lot.here, true)
	Crown.put_on(toy, _toys.material(), not lot.here).visible = lot.leads
	_put(holder, toy, "Toy")


# The last step of a new lot: it is placed, takes the old one's name and is shown.
func _finish(holder: Node3D, index: int, lot: ViewLot, layout: Layout, pieces: Pieces) -> void:
	var called := "Lot%d" % index
	var old := _holder(called)
	if old != null and old != holder:
		_free(old)
		holder.name = called
	_place(holder, index, lot, layout, pieces)
	holder.visible = true
	holder.set_meta(STANDS, _key(lot))
	stood.emit(index, holder)


func _place(holder: Node3D, index: int, lot: ViewLot, layout: Layout, pieces: Pieces) -> void:
	var at := layout.lots[index]
	var shelf := _shelf(at, lot)
	pieces.set_held(index, shelf.older_count(), shelf.has_newest())
	if shelf.places.is_empty():
		_at(holder.get_node("Reward0") as Node3D, at.newest, at.newest_scale)
	for n in shelf.places.size():
		var place := shelf.places[n]
		var node := holder.get_node("Reward%d" % n) as Node3D
		_at(node, place.at, Fit.size_on_lot(node, place.at.x, place.scale, at.middle_x, layout.apart))
	var out := not lot.free and lot.champion
	if lot.free:
		pieces.set_out(index, false)
	else:
		var toy := holder.get_node("Toy") as Node3D
		_at(toy, at.toy, at.toy_scale)
		_walk(toy, index, out, pieces)
	holder.set_meta(PLACED, layout.count)


static func _walk(toy: Node3D, index: int, out: bool, pieces: Pieces) -> void:
	toy.visible = not out
	pieces.set_out(index, out)


static func _at(node: Node3D, place: Vector3, size: float) -> void:
	node.position = place
	node.scale = Vector3.ONE * size
	node.visible = true
