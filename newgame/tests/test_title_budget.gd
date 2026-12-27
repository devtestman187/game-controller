## The title's world is light enough for the TV: few draws and triangles without the cars, no step that stops a
## picture, and a small part of the game's code to read before it can stand.
extends "res://tests/title_case.gd"

## Without the cars (the brief's share of the whole picture).
const MOST_DRAWS := 30
## 18919 measured with a lion angel in a party hat as the own toy (17993 with no own toy), up to the next 250.
const MOST_TRIANGLES := 19000
const MOST_STEP_MS := 8.0
## Of the world's preloaded scripts, in bytes: 309 KB measured. The toys' and drivers' heads are read on a thread
## (title_ahead.gd) and are not among them.
const MOST_GRAPH_BYTES := 320 * 1024
## What only the toys, the drivers or a cup car's head need: read by name, on a thread or when first used.
const LATER := "res://scripts/toys/(doll_head|small_head|heads|head_mesh|faces)\\.gd"
## The show's acts, the calm street and its two small things.
const TIMES: Array[float] = [0.0, 1.0, 3.5, 6.0, 6.7, 7.5, 9.0, 21.0, 33.5]
const WORLD := "res://scripts/title/title_world.gd"
const KeptState := preload("res://tests/kept_state.gd")


func test_every_act_is_light_enough() -> void:
	var counts := await _counts(null)
	for i in TIMES.size():
		var draws := counts[i].x
		var triangles := counts[i].y
		check(draws > 5 and draws <= MOST_DRAWS, "at %.1f s: %d draws" % [TIMES[i], draws])
		check(triangles > 2000 and triangles <= MOST_TRIANGLES, "at %.1f s: %d triangles" % [TIMES[i], triangles])
		if TIMES[i] == 7.5:
			print("TITLE_BUDGET draws=%d triangles=%d" % [draws, triangles])


## On a phone one toy wears its player's saved look: each animal in the heaviest dress, an angel with a party hat.
func test_a_players_own_toy_of_any_animal_is_light_enough() -> void:
	var plain := _most(await _counts(null))
	var largest := Vector2i.ZERO
	var heaviest := ""
	for animal in PlayerLook.ANIMALS:
		var own := PlayerLook.new(0, "party", animal, "angel")
		check(own.is_pickable(), "%s: not a look a player can have" % animal)
		var most := _most(await _counts(own))
		check(most.y > plain.y, "%s: not worn: %d triangles, %d with none" % [animal, most.y, plain.y])
		check(most.x <= MOST_DRAWS, "%s: %d draws" % [animal, most.x])
		if most.y > largest.y:
			largest = most
			heaviest = animal
	print("TITLE_BUDGET_OWN animal=%s draws=%d triangles=%d plain=%d" % [heaviest, largest.x, largest.y, plain.y])
	check(largest.y <= MOST_TRIANGLES, "%s: %d triangles" % [heaviest, largest.y])


# Draws (x) and triangles (y) without the cars, at each of TIMES, of a show with this own toy.
func _counts(own: PlayerLook) -> Array[Vector2i]:
	var world := await built(SCREENS[0], true, own)
	var out: Array[Vector2i] = []
	var last := 0.0
	for time in TIMES:
		world.advance(time - last)
		last = time
		out.append(_counted(world))
	unmount()
	return out


func _counted(world: TitleWorld) -> Vector2i:
	var out := Vector2i.ZERO
	for node in world.find_children("*", "GeometryInstance3D", true, false):
		var one := node as GeometryInstance3D
		if not one.is_visible_in_tree() or world.find_child("Cars", true, false).is_ancestor_of(one):
			continue
		var times := 1
		var mesh: Mesh = null
		if one is MeshInstance3D:
			mesh = (one as MeshInstance3D).mesh
		elif one is MultiMeshInstance3D:
			mesh = (one as MultiMeshInstance3D).multimesh.mesh
			times = (one as MultiMeshInstance3D).multimesh.instance_count
		if mesh == null:
			continue
		out.x += mesh.get_surface_count()
		for surface in mesh.get_surface_count():
			out.y += _triangles(mesh as ArrayMesh, surface) * times
	return out


