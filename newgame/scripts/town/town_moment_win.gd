## One winner of the game just played: which lot, the points before it, and how many of that lot's last rewards are
## new (one: a game gives one reward). Data.
extends RefCounted

var lot := 0
var points_before := 0
var new_rewards := 1


func _init(lot_index: int, before: int, count := 1) -> void:
	lot = lot_index
	points_before = before
	new_rewards = count
