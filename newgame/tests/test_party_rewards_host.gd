## Rewards at the party's host: an old save, and the puzzle's id on its way to the statue in "Play here".
extends "res://tests/party_host_case.gd"

const PartyAlone := preload("res://scripts/party/party_alone.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const Reward := preload("res://scripts/party/party_reward.gd")


## Everything a version 2 save holds, under the old version's number: only the number tells it apart.
func test_a_version_1_save_is_not_offered() -> void:
	open_room(1)
	var data := PartySave.to_data(hosting.party)
	drop_host()
	remove_save()
	eq(SavedJson.write(SAVE_PATH, 1, data), OK, "written")
	mount_host()
	eq(hosting.has_saved(), false, "not offered")


func test_the_statue_of_play_here_carries_the_puzzle_that_was_played() -> void:
	start()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var alone := PartyAlone.new(server, rng)
	tree.root.add_child(alone)
	alone.open_alone("Mia")
	var kinds: Array[int] = [Result.Game.SHAPE_RACE]
	alone.party.kinds = kinds
	alone.party.start()
	past_goal(alone.party)
	alone.party.kinds = kinds
	alone.party.step(Party.CARD_MS)
	var page := AloneHost.new()
	page.party_host = alone
	page.last_puzzle = "house"
	page.shape_done(true)
	var rewards := alone.party.player(PartyAlone.SEAT).rewards
	eq(rewards.map(func(reward: Reward) -> String: return reward.text()),
			["statue:house"], "the statue")
	page.free()
	tree.root.remove_child(alone)
	alone.free()
