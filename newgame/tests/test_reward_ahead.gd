## The moment got ready ahead, dropped while its own steps still wait in the town's queue: those steps do nothing, and
## it never says it is ready.
extends "res://tests/case.gd"

const Gate := preload("res://scripts/party/screens/town_gate.gd")
const RewardAhead := preload("res://scripts/party/screens/reward_ahead.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")
const State := preload("res://tests/town_state.gd")

const SCREEN := Vector2i(1280, 720)


# Ada has just won a cup.
func _party() -> Party:
	var party := Party.new([Result.Game.RALLY] as Array[int], RandomNumberGenerator.new())
	party.join(1, 1)
	party.player(1).name = "Ada"
	party.player(1).rewards.append(Reward.new(Message.REWARD_CUP))
	party.player(1).points = 3
	party.rewarded = [1] as Array[int]
	party.gains = {1: 3}
	return party


# The party ends early, or "New party": the moment is dropped and no page asks for other lots, so the queue runs on.
func test_a_moment_dropped_with_its_steps_queued_never_says_it_is_ready() -> void:
	var gate := Gate.new()
	await mount(gate, SCREEN)
	var ahead := RewardAhead.new()
	ahead.follow(gate, _party(), Rect2(Vector2.ZERO, SCREEN))
	while not gate.is_standing():
		State.run(gate.view, 1)
	check(gate.view.ahead.left() > 0, "the moment's steps wait")
	ahead.drop()
	State.run(gate.view)
	eq(ahead.is_ready(), false, "ready after the drop")
