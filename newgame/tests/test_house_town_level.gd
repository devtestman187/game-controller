## The town stays level as a party goes on: a saved party of eight full houses stands whole, the town of the last step
## stays until the new one stands, ten games leave no more behind than one, and no step stops the picture.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const House := preload("res://scripts/house/house.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Step := preload("res://scripts/town/town_step.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const TownCrown := preload("res://scripts/town/town_crown.gd")
const TownCup := preload("res://scripts/town/town_cup.gd")
const TownFit := preload("res://scripts/town/town_fit.gd")
const TownReward := preload("res://scripts/town/town_reward.gd")
const TownToy := preload("res://scripts/town/town_toy.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Head := preload("res://scripts/toys/head_picture.gd")
const DollHead := preload("res://scripts/toys/doll_head.gd")
const KeptFew := preload("res://scripts/kept_few.gd")

const SCREEN := Vector2i(1920, 1080)
const HOUSES := 8
## The longest a step may take on the PC, in ms (plan: a TV is several times slower and a picture has 33).
const STEP_MOST_MS := 8.0
const NEAR := 0.01
## Eight games of a saved party: Rally's three cups, then statues.
const EIGHT: Array[String] = ["-3", "-2", "-1", "castle3", "windmill2", "dragon1", "rocket3", "tree3"]
## Heights by hand. Foundation and roof are 1.846, a part 0.656; 3 stars are 5 parts, 2 are 4, 1 is 3.
## EIGHT is 5+4+3+5+4+3+5+5 = 34 parts: 1.846 + 22.304.
const HIGH_EIGHT := 24.15
## One more game of 1 star: 37 parts, 1.846 + 24.272.
const HIGH_NINE := 26.118


func test_a_saved_party_of_eight_full_houses_stands() -> void:
	var town := await _town(_lots(EIGHT))
	for i in HOUSES:
		eq(_stands(town, i), true, "house %d stands, seen, with its toy and writing" % i)
		check(absf(_high(town, i) - HIGH_EIGHT) < NEAR, "house %d is %s high" % [i, _high(town, i)])


# A step is a picture: after each one, what the screen showed before is still there or already new, never half.
func test_the_last_town_stays_until_the_new_one_stands() -> void:
	var lots := _lots(EIGHT)
	var town := await _town(lots)
	for lot in lots:
		lot.entries.append(Entry.of_text("-1"))
		lot.cheers = true
	var steps := town.steps(lots, 0, 0)
	check(steps.size() > HOUSES, "steps to run: %d" % steps.size())
	var wrong: Array[String] = []
	for at in steps.size():
		steps[at].run.call()
		for i in HOUSES:
			var broken := _broken(town, i)
			if broken != "" and wrong.size() < 3:
				wrong.append("after step %d (%s) house %d: %s" % [at, steps[at].kind, i, broken])
	eq(wrong, [] as Array[String], "pictures with something missing")
	for i in HOUSES:
		check(absf(_high(town, i) - HIGH_NINE) < NEAR, "house %d is %s high at the end" % [i, _high(town, i)])


func test_ten_games_leave_as_much_as_one() -> void:
	var lots := _lots(["-3"])
	# A cheering toy has parts of its own, so the same one cheers when counted first and last.
	lots[0].cheers = true
	var town := await _town(lots)
	var one := _counts(town)
	check(one[0] > HOUSES * 4 and one[1] > HOUSES and one[2] > 0, "there is something to count: %s" % [one])
	for game in range(1, 10):
		for i in HOUSES:
			lots[i].entries.append(Entry.of_text(EIGHT[(game + i) % EIGHT.size()]))
			lots[i].cheers = (game + i) % HOUSES == 0
		town.show_town(lots, 0, 0)
		await tree.process_frame
	for lot in lots:
		lot.cheers = false
	lots[0].cheers = true
	town.show_town(lots, 0, 0)
	await tree.process_frame
	eq(_counts(town), one, "nodes, meshes, materials after ten games")


func test_no_step_takes_long() -> void:
	# Emptied, so that the first town computes every prize (no public way to forget them).
	HousePrizes._raw.clear()
	HousePrizes._boxes.clear()
	HousePrizes._places.clear()
	HouseCups._built.clear()
	HouseStatue._data.clear()
	var caches := _caches()
	var held: Array[Dictionary] = []
	for cache in caches:
		held.append(cache.duplicate())
	var steps: Array[PackedStringArray] = []
	var best := await smallest(_party_ms.bind(caches, held, steps), STEP_MOST_MS)
	PlayerColors.use(PlayerColors.EVERYONE)
	for what: String in ["a saved party, nothing cached", "one more game", "another color set"]:
		_check_steps(what, steps, best)


# What a town's steps fill (no public way to forget it): each go starts with what the first one had.
func _caches() -> Array[Dictionary]:
	var out: Array[Dictionary] = [HousePrizes._raw, HousePrizes._boxes, HousePrizes._turns, HousePrizes._places,
		HouseStatue._data, TownCrown._built, TownFit._statues, TownReward._models, Faces._built, Head._jobs]
	for store in _stores():
		out.append_array([store._values, store._costs] as Array[Dictionary])
	return out


func _stores() -> Array[KeptFew]:
	return [HouseCups._built, TownCup._cars_built, TownCup._parts, TownReward._built, TownToy._built,
		ToyMeshes._built, ToyMeshes._pieces, DollHead._heads, Head._painted]


# One go: a saved party's town, one more game on it and another color set, each step's time in ms. `steps` is left
# holding each step's part of the party and kind, in the same order.
func _party_ms(caches: Array[Dictionary], held: Array[Dictionary], steps: Array[PackedStringArray]) -> Array[float]:
	unmount()
	PlayerColors.use(PlayerColors.EVERYONE)
	for i in caches.size():
		caches[i].clear()
		caches[i].merge(held[i])
	for store in _stores():
		store._held = 0
		for cost: int in store._costs.values():
			store._held += cost
	steps.clear()
	var lots := _lots(EIGHT)
	var town := HouseTown.new()
	await mount(town, SCREEN)
	town.show_crown(true)
	var took: Array[float] = []
	await _timed(town, lots, "a saved party, nothing cached", steps, took)
	town.show_crown(false)
	for i in HOUSES:
		lots[i].entries.append(Entry.of_text("lighthouse2"))
		lots[i].cheers = i == 0
		lots[i].points = 20
	await _timed(town, lots, "one more game", steps, took)
	PlayerColors.use(PlayerColors.RED_GREEN)
	await _timed(town, lots, "another color set", steps, took)
	return took


# Runs the town's steps one a picture, as the queue does, and notes what each one took.
func _timed(town: HouseTown, lots: Array[ViewLot], what: String, steps: Array[PackedStringArray],
		took: Array[float]) -> void:
	for step in town.steps(lots, 0, 0):
		var from := Time.get_ticks_usec()
		step.run.call()
		took.append((Time.get_ticks_usec() - from) / 1000.0)
		steps.append(PackedStringArray([what, step.kind]))
		await tree.process_frame


# The longest step of one part of the party, by the smallest time of each step.
func _check_steps(what: String, steps: Array[PackedStringArray], best: Array[float]) -> void:
	var count := 0
	var worst := 0.0
	var worst_kind := ""
	var over: Dictionary[String, float] = {}
	for i in steps.size():
		if steps[i][0] != what:
			continue
		count += 1
		if best[i] > worst:
			worst = best[i]
			worst_kind = steps[i][1]
		if best[i] >= STEP_MOST_MS:
			over[steps[i][1]] = maxf(best[i], over.get(steps[i][1], 0.0))
	print("MEASURE town, %s: longest of %d steps %.1f ms (%s)" % [what, count, worst, worst_kind])
	check(worst > 0.0 and worst < STEP_MOST_MS, "%s: steps over %s ms: %s" % [what, STEP_MOST_MS, over])


func _lots(won: Array[String]) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for seat in HOUSES:
		var lot := ViewLot.new()
		lot.seat = seat + 1
		lot.name = "Player %d" % (seat + 1)
		lot.look = PlayerLook.of_color(seat)
		for text in won:
			lot.entries.append(Entry.of_text(text))
		out.append(lot)
	return out


func _town(lots: Array[ViewLot]) -> HouseTown:
	var town := HouseTown.new()
	await mount(town, SCREEN)
	town.show_town(lots, 0, 0)
	await settle()
	return town


func _high(town: HouseTown, index: int) -> float:
	var house: House = town.house_of(index)
	return -1.0 if house == null else house.toy_spot().y


func _stands(town: HouseTown, index: int) -> bool:
	return _broken(town, index) == "" and town.writing_of(index) != null


# What is missing or out of place in the picture of one house; "" when nothing is.
func _broken(town: HouseTown, index: int) -> String:
	var house: House = town.house_of(index)
	var toy := town.toy_of(index)
	if house == null or toy == null:
		return "no house or no toy"
	if not house.is_visible_in_tree() or not toy.is_visible_in_tree():
		return "hidden"
	if absf(toy.position.y - house.toy_spot().y) >= NEAR:
		return "the toy is at %.3f on a roof at %.3f" % [toy.position.y, house.toy_spot().y]
	return ""


# Nodes, and the different meshes and materials they draw with.
func _counts(town: HouseTown) -> Array[int]:
	var meshes := {}
	var materials := {}
	var nodes := 0
	var todo: Array[Node] = [town]
	while not todo.is_empty():
		var node: Node = todo.pop_back()
		nodes += 1
		todo.append_array(node.get_children())
		var drawn := node as MeshInstance3D
		if drawn == null or drawn.mesh == null:
			continue
		meshes[drawn.mesh.get_instance_id()] = true
		for surface in drawn.mesh.get_surface_count():
			var material := drawn.get_active_material(surface)
			if material != null:
				materials[material.get_instance_id()] = true
	return [nodes, meshes.size(), materials.size()]
