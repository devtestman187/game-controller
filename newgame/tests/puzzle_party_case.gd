## A whole Shape Race of "Play here" for a named puzzle of the library: the real pages from the title, the host's own
## pick, the round solved by the scripted player, its ending and card, and the reward it leaves.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Puzzles := preload("res://scripts/party/party_puzzles.gd")
const Graphics := preload("res://scripts/graphics.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const ShapePlayer := preload("res://tests/shape_player.gd")

## The library as data/shape/index.json lists it, written out here so that a lost or added puzzle shows.
const LIBRARY: Array[String] = ["house", "rocket", "tree", "sun", "fish", "snowman", "boat", "car", "robot",
	"train", "castle", "butterfly", "dragon", "windmill", "lighthouse", "dinosaur", "tractor", "tower"]
const SIZE := Vector2i(844, 390)
const FRAME_MS := 100
## Far more than a card, a count, a finale or an end card take.
const MOST := 600
## Seeds tried for the one that makes the host pick the wanted puzzle; 18 puzzles come up far sooner.
const SEEDS := 2000

var page: Page


## One round of each puzzle from `from` to before `to` in the library's order.
func _rounds(from: int, to: int) -> void:
	var played := 0
	for i in range(from, to):
		if await _round(LIBRARY[i]):
			played += 1
		unmount()
	eq(played, to - from, "rounds played to their end")


func _seed_for(id: String) -> int:
	var rng := RandomNumberGenerator.new()
	for seed_value in SEEDS:
		rng.seed = seed_value
		if Puzzles.pick("mixed", "", rng) == id:
			return seed_value
	return -1


func _press(on: Control, node_name: String) -> void:
	var button: Button = null if on == null else on.find_child(node_name, true, false) as Button
	check(button != null, "a button " + node_name)
	if button != null:
		past_fresh(button)
		button.pressed.emit()
	await settle()


## From the title into the Shape Race, the host's generator set so that it picks `id`. Null when it never came.
func _to_shape(id: String) -> ShapeScene:
	var seed_value := _seed_for(id)
	check(seed_value >= 0, id + ": the host can pick it")
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = Rect2(Vector2.ZERO, SIZE)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	page.race_file = FakeRaceFile.new()
	await mount(page, SIZE)
	await _press(page.title, "Play")
	await _press(page, "Done")
	page.host.set_process(false)
	await _press(page.lobby, "Start")
	await _press(page.setup, "Start")
	past_goal(page.host.party_host.party)
	var games: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	page.host.party_host.party.kinds = games
	for i in MOST:
		page.host.rng.seed = seed_value
		page.host.picture(FRAME_MS)
		if page.host.party_host.party.phase != Party.Phase.CARD:
			break
	await settle()
	var held: Variant = page.get("shape")
	check(held is ShapeScene, id + ": the Shape Race is on the screen")
	if not held is ShapeScene:
		return null
	var shape: ShapeScene = held
	shape.set_process(false)
	return shape


## True when the round was solved and its reward given.
func _round(id: String) -> bool:
	var shape := await _to_shape(id)
	if shape == null:
		return false
	eq(shape.game.board.puzzle.id, id, "the puzzle on the board")
	var player := ShapePlayer.new(shape)
	for i in MOST:
		if shape.flow.screen == Flow.Screen.PLAY:
			break
		player.wait(1)
	# The model is read on a thread; a solver this fast could beat it, which no child does.
	for i in MOST:
		if shape.celebration.job.ready_data() != null:
			break
		OS.delay_msec(5)
	player.finish()
	eq(shape.game.phase, Round.Phase.FINISHED, id + ": solved")
	if shape.game.phase != Round.Phase.FINISHED:
		return false
	var data := shape.celebration.job.ready_data()
	eq("" if data == null else data.resource_path, "res://data/shape/models/%s.res" % id, "the model read")
	var reveal := shape.celebration.reveal
	check(reveal != null and reveal.model != null, id + ": the finished model is shown")
	var party: Party = page.host.party_host.party
	for i in MOST:
		if party.phase != Party.Phase.GAME:
			break
		player.wait(1)
	var rewards := party.player(PartyAlone.SEAT).rewards
	var texts := rewards.map(func(reward: Reward) -> String: return reward.text())
	eq(texts, ["statue:" + id], "the reward")
	return texts == ["statue:" + id]
