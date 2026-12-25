## A lot's rewards laid out: the last one won big, up to three older ones small in front, the rest counted.
extends "res://tests/case.gd"

const Layout := preload("res://scripts/town/town_layout.gd")
const Lot := preload("res://scripts/town/town_lot.gd")
const Shelf := preload("res://scripts/town/town_shelf.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")


func _lot() -> Lot:
	return Layout.new(4).lots[1]


# Rewards in the order won; the puzzle's id names each one.
func _won(count: int) -> Array[Reward]:
	var out: Array[Reward] = []
	for i in count:
		out.append(Reward.new(Message.REWARD_STATUE, "p%d" % i))
	return out


func _names(shelf: Shelf) -> Array:
	return shelf.places.map(func(p: Shelf.Place) -> String: return p.reward.puzzle)


func test_no_reward_lays_out_nothing() -> void:
	var shelf := Shelf.of(_lot(), _won(0))
	eq(shelf.places.size(), 0, "places")
	eq(shelf.more, 0, "more")
	eq(shelf.has_newest(), false, "no newest")
	eq(shelf.older_count(), 0, "older")


func test_one_reward_is_the_newest_at_its_spot_and_size() -> void:
	var lot := _lot()
	var shelf := Shelf.of(lot, _won(1))
	eq(shelf.places.size(), 1, "places")
	eq(shelf.has_newest(), true, "newest")
	eq(shelf.older_count(), 0, "older")
	if shelf.places.size() == 1:
		eq(shelf.places[0].newest, true, "big")
		eq(shelf.places[0].at, lot.newest, "spot")
		eq(shelf.places[0].scale, lot.newest_scale, "size")


func test_four_rewards_stand_newer_first_in_front() -> void:
	var lot := _lot()
	var shelf := Shelf.of(lot, _won(4))
	eq(_names(shelf), ["p3", "p2", "p1", "p0"], "the last won first")
	eq(shelf.older_count(), 3, "older")
	eq(shelf.more, 0, "more")
	for i in range(1, shelf.places.size()):
		eq(shelf.places[i].newest, false, "small")
		eq(shelf.places[i].at, lot.older[i - 1], "older spot %d" % i)
		eq(shelf.places[i].scale, lot.older_scale, "older size")


func test_what_has_no_room_is_counted() -> void:
	# Six won: one big, three small, two on the sign.
	var shelf := Shelf.of(_lot(), _won(6))
	eq(_names(shelf), ["p5", "p4", "p3", "p2"], "the four last")
	eq(shelf.more, 2, "more")
	eq(Shelf.of(_lot(), _won(5)).more, 1, "one past the room")
