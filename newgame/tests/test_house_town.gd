## The big screen's street of trophy houses: per player a house that follows their entries, the toy on its roof and
## the name and star count on its foundation; free places stay empty. Heights are house_sizes' sums by hand.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const House := preload("res://scripts/house/house.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Step := preload("res://scripts/town/town_step.gd")

const SCREEN := Vector2i(1920, 1080)
const NEAR := 0.01
## The name's least text size on a picture 1080 high.
const NAME_PX_LEAST := 24


func test_houses_follow_their_entries() -> void:
	var town := await _town([_lot(1, "Mia", ["-3"]), _lot(2, "Leo", ["-2x"])] as Array[ViewLot])
	# 1.19 foundation + 0.656 roof + 0.656 a part. 3 stars are 5 parts: 5.126. A double 2 is two floors of 4: 7.094.
	_stands_at(town, 0, 5.126)
	_stands_at(town, 1, 7.094)


func test_a_free_place_has_no_house() -> void:
	var free := ViewLot.new()
	free.free = true
	var town := await _town([_lot(1, "Mia", []), free] as Array[ViewLot])
	eq(town.house_of(0) != null, true, "the taken lot has a house")
	eq(town.house_of(1) == null, true, "the free lot has no house")
	eq(town.toy_of(1) == null, true, "the free lot has no toy")
	eq(town.writing_of(1) == null, true, "the free lot has no writing")


func test_before_the_first_game_a_free_place_has_a_pale_foundation_until_someone_joins() -> void:
	var lots: Array[ViewLot] = [_lot(1, "Mia", []), _lot(2, "Leo", [])]
	lots[1].free = true
	for lot in lots:
		lot.unplayed = true
	var town := await _town(lots)
	eq(town.get_node_or_null("Built/Free0") == null, true, "no pale one under a taken place")
	var pale := town.get_node_or_null("Built/Free1") as MeshInstance3D
	eq(pale != null, true, "a pale foundation on the free place")
	eq(town.toy_of(1) == null and town.writing_of(1) == null, true, "no toy and no name")
	if pale == null:
		return
	# 2 places stand 6.5 apart around the middle.
	check(absf(pale.position.x - 3.25) < NEAR, "it stands on its place, %s" % pale.position.x)
	var paint := pale.material_override as StandardMaterial3D
	check(paint.albedo_color.a > 0.3 and paint.albedo_color.a < 0.7, "half see-through: %s" % paint.albedo_color)
	check(paint.albedo_color.s < 0.15 and paint.albedo_color.v > 0.8, "gray-white: %s" % paint.albedo_color)
	lots[1].free = false
	town.show_town(lots, 0, 0)
	eq(town.get_node_or_null("Built/Free1") == null, true, "gone when someone joins")
	eq(town.house_of(1) != null and town.toy_of(1) != null, true, "their house and toy instead")
	lots[1].free = true
	town.show_town(lots, 0, 0)
	eq(town.get_node_or_null("Built/Free1") != null, true, "back when they leave")
	for lot in lots:
		lot.unplayed = false
	town.show_town(lots, 0, 0)
	eq(town.get_node_or_null("Built/Free1") == null, true, "nothing after the lobby")


func test_free_places_share_one_mesh_and_one_paint_and_are_as_wide_as_their_row() -> void:
	# A foundation is 0.62 wider than its house: 4.55 in a row of up to 4, 3.08 in a longer one.
	for count: int in [4, 8, 4]:
		var lots: Array[ViewLot] = []
		for i in count:
			lots.append(_lot(i + 1, "Mia", []))
			lots[i].unplayed = true
			lots[i].free = i > 0
		var town := await _town(lots)
		var shared: Dictionary[int, bool] = {}
		for i in range(1, count):
			var pale := town.get_node("Built/Free%d" % i) as MeshInstance3D
			shared[pale.mesh.get_instance_id()] = true
			shared[pale.material_override.get_instance_id()] = true
			check(absf(pale.mesh.get_aabb().size.x - (5.17 if count == 4 else 3.7)) < NEAR,
				"%d places: %s wide" % [count, pale.mesh.get_aabb().size.x])
		eq(shared.size(), 2, "meshes and paints of %d free places" % (count - 1))


