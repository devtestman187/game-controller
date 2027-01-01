## Ten games in a row through the real pages, a Long party and then Play again: at the board after each game, what
## stands on the big screen and both phones is at most what stood after the second game.
extends "res://tests/party_evening_case.gd"

const SceneCount := preload("res://tests/party_scene_count.gd")
const Limits := preload("res://scripts/limits.gd")

const GAMES := 10
## One driven race before the levels are taken, so that all a race ever makes is there, and one after it, so that what a
## driven race leaves behind is seen.
const DRIVEN: Array[int] = [1, 3]
## Game 7 ends the Long party: its page is the end, not the board.
const BOARDS := 9
## Frames given at a board for the town to be built and freed things to be gone.
const STILL_FRAMES := 120
const Finished := preload("res://scripts/shape/shape_finished_models.gd")
const HousePale := preload("res://scripts/house/house_pale.gd")

## The puzzles some player has had a floor for, in either party.
var _won: Dictionary[String, bool] = {}
## The puzzle models held when the levels were first taken.
var _held_first: Array[String] = []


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
		if not await _play_one(DRIVEN.has(game)):
			return
		if party().phase == Party.Phase.END:
			await press(big, "Again")
			continue
		await _still()
		after_game[game] = _without_held_models(_without_floors_to_come(_counts(), "game %d" % game), game)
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


## A house holds its statue's model for good once it has shown it, so that each puzzle's file is read once: the files
## held are left out of the level count. A new one must be of a puzzle somebody has a floor for, or the one the floors
## to come show.
func _without_held_models(counts: Dictionary, game: int) -> Dictionary:
	_won[HousePale.STATUE] = true
	for player in party().players:
		for entry in player.entries:
			_won[entry.puzzle] = true
	var held: Array[String] = []
	for file in DirAccess.get_files_at(Finished.FOLDER):
		var id := file.get_basename()
		if file.ends_with(".res") and ResourceLoader.has_cached(Finished.path_of(id)):
			held.append(id)
	if game == 1:
		_held_first = held
	for id in held:
		check(_held_first.has(id) or _won.has(id), "game %d: the model of %s is held, which nobody has won" % [game, id])
	counts["resources"] -= held.size()
	return counts


## The board before the last game has the floors to come over each house, by design one node, mesh and material each,
## and each house's flag is a piece put away under them, one mesh more: checked here and left out of the level counts.
func _without_floors_to_come(counts: Dictionary, at: String) -> Dictionary:
	if party().games_played != party().length - 1:
		return counts
	var flags := town(big).find_children("Flag", "MeshInstance3D", true, false).filter(
		func(flag: MeshInstance3D) -> bool: return flag.mesh != null and not flag.visible)
	eq(flags.size(), party().players.size(), at + ": each house's flag is put away")
	counts["meshes"] -= flags.size()
	var floors := town(big).find_children("Pale", "MeshInstance3D", true, false)
	eq(floors.size(), party().players.size(), at + ": floors to come, one over each house")
	for key: String in ["nodes", "meshes", "materials"]:
		counts[key] -= floors.size()
	return counts


## One game from its card to the board or the end, its race driven from the start to the line or ended by the rules.
func _play_one(driven: bool) -> bool:
	if not await to_phase(Party.Phase.GAME):
		return false
	if not driven:
		await finish_race(places_of(party().games_played + 1))
	if not await to_phase(Party.Phase.RESULTS):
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
	# No page stands reward objects any more: the houses, the big screen's and each phone's, are in the level counts.
	eq(now.rewards.size(), 0, at + ": lots with something standing")
	for phone in phones:
		check(joining(phone).phone.pages.lot.view.has_node("Built/Lot0/House"), at + ": a house on a phone")
	for player in party().players:
		check(town(big) != null and town(big).has_node("Built/Lot%d/House" % (player.seat - 1)),
			"%s: a house for seat %d" % [at, player.seat])
	eq([now.reward_meshes.size(), now.more_signs], [0, 0], at + ": no reward meshes and no +N signs")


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
