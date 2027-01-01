## What is the same for every race is made once: the second race's picture makes no mesh of the whale, the cars, the
## shapes round the drivers or the dirt, and shows the very meshes of the first.
extends "res://tests/case.gd"

const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const Shapes := preload("res://scripts/race/race_whale_mesh.gd")
const Models := preload("res://scripts/models.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")

## The whale body's corners, normals and colors as the code at 398ddb30b made them, as MD5 of each array's bytes:
## the recording of the picture as it was, for the body cut into pieces.
const BODY_MD5: Array[String] = ["100d4818679df663d80985c44ba749f4", "ad75ed3e3cb4d13f726ec6dd867ae73d",
	"6b0d7f1dc192649d03d1dc76993ec9ca"]
## The body's pieces: each under 1.5 ms on the PC by the measured 11 ms of the whole.
const LEAST_PIECES := 8


func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	var players: Array[RacePlayer] = [RacePlayer.new("s0", 0), RacePlayer.new("s1", 1)]
	return RaceSession.new(options, 1, players)


# Every mesh the view's picture shows, by the node's path, but the drivers', which DriverMesh keeps.
func _meshes(view: View) -> Dictionary:
	var out := {}
	for node: Node in view.find_children("*", "Node3D", true, false):
		if node.name == &"Driver":
			continue
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is MultiMeshInstance3D:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
		if mesh != null:
			out[str(view.get_path_to(node))] = mesh
	return out


# The nodes this piece is about, by their name in the picture.
func _named(meshes: Dictionary, wanted: String) -> Mesh:
	for path: String in meshes:
		if path.ends_with(wanted):
			return meshes[path]
	check(false, "no node ends in " + wanted)
	return null


func test_a_second_race_makes_no_mesh_and_shows_the_same() -> void:
	Kept.forget()
	var first := View.new()
	await mount(first, Vector2i(1920, 1080))
	first.show_session(_session())
	var before := _meshes(first)
	check(Kept.builds > 0, "the first race makes them")
	Kept.builds = 0
	var second := View.new()
	await mount(second, Vector2i(1920, 1080))
	second.show_session(_session())
	eq(Kept.builds, 0, "meshes made for the second race")
	var after := _meshes(second)
	for name: String in ["Fountain/Pool", "Fountain/Whale/Body", "Fountain/Whale/Key", "Fountain/Drops",
			"Fountain/Rings", "Fountain/PoolBushes", "Wheels", "Keys", "s0", "s1", "Arrows", "Stars", "Puffs", "Clods",
			"Dust", "WheelMarks", "Leaves", "Shadows", "Discs"]:
		# Two computer cars fill the race up: their names are the seats left, so only the players' are asked.
		if name == "Shadows" and not before.keys().any(func(p: String) -> bool: return p.ends_with(name)):
			continue
		check(_named(before, name) == _named(after, name), "the same mesh: " + name)


func test_another_color_set_makes_the_cars_anew() -> void:
	Kept.forget()
	var view := View.new()
	await mount(view, Vector2i(1920, 1080))
	view.show_session(_session())
	Kept.builds = 0
	PlayerColors.use(1)
	view.show_session(_session())
	# Two players' bodies; the computer cars of this race take the next colors, two more.
	check(Kept.builds > 0 and Kept.builds <= 4, "bodies of the new set only: %d" % Kept.builds)
	PlayerColors.use(0)


func test_the_store_stays_under_its_bytes() -> void:
	Kept.forget()
	var view := View.new()
	await mount(view, Vector2i(1920, 1080))
	view.show_session(_session())
	check(Kept.held() > 0 and Kept.held() <= Kept.MOST_BYTES, "%d bytes held" % Kept.held())


# Every vehicle in every color, as people trying looks would fill the store: 64 bodies of the set.
func _try_every_look() -> void:
	for animal: String in PlayerLook.ANIMALS:
		for color in 8:
			Meshes.body_mesh(animal, PlayerColors.of(color))


func test_a_race_s_bodies_stay_kept_while_it_is_planned_and_runs() -> void:
	Kept.forget()
	var view := View.new()
	await mount(view, Vector2i(1920, 1080))
	for race in 10:
		# Three color sets, so that the store is filled past its limit and has to drop bodies.
		PlayerColors.use(race % 3)
		_try_every_look()
		var players: Array[RacePlayer] = []
		for i in 4:
			var animal: String = PlayerLook.ANIMALS[(race * 3 + i) % 8]
			players.append(RacePlayer.new("s%d" % i, (race + i) % 8, "", animal))
		var options := Options.new()
		options.track_id = "loop_b"
		var session := RaceSession.new(options, 1, players)
		view.plan(session)
		while view.left() > 0:
			view.step()
		view.show_session(session)
		view.update()
		for i in 4:
			var mesh := (view.cars["s%d" % i] as MeshInstance3D).mesh
			var ink := PlayerColors.of(players[i].color)
			check(Kept.has([&"vehicle", players[i].animal, ink]),
				"race %d: the %s's body was dropped" % [race, players[i].animal])
			check(Meshes.body_mesh(players[i].animal, ink) == mesh, "race %d: car %d has another body" % [race, i])
		check(Kept.held() <= Kept.MOST_BYTES, "race %d: %d bytes held" % [race, Kept.held()])
	PlayerColors.use(0)


func test_the_whale_s_body_in_pieces_is_the_body_as_it_was() -> void:
	var m := Models.Mesher.new()
	var pieces := Shapes.body_pieces(m)
	check(pieces.size() >= LEAST_PIECES, "%d pieces" % pieces.size())
	for piece in pieces:
		piece.call()
	var arrays := m.mesh(null).surface_get_arrays(0)
	var got: Array[String] = []
	for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		var hasher := HashingContext.new()
		hasher.start(HashingContext.HASH_MD5)
		hasher.update(var_to_bytes(arrays[what]))
		got.append(hasher.finish().hex_encode())
	eq(got, BODY_MD5, "the body's corners, normals and colors")
