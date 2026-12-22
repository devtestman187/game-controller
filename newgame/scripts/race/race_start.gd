## Who starts where. On the wide loop each car has a row of its own: players by score, high to low, then the computer
## cars. Only the start spots change: every car keeps its seat.
extends RefCounted

const RallySlot := preload("res://scripts/rally/rally_slot.gd")

## The track that starts one car a row; loop_a keeps the rules' own pairs, which the screen's game is made for.
const ONE_PER_ROW_TRACK_ID := "loop_b"


## True where one car takes each row; elsewhere the start is the rules' own pairs, in seat order.
static func one_per_row(track_id: String) -> bool:
	return track_id == ONE_PER_ROW_TRACK_ID


## Gives every slot its row, 0 in front. `slots` are in seat order.
static func give_rows(slots: Array[RallySlot], scores: Dictionary[String, float], race_seed: int) -> void:
	var players: Array[String] = []
	var computers: Array[String] = []
	for slot in slots:
		(players if slot.kind == RallySlot.Kind.PHONE else computers).append(slot.id)
	var front_to_back := order(players, computers, scores, race_seed)
	for slot in slots:
		slot.start_row = front_to_back.find(slot.id)


## The car ids from front to back. A player without a score has 0; the computer cars' scores are not read.
static func order(players: Array[String], computers: Array[String], scores: Dictionary[String, float],
		race_seed: int) -> Array[String]:
	# A generator of its own, so that the race's other draws stay as they are; seeded apart from theirs, so that the
	# order does not move with the rabbit.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("start %d" % race_seed)
	var draws: Dictionary[String, float] = {}
	for id in players:
		draws[id] = rng.randf()
	var out: Array[String] = players.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool:
		var score_a: float = scores.get(a, 0.0)
		var score_b: float = scores.get(b, 0.0)
		return draws[a] > draws[b] if score_a == score_b else score_a > score_b)
	out.append_array(computers)
	return out
