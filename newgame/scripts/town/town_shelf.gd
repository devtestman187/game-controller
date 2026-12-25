## One lot's rewards laid out: the last one won big at the lot's newest spot, up to three before it small in front,
## newer first, and the number that has no room, for the "+2" sign.
extends RefCounted

const Reward := preload("res://scripts/party/party_reward.gd")
const Lot := preload("res://scripts/town/town_lot.gd")
const Place := preload("res://scripts/town/town_shelf_place.gd")
const Shelf := preload("res://scripts/town/town_shelf.gd")

## The newest first.
var places: Array[Place] = []
var more := 0


## `rewards` in the order won, as the party appends them.
static func of(lot: Lot, rewards: Array[Reward]) -> Shelf:
	var out := Shelf.new()
	var count := rewards.size()
	if count == 0:
		return out
	out.places.append(Place.new(rewards[count - 1], lot.newest, lot.newest_scale, true))
	var older := mini(count - 1, lot.older.size())
	for i in older:
		out.places.append(Place.new(rewards[count - 2 - i], lot.older[i], lot.older_scale, false))
	out.more = count - 1 - older
	return out


func older_count() -> int:
	return maxi(places.size() - 1, 0)


func has_newest() -> bool:
	return not places.is_empty()
