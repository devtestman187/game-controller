## The town's pale floors over its towers: they start at the roof, stand as far as they are told, the toys rise with
## them and the crown comes down onto one tower, in any order of the calls. Heights are sums by hand: a 1-star house
## is 3.814 to its roof, a pale floor is 1.968.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const HousePale := preload("res://scripts/house/house_pale.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const KeptState := preload("res://tests/kept_state.gd")

const SCREEN := Vector2i(1920, 1080)
const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(956, 440)]
const NEAR := 0.01
const ROOF := 3.814
const HIGH := 1.968
## The town's limit for one step.
const STEP_MOST_MS := 8.0


func test_the_pale_floors_start_at_the_roof() -> void:
	var town := await _town(2, 3)
	for i in 2:
		var pale := town.pale_of(i)
		eq(pale != null, true, "pale floors on lot %d" % i)
		if pale != null:
			check(absf(pale.position.y - ROOF) < NEAR, "they start at %s" % pale.position.y)
			check(absf(pale.mesh.get_aabb().end.y - 3 * HIGH) < NEAR, "three floors: %s" % pale.mesh.get_aabb().end.y)


## A foundation with its roof is 1.19 + 0.656 = 1.846 high; the flag's pole (1.7) and knob (0.09) reach 3.636.
func test_no_flag_pokes_into_a_standing_pale_floor() -> void:
	var town := HouseTown.new()
	await mount(town, SCREEN)
	var bare := _lots(1, 3)
	bare[0].entries.clear()
	town.show_pale(1.5, 1)
	town.show_town(bare, 0, 0)
	_top_is(town, 1.846, "told before it is built")
	for row: Array in [[0.0, 1.0, 3.636], [1.5, 1.0, 1.846], [3.0, 0.5, 1.846], [3.0, 0.0, 3.636]]:
		town.show_pale(row[0], row[1])
		_top_is(town, row[2], "%s grown, seen by %s" % [row[0], row[1]])
	bare[0].pale = 0
	town.show_pale(3, 1)
	town.show_town(bare, 0, 0)
	_top_is(town, 3.636, "no pale floors on the lot")


# How high the house's seen meshes reach; the pale floors are the lot's, not the house's.
func _top_is(town: HouseTown, want: float, label: String) -> void:
	var top := 0.0
	for node in town.house_of(0).get_children():
		var part := node as MeshInstance3D
		if part != null and part.visible and part.mesh != null:
			top = maxf(top, part.position.y + part.mesh.get_aabb().end.y)
	check(absf(top - want) < NEAR, "%s: the house reaches %s, want %s" % [label, top, want])


func test_the_tallest_house_counts_them() -> void:
	var town := await _town(2, 0)
	var bare := town.camera.transform.origin.z
	check(absf(town.tallest() - ROOF) < NEAR, "without: %s" % town.tallest())
	town.show_town(_lots(2, 3), 0, 0)
	check(absf(town.tallest() - ROOF - 3 * HIGH) < NEAR, "with three: %s" % town.tallest())
	check(town.camera.transform.origin.z > bare + 1.0, "the camera steps back")


func test_no_pale_floors_leave_nothing() -> void:
	var town := await _town(2, 0)
	eq(town.pale_of(0) == null, true, "none asked for")
	town.show_town(_lots(2, 3), 0, 0)
	eq(town.pale_of(0) != null, true, "three asked for")
	town.show_pale(3, 1)
	town.show_town(_lots(2, 0), 0, 0)
	eq(town.pale_of(0) == null and town.pale_of(1) == null, true, "none again")


func test_the_floors_stand_as_told_before_and_after_they_are_built() -> void:
	var town := HouseTown.new()
	await mount(town, SCREEN)
	town.show_pale(1.5, 1)
	town.show_town(_lots(2, 3), 0, 0)
	eq(_grown(town), [1.5, 1.5], "told before")
	for grown: float in [3.0, 0.0, 1.5, 3.0]:
		town.show_pale(grown, 1)
		eq(_grown(town), [grown, grown], "told %s" % grown)
		var pale := town.pale_of(0)
		eq(pale != null and pale.visible, grown > 0.0, "seen at %s" % grown)
	var golden := _lots(2, 3)
	golden[0].pale_golden = true
	town.show_town(golden, 0, 0)
	eq(_grown(town), [3.0, 3.0], "kept by floors built anew")


