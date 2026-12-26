## The toy in a lone player's Shape Race is the player's own: their color and hat, on the board and in the ending.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")

const SCREEN := Vector2i(956, 440)
## Purple is the third color of a set; the tuft is not its own hat.
const PURPLE := 2
const TUFT := "tuft"
const FRAME_MS := 100
## 3 s of card at 0.1 s a picture, with room.
const MOST_PICTURES := 100


func _scene(look: PlayerLook = null) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = true
	scene.tv = false
	scene.player_look = look
	await mount(scene, SCREEN)
	scene.set_process(false)
	scene.start(Loader.new().load_puzzle("windmill"))
	return scene


## A toy's body is one mesh per color, animal and hat, so wearing it says all of them.
func _wears(scene: Scene, look: PlayerLook, what: String) -> void:
	check(scene.marks.toy.body.mesh == ToyMeshes.body(look, look.animal, look.face, false), what)


func test_the_shape_scene_by_itself_wears_the_kept_look() -> void:
	eq(JoinParty.new().wish(PURPLE, TUFT, Callable()), OK, "kept")
	var scene: Scene = await _scene()
	_wears(scene, PlayerLook.new(PURPLE, TUFT), "purple with the tuft")


func test_with_nothing_kept_it_wears_the_first_color_and_its_hat() -> void:
	var scene: Scene = await _scene()
	_wears(scene, PlayerLook.new(0), "the blue bear")


func test_a_look_given_to_the_scene_goes_over_the_kept_one() -> void:
	eq(JoinParty.new().wish(5, "bow", Callable()), OK, "kept")
	var scene: Scene = await _scene(PlayerLook.new(PURPLE, TUFT))
	_wears(scene, PlayerLook.new(PURPLE, TUFT), "the given one")


func test_a_new_round_keeps_the_own_toy() -> void:
	var scene: Scene = await _scene(PlayerLook.new(PURPLE, TUFT))
	scene.start(Loader.new().load_puzzle("house"))
	_wears(scene, PlayerLook.new(PURPLE, TUFT), "on the next board")


func test_the_ending_has_the_players_color() -> void:
	var scene: Scene = await _scene(PlayerLook.new(PURPLE, TUFT))
	for lie in scene.game.board.lies:
		lie.state = Lie.State.LOCKED
	for i in 2:
		scene._process(0.05)
	eq(scene.flow.screen, Flow.Screen.ENDING, "the ending")
	eq(scene.finale.done.color, PlayerColors.of(PURPLE), "purple")


func _press(on: Node, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null, "a button " + node_name)
	if button != null:
		past_fresh(button)
		button.pressed.emit()
	await settle()


## Picking purple and the tuft, then on through the lobby and setup into a party's Shape Race alone.
func test_the_picked_toy_is_the_one_in_a_partys_round() -> void:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = Rect2(Vector2.ZERO, SCREEN)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	page.race_file = FakeRaceFile.new()
	await mount(page, SCREEN)
	await _press(page.title, "Play")
	await _press(page, "TabColor")
	await _press(page, "Color%d" % PURPLE)
	await _press(page, "TabHat")
	await _press(page, "Hat4")
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	page.host.set_process(false)
	await _press(page.setup, "Start")
	var kinds: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	page.host.party_host.party.kinds = kinds
	past_goal(page.host.party_host.party)
	for i in MOST_PICTURES:
		if page.shape != null:
			break
		page.host.picture(FRAME_MS)
		await tree.process_frame
	var scene := page.shape
	check(scene != null, "the Shape Race")
	# The player joined as the first color, a bear: picking a color and a hat keeps the animal.
	if scene != null:
		_wears(scene, PlayerLook.new(PURPLE, TUFT, "bear"), "a purple bear with the tuft")