func test_the_toy_stands_on_the_roof() -> void:
	var town := await _town([_lot(1, "Mia", ["-1"]), _lot(2, "Leo", [])] as Array[ViewLot])
	for i in 2:
		var toy := town.toy_of(i)
		var house := town.house_of(i)
		eq(toy != null and house != null, true, "toy and house of lot %d" % i)
		if toy == null or house == null:
			return
		# 1 star is 3 parts: 1.846 + 1.968 = 3.814; the bare foundation and roof 1.846.
		check(absf(toy.position.y - [3.814, 1.846][i]) < NEAR, "toy %d is at %s" % [i, toy.position.y])
		check(absf(toy.global_position.x - house.global_position.x) < NEAR, "toy %d is over its house" % i)
	# 2 places stand 6.5 apart around the middle.
	check(absf(town.toy_of(1).global_position.x - 3.25) < NEAR, "the second house is right of the middle")


func test_a_pose_change_makes_the_toy_anew() -> void:
	var lot := _lot(1, "Mia", [])
	var town := await _town([lot] as Array[ViewLot])
	var before := _id(town.toy_of(0))
	eq(town.steps([lot] as Array[ViewLot], 0, 0).size(), 0, "steps for what stands")
	lot.cheers = true
	town.show_town([lot] as Array[ViewLot], 0, 0)
	eq(before != 0 and _id(town.toy_of(0)) not in [0, before], true, "a cheering toy is another")


func test_one_more_game_builds_one_floor_a_house() -> void:
	var lots: Array[ViewLot] = [_lot(1, "Mia", ["-3", "boat2"]), _lot(2, "Leo", ["-1", "boat1"])]
	var town := await _town(lots)
	var first: House = town.house_of(0)
	lots[0].entries.append(Entry.of_text("-2"))
	lots[1].entries.append(Entry.of_text("-3"))
	var steps := town.steps(lots, 0, 0)
	eq([_count(steps, "floor"), _count(steps, "base"), _count(steps, "roof")], [2, 0, 0], "floors, bases, roofs built")
	town.ahead.run_now(steps)
	eq(town.house_of(0) == first and first != null, true, "the house is kept")
	# 3 + 2 + 2 stars are parts 5 + 4 + 4 = 13: 1.846 + 8.528.
	_stands_at(town, 0, 10.374)


func test_name_and_star_count_stand_on_the_foundation() -> void:
	var town := await _town([_lot(1, "Mia", ["-3"], 7)] as Array[ViewLot])
	var writing := town.writing_of(0)
	eq(writing != null, true, "a writing")
	if writing == null:
		return
	var name := writing.get_node("Name") as Label
	eq(name.text, "Mia", "the name")
	eq((writing.get_node("Count") as Label).text, "7", "the star count")
	check(name.get_theme_font_size("font_size") >= NAME_PX_LEAST, "name size " + str(name.get_theme_font_size("font_size")))
	# The foundation is 3.0 deep: its front is 1.5 before the house's middle.
	var foot := town.camera.unproject_position(town.house_of(0).global_position + Vector3(0, 0, 1.5))
	var rect := writing.get_global_rect()
	check(rect.has_point(Vector2(foot.x, rect.get_center().y)), "over its house: %s, foot %s" % [rect, foot])
	check(rect.end.y <= foot.y + 1.0, "not under the foundation: %s, foot %s" % [rect, foot])


