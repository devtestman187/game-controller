## The list of what the loading screen draws ahead: whatever the town, the end and a phone's house draw is on it, so
## that a new effect nobody adds fails here. A material is told by what gives it a shader of its own.
extends "res://tests/case.gd"

const Effects := preload("res://scripts/effects_ahead.gd")
const Entry := preload("res://scripts/effect_entry.gd")
const HouseTown := preload("res://scripts/house/house_town.gd")
const HouseEndShow := preload("res://scripts/house/house_end_show.gd")
const HouseEnd := preload("res://scripts/house/house_end.gd")
const HouseLast := preload("res://scripts/house/house_last.gd")
const PhoneHouse := preload("res://scripts/party/screens/phone_house.gd")
const Party := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const KeptState := preload("res://tests/kept_state.gd")

const SCREEN := Vector2i(1920, 1080)
## A piece of a picture's time on this PC.
const STEP_MOST_MS := 8.0


func test_whatever_the_town_draws_is_on_the_list() -> void:
	var drawn := await _town_draws()
	var listed := await _listed()
	check(drawn.size() >= 8, "the scenes drew their effects: %s" % [drawn.keys()])
	for kind: String in drawn:
		check(listed.has(kind), "drawn by %s but not on the list: %s" % [drawn[kind], kind])


# Every shader the game has: one that nothing lists is made at its first draw, in the middle of a game.
func test_every_shader_of_the_game_is_on_the_list() -> void:
	var listed := await _listed()
	var shaders := _shader_files("res://scripts")
	# The town's paint, pale floors and dusk, the fireworks, the carved toys and the cars' discs.
	check(shaders.size() >= 6, "shaders found: %s" % [shaders])
	for path in shaders:
		check(listed.keys().any(func(kind: String) -> bool: return kind.begins_with(path)), "not listed: " + path)


# The cars' discs are drawn as instances, which have a shader of their own.
func test_the_cars_discs_are_drawn_as_instances() -> void:
	var listed := await _listed()
	check(listed.has("res://scripts/race/race_disc.gdshader instanced"), "discs listed as %s" % [listed.keys()])


func _shader_files(folder: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gdshader"):
			out.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		out.append_array(_shader_files(folder.path_join(sub)))
	return out


func test_no_entry_takes_a_picture_s_time_and_each_draws_something() -> void:
	var entries := Effects.entries()
	check(entries.size() >= 8, "entries: %d" % entries.size())
	var empty: Dictionary[String, bool] = {}
	var best := await smallest(_entry_ms.bind(entries, KeptState.new(), empty), STEP_MOST_MS)
	for i in entries.size():
		check(best[i] < STEP_MOST_MS, "%s took %.1f ms" % [entries[i].name, best[i]])
		check(not empty.has(entries[i].name), entries[i].name + " draws nothing")


# One go: each entry's piece made, its time in ms; `empty` gets the names of those that drew nothing.
func _entry_ms(entries: Array[Entry], stores: KeptState, empty: Dictionary[String, bool]) -> Array[float]:
	stores.restore()
	var took: Array[float] = []
	for entry in entries:
		var from := Time.get_ticks_usec()
		var piece: Node3D = entry.make.call()
		took.append((Time.get_ticks_usec() - from) / 1000.0)
		if piece == null or _draws(piece).is_empty():
			empty[entry.name] = true
		if piece != null:
			piece.free()
	return took


func test_the_materials_drawn_are_held_so_that_their_shaders_stay() -> void:
	Effects.kept.clear()
	for entry in Effects.entries():
		var piece: Node3D = entry.make.call()
		Effects.keep(piece)
		Effects.keep(piece)
		piece.free()
	check(not Effects.kept.has(null), "a surface with no material leaves nothing")
	for material in Effects.kept:
		eq(Effects.kept.count(material), 1, "held once, however often it is drawn")
	var held: Dictionary[String, bool] = {}
	for material in Effects.kept:
		held[_kind_of(material)] = true
	for kind: String in await _listed():
		check(held.has(kind.trim_suffix(" instanced")), "not held: " + kind)


func _listed() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for entry in Effects.entries():
		var piece: Node3D = entry.make.call()
		out.merge(_draws(piece))
		if piece != null:
			piece.free()
	return out


# Every material under `root`, seen or not, as kind to the node that wears it.
func _draws(root: Node) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if root == null:
		return out
	var all := root.find_children("*", "GeometryInstance3D", true, false)
	if root is GeometryInstance3D:
		all.append(root)
	for found: Node in all:
		var many := found as MultiMeshInstance3D
		var mesh: Mesh = null
		if many != null:
			mesh = many.multimesh.mesh
		elif found is MeshInstance3D:
			mesh = (found as MeshInstance3D).mesh
		if mesh == null:
			continue
		var over := (found as GeometryInstance3D).material_override
		var materials: Array[Material] = []
		if over != null:
			materials.append(over)
		else:
			for i in mesh.get_surface_count():
				var own := (found as MeshInstance3D).get_active_material(i) if many == null \
					else mesh.surface_get_material(i)
				materials.append(own)
		for material in materials:
			var kind := _kind_of(material) + (" instanced" if many != null else "")
			out[kind] = str(found.name)
	return out


func _kind_of(material: Material) -> String:
	if material is ShaderMaterial:
		return (material as ShaderMaterial).shader.resource_path
	var m := material as StandardMaterial3D
	if m == null:
		return "no material"
	return "standard shading=%d transparency=%d blend=%d vertex=%s srgb=%s specular=%d cull=%d depth=%d" % [
		m.shading_mode, m.transparency, m.blend_mode, m.vertex_color_use_as_albedo, m.vertex_color_is_srgb,
		m.specular_mode, m.cull_mode, m.depth_draw_mode]


# The lobby with a free place and the crown, the goal's line, the board's golden floors, the end with its crowns and
# fireworks and a gray toy, and a champion's house on a phone.
func _town_draws() -> Dictionary[String, String]:
	var town := HouseTown.new()
	await mount(town, SCREEN)
	var lobby: Array[ViewLot] = [_lot(0, 1), _lot(1, 1)]
	lobby[1].free = true
	for lot in lobby:
		lot.unplayed = true
		lot.crown_at = 12.0
	town.show_crown(true)
	town.show_town(lobby, 0, 0)
	var out := _draws(town)
	var lots: Array[ViewLot] = [_lot(0, 3), _lot(1, 3)]
	lots[0].champion = true
	lots[1].here = false
	for lot in lots:
		lot.pale = HouseLast.FLOORS
		lot.pale_golden = true
	town.show_crown(false)
	town.show_town(lots, 0, 0)
	town.show_pale(HouseLast.FLOORS, 1.0)
	var show := HouseEndShow.new()
	town.add_child(show)
	show.setup(town, lots, [0, 1] as Array[int])
	for i in 40:
		show.play(HouseEnd.SITS_S + i * 0.05)
	out.merge(_draws(town))
	var phone := PhoneHouse.new()
	await mount(phone, SCREEN)
	for step in phone.steps(lots[0]):
		step.run.call()
	out.merge(_draws(phone))
	return out


static func _lot(seat: int, floors: int) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat + 1
	lot.name = "Player %d" % (seat + 1)
	lot.look = PlayerLook.of_color(seat)
	for i in floors:
		lot.entries.append(Party.of("", 3))
	return lot
