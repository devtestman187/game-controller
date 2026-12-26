## Ten games in a row through the real pages, a Long party and then Play again: at the board after each game, what
## stands on the big screen and both phones is at most what stood after the second game.
extends "res://tests/party_evening_case.gd"

const SceneCount := preload("res://tests/party_scene_count.gd")
const Limits := preload("res://scripts/limits.gd")

const GAMES := 10
## Game 7 ends the Long party: its page is the end, not the board.
const BOARDS := 9
## Frames given at a board for the town to be built and freed things to be gone.
const STILL_FRAMES := 120
## A wooden stand, and for each of the 2 looks a bare stand, a big cup, a light cup and a small car (Rally's rewards).
const REWARD_MESHES_MOST := 1 + 2 * 4
## The chip and its words (town_sign_chip).
const NODES_A_MORE_SIGN := 2


func test_each_counter_moves() -> void:
	var holder := Node.new()
	tree.root.add_child(holder)
	var before := _counts()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	var sprite := Sprite2D.new()
	sprite.texture = PlaceholderTexture2D.new()
	sprite.material = CanvasItemMaterial.new()
	holder.add_child(mesh)
	holder.add_child(sprite)
	var orphan := Node.new()
	# Only a resource with a path is in the engine's resource count.
	var kept := Resource.new()
	kept.take_over_path("res://tests/none_kept.tres")
	var after := _counts()
	for key: String in ["meshes", "materials", "textures", "orphans", "resources"]:
		eq(after[key] - before[key], 1, key + " after one more")
	# The two added to the tree; the orphan is not one of them.
	eq(after["nodes"] - before["nodes"], 2, "nodes after two more")
	orphan.free()
	holder.free()


func test_ten_games_stay_level() -> void:
	await open_big()
	for wanted: String in ["Leo", "Mia"]:
		await add_phone(wanted)
	await press(big, "Start")
	await press(big, "Long")
	await press(big, "Start")
	var after_game: Dictionary[int, Dictionary] = {}
	for game in range(1, GAMES + 1):
		if not await _play_one():
			return
		if party().phase == Party.Phase.END:
			await press(big, "Again")
			continue
		await _still()
		after_game[game] = _without_floors_to_come(_counts(), "game %d" % game)
		print("after game %d: %s" % [game, after_game[game]])
		_check_designed_growth("game %d" % game)
		await press(big, "Next")
	check_common("ten games")
	eq(after_game.size(), BOARDS, "boards counted")
	for game: int in after_game:
		if game < 3:
			continue
		for key: String in after_game[2]:
			check(after_game[game][key] <= after_game[2][key], "game %d: %s %d, after game 2 %d" % [game, key,
				after_game[game][key], after_game[2][key]])


## The board before the last game has the floors to come over each house, by design one node, mesh and material each:
## they are checked here and left out of the level counts.
func _without_floors_to_come(counts: Dictionary, at: String) -> Dictionary:
	if party().games_played != party().length - 1:
		return counts
	var floors := town(big).find_children("Pale", "MeshInstance3D", true, false)
	eq(floors.size(), party().players.size(), at + ": floors to come, one over each house")
	for key: String in ["nodes", "meshes", "materials"]:
		counts[key] -= floors.size()
	return counts


## One game from its card to the board or the end.
func _play_one() -> bool:
	if not await to_phase(Party.Phase.GAME) or not await to_phase(Party.Phase.RESULTS):
		return false
	await press(big, "Next")
	await wait_for_town(big, party().players.size())
	pictures(MOMENT_SEEN_PICTURES)
	await go_on_after_moment(big)
	var moved_on := party().phase == Party.Phase.BOARD or party().phase == Party.Phase.END
	check(moved_on, "\"Go on\" leads to the board or the end, got phase %d" % party().phase)
	return moved_on


func _still() -> void:
	for i in STILL_FRAMES:
		tick(FRAME_MS)
		await tree.process_frame
	await settle()


## What is left out of the level counts, held to what the design allows.
func _check_designed_growth(at: String) -> void:
	var now := _walked()
	# Each phone's one lot; the big screen's houses have no reward objects and are in the level counts.
	eq(now.rewards.size(), phones.size(), at + ": lots with something standing")
	for player in party().players:
		check(town(big) != null and town(big).has_node("Built/Lot%d/House" % (player.seat - 1)),
			"%s: a house for seat %d" % [at, player.seat])
	for standing: int in now.rewards.values():
		check(standing <= REWARDS_SHOWN, "%s: %d rewards on a lot" % [at, standing])
	check(now.reward_meshes.size() <= REWARD_MESHES_MOST, "%s: %d reward meshes" % [at, now.reward_meshes.size()])
	eq(now.more_nodes, now.more_signs * NODES_A_MORE_SIGN, at + ": nodes of the +N signs")


func _walked() -> SceneCount:
	var out := SceneCount.new()
	out.take(tree.root)
	return out


func _counts() -> Dictionary:
	var now := _walked()
	return {
		"nodes": now.nodes,
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"meshes": now.meshes.size(),
		"materials": now.materials.size(),
		"textures": now.textures.size(),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
	}