func test_eight_long_names_stay_apart_and_on_the_screen() -> void:
	var lots: Array[ViewLot] = []
	for i in 8:
		var won: Array = []
		for game in 8:
			won.append("-3")
		lots.append(_lot(i + 1, "WWWWWWWWWW", won, 24))
	var town := await _town(lots)
	var rects: Array[Rect2] = []
	for i in 8:
		var writing := town.writing_of(i)
		eq(writing != null, true, "writing %d" % i)
		if writing == null:
			return
		var name := writing.get_node("Name") as Label
		check(name.get_theme_font_size("font_size") >= NAME_PX_LEAST, "name size of %d" % i)
		check(name.size.x >= name.get_minimum_size().x, "name %d is not clipped" % i)
		var rect := writing.get_global_rect()
		check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(rect), "writing %d on the screen: %s" % [i, rect])
		# By its parts: a name below may reach past the count of the house beside it, a row higher.
		var own: Array[Rect2] = []
		for part: Control in writing.get_children():
			if not part.visible:
				continue
			for other in rects:
				check(not part.get_global_rect().intersects(other),
					"writing %d overlaps: %s %s and %s" % [i, part.name, part.get_global_rect(), other])
			own.append(part.get_global_rect())
		rects.append_array(own)


## On a phone's picture the number's line is higher than the name's; neither box may reach into the other's row, in
## one writing or between neighbors that stand at two heights.
func test_no_name_touches_a_count_on_small_screens() -> void:
	for screen: Vector2i in [Vector2i(956, 440), Vector2i(844, 390)]:
		# (players, places). Four places are wide enough for one row, until the end writings are pushed in from the
		# picture's edges, which the page keeps 62 px free at.
		for case: Vector2i in [Vector2i(1, 8), Vector2i(4, 8), Vector2i(8, 8), Vector2i(4, 4)]:
			var players := case.x
			var lots: Array[ViewLot] = []
			for i in case.y:
				lots.append(_lot(i + 1, "WWWWWWWWWW", ["-3"], 999))
				lots[i].free = i >= players
			var town := HouseTown.new()
			await mount(town, screen)
			town.signs.sides = Vector2(62, 62)
			town.show_town(lots, 0, 0)
			await settle()
			var names: Array[String] = []
			var rects: Array[Rect2] = []
			for i in players:
				for part: String in ["Name", "Count"]:
					var rect := (town.writing_of(i).get_node(part) as Control).get_global_rect()
					for at in rects.size():
						check(not rect.grow(-0.5).intersects(rects[at]), "%s %d overlaps %s on %s with %d: %s %s"
							% [part, i, names[at], screen, players, rect, rects[at]])
					names.append("%s %d" % [part, i])
					rects.append(rect)
			unmount()


func test_away_and_ready_are_said() -> void:
	var away := _lot(1, "Mia", [])
	away.here = false
	var ready := _lot(2, "Leo", [])
	ready.ready = true
	var town := await _town([away, ready] as Array[ViewLot])
	eq(town.writing_of(0) != null and town.writing_of(1) != null, true, "two writings")
	if town.writing_of(0) == null or town.writing_of(1) == null:
		return
	eq((town.writing_of(0).get_node("Away") as Label).visible, true, "away words")
	eq((town.writing_of(0).get_node("Away") as Label).text, "is away", "the game's words")
	eq((town.writing_of(1).get_node("Tick") as Control).visible, true, "ready tick")
	eq((town.writing_of(1).get_node("Away") as Label).visible, false, "no away words for who is here")


func test_a_color_set_change_builds_the_colors_anew() -> void:
	var lots: Array[ViewLot] = [_lot(1, "Mia", ["-3", "-1"])]
	var town := await _town(lots)
	var toy := _id(town.toy_of(0))
	eq(town.steps(lots, 0, 0).size(), 0, "steps for what stands")
	PlayerColors.use(PlayerColors.RED_GREEN)
	var steps := town.steps(lots, 0, 0)
	eq([_count(steps, "floor"), _count(steps, "base"), _count(steps, "roof")], [2, 1, 1], "floors, bases, roofs built")
	town.ahead.run_now(steps)
	eq(toy != 0 and _id(town.toy_of(0)) not in [0, toy], true, "the toy is another")
	PlayerColors.use(PlayerColors.EVERYONE)