## The board before the last game says the same at every picture once its floor has risen.
func test_saying_the_same_again_writes_nothing() -> void:
	var town := await _town(2, 3)
	_say(town, 1.0, 2.0, 5.0)
	# Put elsewhere by hand: what is still so after the next picture was not written again.
	var paint := town.pale_of(0).material_override as ShaderMaterial
	paint.set_shader_parameter("grown", 0.25)
	paint.set_shader_parameter("glint", 0.5)
	town.toy_of(0).position.y = 50.0
	_say(town, 1.0, 2.0, 5.0)
	eq([paint.get_shader_parameter("grown"), paint.get_shader_parameter("glint"), town.toy_of(0).position.y],
		[0.25, 0.5, 50.0], "after the same again")
	_say(town, 1.5, 2.5, 6.0)
	eq([paint.get_shader_parameter("grown"), paint.get_shader_parameter("glint")], [1.5, 6.0], "after another")
	_toys_at(town, ROOF + 2.5)


func _say(town: HouseTown, grown: float, lift: float, glint: float) -> void:
	town.show_pale(grown, 1.0)
	town.lift_toys(lift)
	town.shine_pale(glint)


func test_the_toys_are_lifted_in_any_order() -> void:
	var town := HouseTown.new()
	await mount(town, SCREEN)
	town.lift_toys(2.0)
	town.show_town(_lots(2, 3), 0, 0)
	_toys_at(town, ROOF + 2.0)
	for height: float in [0.0, 3 * HIGH, 1.0]:
		town.lift_toys(height)
		town.show_pale(3, 1)
		_toys_at(town, ROOF + height)
	var more := _lots(2, 3)
	more[0].entries.append(Entry.of_text("-1"))
	more[1].entries.append(Entry.of_text("-1"))
	town.show_town(more, 0, 0)
	_toys_at(town, ROOF + HIGH + 1.0)


func test_the_crown_comes_down_onto_a_tower_and_gets_smaller() -> void:
	var town := await _town(2, 3)
	town.show_crown(true)
	var tallest := ROOF + 3 * HIGH
	for lot: int in [0, 1]:
		for share: float in [0.0, 0.5, 1.0, 0.0]:
			town.lower_crown(share, lot)
			_crown_at(town, share, lot, tallest, 0.0)


func test_the_crown_stays_down_through_other_calls() -> void:
	var town := HouseTown.new()
	await mount(town, SCREEN)
	town.lower_crown(1.0, 1)
	town.show_town(_lots(2, 3), 0, 0)
	town.show_crown(true)
	_crown_at(town, 1.0, 1, ROOF + 3 * HIGH, 0.0)
	town.lift_toys(2.0)
	_crown_at(town, 1.0, 1, ROOF + 3 * HIGH, 2.0)
	town.show_crown(true)
	_crown_at(town, 1.0, 1, ROOF + 3 * HIGH, 2.0)
	town.show_town(_lots(1, 3), 0, 0)
	_crown_at(town, 0.0, 0, ROOF + 3 * HIGH, 2.0)


func test_the_gate_and_the_town_see_a_change_of_pale_floors() -> void:
	var town := await _town(1, 0)
	var gate := TownGate.new()
	eq(gate.would_change(_lots(1, 0), 0, 0, Vector2.ZERO), true, "nothing asked yet")
	gate.build(_lots(1, 3), 0, 0)
	eq(gate.would_change(_lots(1, 3), 0, 0, Vector2.ZERO), false, "the same again")
	eq(gate.would_change(_lots(1, 2), 0, 0, Vector2.ZERO), true, "another count")
	var golden := _lots(1, 3)
	golden[0].pale_golden = true
	eq(gate.would_change(golden, 0, 0, Vector2.ZERO), true, "golden ones")
	gate.free()
	town.show_town(_lots(1, 3), 0, 0)
	eq(town.steps(_lots(1, 3), 0, 0).size(), 0, "steps for what stands")
	eq(town.steps(golden, 0, 0).size() > 0, true, "steps for golden ones")


