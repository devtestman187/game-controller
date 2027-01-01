## The goal page on the big screen: the sentence over the town, "Go on" after its quiet moment, and Pause holds it.
extends "res://tests/party_pause_case.gd"

const GoalPage := preload("res://scripts/party/screens/goal_page.gd")


func _goal() -> Control:
	return page.find_child("GoalPage", true, false) as Control


func _press(node_name: String) -> void:
	var found := page.find_child(node_name, true, false) as Button
	check(found != null, node_name + " is there")
	if found != null:
		found.pressed.emit()


func test_start_shows_the_sentence_over_the_town() -> void:
	# Alone the goal is the crown's height (test_party_sky_crown.gd).
	players = 2
	await _to_card(SCREENS[3], Page.Kind.BIG, Party.GOAL_MS)
	eq(_party().phase, Party.Phase.GOAL, "phase")
	check(_goal() != null and _goal().is_visible_in_tree(), "the goal page is up")
	if _goal() == null:
		return
	var title := _goal().find_child("Title", true, false) as Label
	eq(title.text, "Build the tallest trophy tower!", "the words")
	check(not page.lobby.is_visible_in_tree(), "the lobby is put away")
	check(page.card == null, "no card yet")


func test_the_town_is_asked_for_again_only_when_the_party_changed() -> void:
	players = 2
	await _to_card(SCREENS[3], Page.Kind.BIG, Party.GOAL_MS)
	var goal := _goal() as GoalPage
	# 3 s of the goal's 5.
	await _pictures(30)
	eq([_party().phase, goal.builds], [Party.Phase.GOAL, 1], "nothing new in 30 pictures")
	_party().set_here(2, not _party().player(2).here)
	await _pictures(5)
	eq(goal.builds, 2, "a player came or went")


func test_go_on_takes_nothing_at_once_and_then_brings_the_card() -> void:
	await _to_card(SCREENS[3], Page.Kind.BIG, Party.GOAL_MS)
	await _pictures(10)
	_press("GoOn")
	eq(_party().phase, Party.Phase.GOAL, "1 s in")
	# Past the 1.2 s and past the pause a swallowed press asks for.
	await _pictures(5)
	_press("GoOn")
	await _pictures(1)
	eq(_party().phase, Party.Phase.CARD, "1.6 s in")
	check(_goal() == null, "the goal page is gone")


func test_pause_holds_the_goal() -> void:
	await _to_card(SCREENS[1], Page.Kind.BIG, Party.GOAL_MS)
	_press("PauseGoal")
	eq(_party().paused, true, "paused")
	# 7 s, past the goal's 5 s.
	await _pictures(70)
	eq(_party().phase, Party.Phase.GOAL, "still the goal")
