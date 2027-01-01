## The party's list of games, made at Start: two kinds take turns; from three on it is luck, no kind twice until all
## were played and never twice in a row. The last game is one with places where one is offered, as a team game would
## give two players its doubled points at once. It follows from the chance given, and the party saves the list.
## A vote would replace only this file.
extends RefCounted

const Kinds := preload("res://scripts/party/party_kinds.gd")


## offered: the ids the host can run. allowed: More's "Games", empty for all of them.
static func list(offered: Array[int], allowed: Array[int], players: int, length: int,
		rng: RandomNumberGenerator) -> Array[int]:
	var pool := _pool(offered, allowed, players)
	if pool.size() == 2:
		return _turns(pool, length)
	var out: Array[int] = []
	if pool.size() < 2:
		for i in length:
			out.append_array(pool)
		return out
	var with_places := pool.filter(Kinds.has_places)
	var from := pool if with_places.is_empty() else with_places
	# Filled first; luck fills the rest.
	var last: int = from[rng.randi_range(0, from.size() - 1)]
	while out.size() < length:
		out.append_array(_round(pool, out, last, length - out.size(), rng))
	return out


# The ids to pick from, each once, in the table's order. A choice or a number of players that leaves nothing is
# passed over: a party always has a game.
static func _pool(offered: Array[int], allowed: Array[int], players: int) -> Array[int]:
	var fitting: Array[int] = []
	var chosen: Array[int] = []
	for kind in Kinds.table:
		if offered.has(kind.id) and Kinds.fits(kind.id, players):
			fitting.append(kind.id)
			if allowed.is_empty() or allowed.has(kind.id):
				chosen.append(kind.id)
	if not chosen.is_empty():
		return chosen
	return offered.duplicate() if fitting.is_empty() else fitting


# The first of the table first, unless that would leave the last game without places.
static func _turns(pool: Array[int], length: int) -> Array[int]:
	var last := (length - 1) % 2
	var first := 1 if not Kinds.has_places(pool[last]) and Kinds.has_places(pool[1 - last]) else 0
	var out: Array[int] = []
	for i in length:
		out.append(pool[(first + i) % 2])
	return out


# One round: every kind once in a chance order, cut to the `left` games still to fill; `last` ends the list.
static func _round(pool: Array[int], before: Array[int], last: int, left: int,
		rng: RandomNumberGenerator) -> Array[int]:
	var order := shuffled(pool, rng)
	var ends := left <= pool.size()
	if ends:
		order.erase(last)
	# Never twice in a row, also from one round to the next.
	if not before.is_empty() and order[0] == before.back():
		order.push_back(order.pop_front())
	if ends:
		order.resize(left - 1)
		order.append(last)
	elif left == pool.size() + 1 and order.back() == last:
		# Only the last game follows this round, so this round must not end with it.
		order[-1] = order[-2]
		order[-2] = last
	return order


## A copy in an order of the generator's chance; party_teams.gd deals the sides by it too.
static func shuffled(pool: Array[int], rng: RandomNumberGenerator) -> Array[int]:
	var out: Array[int] = pool.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: int = out[i]
		out[i] = out[j]
		out[j] = held
	return out