## The crown at its highest and a toy on top of all three floors stay under the title plate and on the picture.
func test_there_is_room_over_the_floors_for_toy_and_crown() -> void:
	for screen: Vector2i in SCREENS:
		for count: int in [1, 4, 8]:
			var town := HouseTown.new()
			await mount(town, screen)
			town.show_crown(true)
			town.show_town(_lots(count, 3), 0, 0)
			town.lift_toys(3 * HIGH)
			var plate := Layout.PLATE_PX.y * screen.y / 1080.0
			var crown := town.get_node("Built/Surroundings/Crown") as Node3D
			# The crown is 3.2 times a toy's, whose tips and balls end 0.93 over its middle height and start 0.2 under it.
			var crown_top := crown.position + Vector3(0, 0.93 * 3.2, 0)
			var tops: Array[Vector3] = [crown_top]
			for i in count:
				tops.append(Vector3(Layout.places(count)[i].x, ROOF + 3 * HIGH + Layout.TOY_HIGH, 0.4))
			for top in tops:
				var at := town.camera.unproject_position(top)
				check(at.y >= plate, "%s with %d: %s is at %s, the plate ends at %s"
					% [screen, count, top, at, plate])
			unmount()


func test_no_step_of_the_pale_floors_takes_long() -> void:
	await _town(4, 0)
	HouseCups._built.clear()
	HouseStatue._data.clear()
	var kinds: Array[String] = []
	var best := await smallest(_pale_ms.bind(KeptState.new(), kinds), STEP_MOST_MS)
	for i in best.size():
		check(best[i] < STEP_MOST_MS, "%s took %.1f ms" % [kinds[i], best[i]])
	eq(kinds.count("pale floor"), 12, "three floors on each of four")


# One go: a new town without pale floors, then the steps that add them, from the stores as they were.
func _pale_ms(stores: KeptState, kinds: Array[String]) -> Array[float]:
	unmount()
	var town := await _town(4, 0)
	stores.restore()
	kinds.clear()
	var took: Array[float] = []
	for step in town.steps(_lots(4, 3), 0, 0):
		var from := Time.get_ticks_usec()
		step.run.call()
		took.append((Time.get_ticks_usec() - from) / 1000.0)
		kinds.append(step.kind)
	return took


func _toys_at(town: HouseTown, want: float) -> void:
	for i in 2:
		var toy := town.toy_of(i)
		var got := -1.0 if toy == null else toy.position.y
		check(absf(got - want) < NEAR, "toy %d is at %s, want %s" % [i, got, want])


# The crown's foot goes from the sky (the tallest house, a toy 4.2 high and a gap of 0.3 over it) to the head of the
# toy on the lot's top, and from 1 to half its size. Its foot is Crown.FOOT under its own middle, at 3.2 times.
func _crown_at(town: HouseTown, share: float, lot: int, tallest: float, lift: float) -> void:
	var crown := town.get_node_or_null("Built/Surroundings/Crown") as Node3D
	if crown == null:
		check(false, "a crown")
		return
	var size := lerpf(1.0, 0.5, share)
	check(absf(crown.scale.x - size) < NEAR, "size at %s is %s" % [share, crown.scale.x])
	var sky := Vector3(0, tallest + 4.5, 0)
	var count := 0
	for i in 8:
		count += int(town.house_of(i) != null)
	var head := Vector3(Layout.places(count)[lot].x, ROOF + lift + Crown.HEAD_TOP, 0.4)
	var want := sky.lerp(head, share)
	var foot := crown.position + Vector3(0, Crown.FOOT * 3.2 * size, 0)
	check(foot.distance_to(want) < NEAR, "foot at %s of %s: %s, want %s" % [share, lot, foot, want])


func _grown(town: HouseTown) -> Array[float]:
	var out: Array[float] = []
	for i in 2:
		var pale := town.pale_of(i)
		var material := null if pale == null else pale.material_override as ShaderMaterial
		out.append(-1.0 if material == null else float(material.get_shader_parameter("grown")))
	return out


func _lots(count: int, pale: int) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in count:
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.name = "P%d" % i
		lot.look = PlayerLook.of_color(i)
		lot.entries.append(Entry.of_text("-1"))
		lot.pale = pale
		out.append(lot)
	return out


func _town(count: int, pale: int) -> HouseTown:
	var town := HouseTown.new()
	await mount(town, SCREEN)
	town.show_town(_lots(count, pale), 0, 0)
	await settle()
	return town
