## A phone's lot that is told a reward, then a lot without it, then the reward again before the town has rebuilt (as
## when the phone finds a restarted big screen: the party's news comes before the lot): the reward must stand.
extends "res://tests/case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SIZE := Vector2i(844, 390)
## Far more frames than a lot has pieces.
const FRAMES := 300


func _lot(rewards: Array[String]) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = 1
	lot.name = "Leo"
	lot.look = PlayerLook.of_seat(1)
	for said in rewards:
		lot.rewards.append(ViewLot.Reward.of_text(said))
	return lot


func _build(page: PhoneLot) -> void:
	for i in FRAMES:
		if page.is_standing():
			return
		await tree.process_frame


## The rewards a player sees on the lot.
func _seen_rewards(page: PhoneLot) -> int:
	var count := 0
	for child in page.view.get_node("Built/Lot0").get_children():
		if String(child.name).begins_with("Reward") and (child as Node3D).visible:
			count += 1
	return count


func test_a_reward_taken_away_and_given_back_at_once_stands() -> void:
	var page := PhoneLot.new()
	page.size = Vector2(SIZE)
	await mount(page, SIZE)
	page.set_shown(true)
	page.show_lot(_lot(["cup", "cup"]))
	await _build(page)
	eq(_seen_rewards(page), 2, "two rewards stand")
	page.show_lot(_lot([]))
	page.show_lot(_lot(["cup", "cup"]))
	for i in FRAMES:
		await tree.process_frame
	eq(_seen_rewards(page), 2, "two rewards stand again")
