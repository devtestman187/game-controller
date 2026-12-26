## A reward that a phone is first told under Pause: Pause has ended the big screen's moment, so after it nothing falls
## on the phone either. The finished house stands, with its "+3", the words and the leader's "Go on" as after a
## landing.
extends "res://tests/case.gd"

const Stage := preload("res://tests/party_phone_stage.gd")

## Far more pictures than one house's steps.
const PICTURES := 400

var stage: Stage


func unmount() -> void:
	super()
	if stage != null:
		stage.free_parts()
		stage = null


func _stands() -> void:
	for i in PICTURES:
		if stage.page.lot.is_standing():
			return
		await tree.process_frame
	check(false, "the house never stood")


## From the results to the reward with Pause already on, and then "Keep playing". The winner is this phone.
func _told_under_pause() -> void:
	stage = Stage.new()
	await mount(stage.page, Stage.SCREENS[0][0])
	stage.enter(Stage.SCREENS[0][1])
	stage.tell("results", Stage.EIGHT, true, 1)
	var said := stage.client.said
	said.phase = "reward"
	said.paused = true
	stage.page.show_told(said)
	said.paused = false
	stage.page.show_told(said)


func test_nothing_falls_and_all_comes_as_after_a_landing() -> void:
	await _told_under_pause()
	eq(stage.page.lot.dropping(), false, "a floor on its way")
	await _stands()
	eq(stage.page.lot.awaiting_landing(), false, "still waiting for a landing")
	var newest := stage.page.lot.view.get_node("Built/Lot0/House/Newest") as Node3D
	eq([newest.visible, newest.position.x, newest.position.z], [true, 0.0, 0.0], "the newest floor in its place")
	var plus := stage.page.lot.get_node("PlusSign") as Label
	# The last of the eight floors, "-3", has three stars.
	eq([plus.visible, plus.text], [true, "+3"], "the sign")
	eq([stage.page.reward.words.visible, stage.page.reward.words.text], [true, "You won a trophy!"], "the words")
	var button := stage.page.reward.find_child("GoOn", false, false) as Button
	eq(button != null and button.is_visible_in_tree(), true, "Go on")


## A pause that starts once the floor is falling is no business of this rule, and neither is the next party.
func test_a_reward_told_without_a_pause_still_falls() -> void:
	stage = Stage.new()
	await mount(stage.page, Stage.SCREENS[0][0])
	stage.enter(Stage.SCREENS[0][1])
	stage.tell("results", Stage.EIGHT, true, 1)
	stage.tell("reward", Stage.EIGHT, true, 1)
	eq(stage.page.lot.dropping(), true, "a floor on its way")