func test_a_shorter_row_leaves_no_name_of_the_longer_one() -> void:
	var lots: Array[ViewLot] = []
	for seat in range(1, 6):
		lots.append(_lot(seat, "Mia", ["-1"]))
	var town := await _town(lots)
	eq(town.writing_of(4) != null, true, "the fifth player's name while they are here")
	lots.pop_back()
	town.show_town(lots, 0, 0)
	eq(town.writing_of(4) == null, true, "no fifth name once they are removed")
	eq(town.writing_of(3) != null, true, "the fourth name stays")


func test_the_crown_shows_over_the_street() -> void:
	var lots: Array[ViewLot] = [_lot(1, "Mia", []), _lot(2, "Leo", [])]
	var town := await _town(lots)
	var crown := town.get_node_or_null("Built/Surroundings/Crown") as Node3D
	eq(crown != null and not crown.visible, true, "surroundings, the crown hidden")
	var eye := town.camera.transform
	town.show_crown(true)
	eq(crown != null and crown.visible, true, "the crown shown")
	check(town.camera.transform.origin.z > eye.origin.z, "the camera steps back for the crown")


## The gate says it at every change of the town, most of which leave the crown as it is.
func test_saying_the_same_of_the_crown_again_aims_nothing() -> void:
	var town := await _town([_lot(1, "Mia", []), _lot(2, "Leo", [])] as Array[ViewLot])
	for on: bool in [false, true]:
		town.show_crown(on)
		var aims := town.aims
		var writes := town.signs.writes
		town.show_crown(on)
		eq([town.aims - aims, town.signs.writes - writes], [0, 0], "aimed and written again, crown %s" % on)


func test_after_a_game_the_row_is_as_wide_as_its_players_and_in_the_middle() -> void:
	# Taken seats of 4, the party has played, then where their houses stand: 6.5 apart around the middle.
	var cases: Array = [[[1], true, [0.0]], [[1, 2], true, [-3.25, 3.25]], [[1, 3], true, [-3.25, 3.25]],
		# The lobby keeps four places: seats 1 and 3 of them.
		[[1, 3], false, [-9.75, 3.25]]]
	for one: Array in cases:
		var taken: Array = one[0]
		var played: bool = one[1]
		var want: Array = one[2]
		var lots: Array[ViewLot] = []
		for seat in range(1, 5):
			# Late in a party: houses this tall fit the middle. Short ones are larger than the middle holds beside the
			# button and move left, as house_layout.row() says.
			var lot := _lot(seat, "Mia", ["-3", "-3", "-3", "-3", "-3", "-3", "-3"])
			lot.free = seat not in taken
			lot.unplayed = not played
			lots.append(lot)
		var town := await _town(lots)
		var got: Array[float] = []
		var seen := 0.0
		for seat: int in taken:
			var house := town.house_of(seat - 1)
			got.append((house.get_parent() as Node3D).position.x)
			seen += town.camera.unproject_position(house.global_position).x / taken.size()
		for i in got.size():
			var at: float = want[i]
			check(absf(got[i] - at) < NEAR, "seats %s, played %s: at %s, want %s" % [taken, played, got, want])
		if played:
			check(absf(seen - SCREEN.x * 0.5) < 1.0, "seats %s: the row's middle at %.0f, want 960" % [taken, seen])
		unmount()


func _lot(seat: int, name: String, won: Array, points := 0) -> ViewLot:
	var out := ViewLot.new()
	out.seat = seat
	out.name = name
	out.look = PlayerLook.of_color(seat - 1)
	out.points = points
	for text: String in won:
		out.entries.append(Entry.of_text(text))
	return out


func _town(lots: Array[ViewLot]) -> HouseTown:
	var town := HouseTown.new()
	await mount(town, SCREEN)
	town.show_town(lots, 0, 0)
	await settle()
	return town


func _stands_at(town: HouseTown, index: int, high: float) -> void:
	var house: House = town.house_of(index)
	var got := -1.0 if house == null else house.toy_spot().y
	check(absf(got - high) < NEAR, "house %d is %s high, want %s" % [index, got, high])


static func _id(node: Node3D) -> int:
	return 0 if node == null else node.get_instance_id()


static func _count(steps: Array[Step], kind: String) -> int:
	return steps.filter(func(step: Step) -> bool: return step.kind == kind).size()
