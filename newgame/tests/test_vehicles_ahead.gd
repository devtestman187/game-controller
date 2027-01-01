## The vehicles' bodies are made before they are needed, a short piece a picture, and the one material of their lit
## parts is drawn before a race.
extends "res://tests/case.gd"

const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const RaceLoading := preload("res://scripts/race/race_loading.gd")
const FirstDraw := preload("res://scripts/race/race_dirt_first_draw.gd")
const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const World := preload("res://scripts/race/race_world.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Player := preload("res://scripts/party/party_player.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

const SIZE := Vector2i(1920, 1080)
## Somebody who joins is looked at this long before anything is made (race_ahead.gd).
const HOLD_MS := 1500

var _now_ms := 0


func _jet_material(color: int) -> Material:
	return Meshes.body_mesh("dino", PlayerColors.of(color)).surface_get_material(0)


func test_a_body_is_made_in_two_pieces_and_none_once_kept() -> void:
	Kept.forget()
	var ink := PlayerColors.of(0)
	var pieces := Meshes.body_pieces("dino", ink)
	eq(pieces.size(), 2, "pieces of a body: its shapes, then its mesh")
	if pieces.size() != 2:
		return
	pieces[0].call()
	eq(Kept.builds, 0, "meshes after the shapes")
	pieces[1].call()
	eq(Kept.builds, 1, "meshes after the second piece")
	Meshes.body_mesh("dino", ink)
	eq(Kept.builds, 1, "the race takes the mesh the pieces made")
	eq(Meshes.body_pieces("dino", ink).size(), 0, "pieces of a body that is kept")


func test_all_lit_bodies_wear_one_material() -> void:
	Kept.forget()
	var first := _jet_material(0)
	check(first == _jet_material(1), "two jets have two materials")
	Kept.forget()
	check(first == _jet_material(0), "a jet made anew has a new material")


func test_the_loading_screen_draws_the_lit_material() -> void:
	var worn: Array[Material] = []
	for entry in RaceLoading.entries():
		var piece: Node3D = entry.make.call()
		var drawn := piece as MeshInstance3D
		if drawn != null and drawn.mesh != null:
			worn.append(drawn.mesh.surface_get_material(0))
		piece.free()
	check(worn.has(_jet_material(0)), "the jet's material is on the loading screen's list")


func test_a_planned_race_draws_the_lit_material() -> void:
	var first := FirstDraw.new()
	await mount(first, SIZE)
	var steps := first.steps()
	# The last step frees the node.
	for i in steps.size() - 1:
		steps[i].call()
	var shown := false
	for node: Node in first.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		if drawn.is_visible_in_tree() and drawn.mesh != null:
			shown = shown or drawn.mesh.surface_get_material(0) == _jet_material(0)
	check(shown, "the jet's material is shown by the planned race's first draw")


func _players() -> Array[Player]:
	var out: Array[Player] = []
	var animals: Array[String] = ["dino", "lion"]
	for i in animals.size():
		var player := Player.new()
		player.number = i + 1
		player.seat = i + 1
		player.look.color = 4 + i
		player.look.animal = animals[i]
		out.append(player)
	return out


func _finish(ahead: RaceAhead) -> void:
	_now_ms += HOLD_MS
	while ahead.left() > 0:
		ahead.step()


func _ahead(for_one: bool, players: Array[Player]) -> RaceAhead:
	var out := RaceAhead.new(false, for_one, players)
	out.clock = func() -> int: return _now_ms
	return out


func _racers(players: Array[Player]) -> Array[RacePlayer]:
	var out: Array[RacePlayer] = []
	for i in players.size():
		var look := players[i].look
		out.append(RacePlayer.new("p%d" % i, look.color, look.hat, look.animal, look.face))
	return out


func _session(racers: Array[RacePlayer]) -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	return RaceSession.new(options, 1, racers)


# The bodies the race shows, by car, were all there before its picture was made.
func _made_ahead(cars: Dictionary[String, Node3D], before: Array[int], count: int, what: String) -> void:
	eq(cars.size(), count, what + ": cars")
	for id: String in cars:
		var mesh := (cars[id] as MeshInstance3D).mesh
		check(before.has(mesh.get_instance_id()), "%s: %s's body was made on the picture" % [what, id])


# Every body that is kept, of the eight colors and animals: taken from the store without making any. The store's key
# of a body is vehicle_meshes.gd's.
func _kept_bodies() -> Array[int]:
	var out: Array[int] = []
	for animal: String in ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]:
		for color in 8:
			var ink := PlayerColors.of(color)
			if Kept.has([&"vehicle", animal, ink]):
				out.append(Meshes.body_mesh(animal, ink).get_instance_id())
	return out


func test_the_card_for_one_makes_the_race_s_bodies_ahead() -> void:
	Kept.forget()
	var players := _players().slice(0, 1)
	_finish(_ahead(true, players))
	var before := _kept_bodies()
	var world := World.new(1.0, "p0", _racers(players))
	await mount(world, SIZE)
	_made_ahead(world.cars, before, 4, "the race for one")


func test_the_party_s_card_makes_the_race_s_bodies_ahead() -> void:
	Kept.forget()
	var players := _players()
	_finish(_ahead(false, players))
	var before := _kept_bodies()
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(_session(_racers(players)))
	_made_ahead(view.cars, before, 2, "the party's race")
