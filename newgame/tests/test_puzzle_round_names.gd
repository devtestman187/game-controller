## Which puzzle a round takes when the picked file cannot be read, what the reward then names, and that "Again" plays
## the same one.
extends "res://tests/party_host_case.gd"

const PartyAlone := preload("res://scripts/party/party_alone.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const ShapeGate := preload("res://scripts/party/screens/shape_gate.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FILES := "res://tests/shape_files/"


## A host whose pick has no file.
class PicksGone extends "res://scripts/party/screens/alone_host.gd":
	func next_puzzle() -> String:
		last_puzzle = "gone"
		return last_puzzle


## The library lists rocket (no file), windmill and house (both good): after rocket comes windmill.
func test_an_unreadable_library_puzzle_gives_the_next_of_the_library() -> void:
	var folder := run_path("round_library") + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	_write(folder + Loader.INDEX_FILE, JSON.stringify({"puzzles": ["rocket", "windmill", "house"]}))
	for id: String in ["house", "windmill"]:
		_write(folder + id + ".json", FileAccess.get_file_as_string("res://data/shape/%s.json" % id))
	var loader := Loader.new()
	loader.data_dir = folder
	var puzzle := loader.load_next("rocket")
	eq("" if puzzle == null else puzzle.id, "windmill", "the puzzle taken")


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## "gone" is no puzzle of the library, so the game's first, house, is played: the statue is of the house.
func test_the_reward_names_the_puzzle_really_played() -> void:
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
	var host := PicksGone.new()
	host.party_host = alone
	var shell := Control.new()
	await mount(shell, Vector2i(844, 390))
	var gate := ShapeGate.new(shell)
	gate.follow(host, Graphics.new(FakeGraphicsFile.new("")), true, Rect2(0, 0, 844, 390))
	check(gate.scene != null, "the Shape Race is on the screen")
	if gate.scene != null:
		eq(gate.scene.game.board.puzzle.id, "house", "the puzzle on the board")
		host.shape_done(true)
		var rewards := alone.party.player(PartyAlone.SEAT).rewards
		eq(rewards.map(func(reward: Reward) -> String: return reward.text()), ["statue:house"], "the statue")
		gate.close()
	host.free()
	tree.root.remove_child(alone)
	alone.free()


func test_again_plays_the_same_puzzle_of_the_library() -> void:
	var shape: ShapeScene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(shape, Vector2i(1280, 800))
	shape.set_process(false)
	shape.pick("rocket")
	eq(shape.game.board.puzzle.id, "rocket", "picked")
	shape.ending.again_pressed.emit()
	eq(shape.game.board.puzzle.id, "rocket", "after Again")
