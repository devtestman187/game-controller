## The store with a limit: what was used longest ago goes first once the costs are over the limit.
extends "res://tests/case.gd"

const KeptFew := preload("res://scripts/kept_few.gd")


func test_at_the_limit_everything_stays() -> void:
	var store := KeptFew.new(10)
	store.put("a", 1, 4)
	store.put("b", 2, 6)
	eq(store.size(), 2, "entries")
	eq(store.held(), 10, "held")


func test_one_past_the_limit_drops_the_oldest() -> void:
	var store := KeptFew.new(10)
	store.put("a", 1, 4)
	store.put("b", 2, 6)
	store.put("c", 3, 1)
	eq(store.has("a"), false, "a is gone")
	eq(store.held(), 7, "held")


func test_taking_an_entry_makes_it_the_newest() -> void:
	var store := KeptFew.new(10)
	store.put("a", 1, 5)
	store.put("b", 2, 5)
	eq(store.take("a"), 1, "a")
	store.put("c", 3, 5)
	eq(store.has("a"), true, "a stays")
	eq(store.has("b"), false, "b went")


func test_asking_whether_it_is_kept_counts_as_use() -> void:
	var store := KeptFew.new(10)
	store.put("a", 1, 5)
	store.put("b", 2, 5)
	check(store.has("a"), "a is kept")
	store.put("c", 3, 5)
	eq([store.has("a"), store.has("b")], [true, false], "a, b")


func test_putting_again_replaces_the_cost() -> void:
	var store := KeptFew.new(10)
	store.put("a", 1, 8)
	store.put("a", 2, 3)
	eq([store.size(), store.held(), store.take("a")], [1, 3, 2], "entries, held, value")


func test_the_newest_stays_even_when_it_alone_is_over_the_limit() -> void:
	var store := KeptFew.new(10)
	store.put("a", 1, 2)
	store.put("big", 2, 11)
	eq([store.has("a"), store.has("big")], [false, true], "a, big")


func test_dropping_and_clearing_give_the_room_back() -> void:
	var store := KeptFew.new(10)
	store.put("a", 1, 4)
	store.put("b", 2, 4)
	store.drop("a")
	store.drop("nobody")
	eq([store.size(), store.held()], [1, 4], "after a drop")
	store.clear()
	eq([store.size(), store.held(), store.take("b")], [0, 0, null], "after clear")