func _most(counts: Array[Vector2i]) -> Vector2i:
	var out := Vector2i.ZERO
	for each in counts:
		out = out.max(each)
	return out


func test_no_step_stops_a_picture() -> void:
	var kinds: Array[String] = []
	var code_ms: Array[float] = []
	var best := await smallest(_world_ms.bind(KeptState.new(), kinds, code_ms), MOST_STEP_MS)
	check(best.size() > 10, "%d steps" % best.size())
	var slow: Array[String] = []
	var longest := 0.0
	var all := 0.0
	for i in best.size():
		longest = maxf(longest, best[i])
		all += best[i]
		if best[i] > MOST_STEP_MS:
			slow.append("%s %.1f ms" % [kinds[i], best[i]])
	print("TITLE_STEPS n=%d longest=%.1f ms all=%.0f ms" % [best.size(), longest, all])
	check(slow.is_empty(), "steps over %.0f ms: %s" % [MOST_STEP_MS, slow])


# One go: a new world built from the stores as they were, each step's time in ms. The code is read once in a run, so
# that step counts as it did the first time (`code_ms`).
func _world_ms(stores: KeptState, kinds: Array[String], code_ms: Array[float]) -> Array[float]:
	stores.restore()
	kinds.clear()
	var world := TitleWorld.new()
	await mount(world, SCREENS[0])
	var took: Array[float] = []
	for step in world.steps():
		# As the title's front does.
		while not step.can_run():
			await tree.process_frame
		var from := Time.get_ticks_usec()
		step.run.call()
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		if step.kind == "title_code":
			if code_ms.is_empty():
				code_ms.append(ms)
			ms = code_ms[0]
		took.append(ms)
		kinds.append(step.kind)
	unmount()
	return took


func test_little_of_the_games_code_is_read_for_it() -> void:
	var chains := _graph()
	var bytes := 0
	var wrong: Array[String] = []
	for path: String in chains:
		bytes += FileAccess.get_file_as_bytes(path).size()
		var screen := path.begins_with("res://scripts/party/screens/") and not path.ends_with("player_heads.gd")
		if screen or path.begins_with("res://scripts/rally/") or path.ends_with("race_world.gd") \
				or path.ends_with("shape_scene.gd") or RegEx.create_from_string(LATER).search(path) != null:
			wrong.append(chains[path])
	print("TITLE_GRAPH scripts=%d bytes=%d" % [chains.size(), bytes])
	check(wrong.is_empty(), "read but not wanted: %s" % "\n".join(wrong))
	check(chains.size() > 10 and bytes <= MOST_GRAPH_BYTES,
		"%d scripts, %d bytes:\n%s" % [chains.size(), bytes, "\n".join(chains.values())])


# Every script the world preloads or extends, each with the chain that leads to it.
func _graph() -> Dictionary[String, String]:
	var find := RegEx.create_from_string("(?m)(?:preload\\(|^extends )\"(res://[^\"]+\\.gd)\"")
	var out: Dictionary[String, String] = {WORLD: WORLD.get_file()}
	var waiting: Array[String] = [WORLD]
	while not waiting.is_empty():
		var path: String = waiting.pop_front()
		for found in find.search_all(FileAccess.get_file_as_string(path)):
			var next := found.get_string(1)
			if not out.has(next):
				out[next] = "%s > %s" % [out[path], next.get_file()]
				waiting.append(next)
	return out


func _triangles(mesh: ArrayMesh, surface: int) -> int:
	var indices := mesh.surface_get_array_index_len(surface)
	return (indices if indices > 0 else mesh.surface_get_array_len(surface)) / 3
