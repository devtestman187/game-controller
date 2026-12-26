## The goal page plays its picture through the real shell: pale floors rise over every tower, the toys ride them, the
## crown sinks onto the first tower and lifts again, and leaving the page leaves nothing of it. Heights are sums by
## hand: a pale floor is 1.968, three are 5.904, and halfway through the fade from 4 s to 5 s they are 2.952.
extends "res://tests/party_pause_case.gd"

const Layout := preload("res://scripts/house/house_layout.gd")

const NEAR := 0.01
const HIGH := 1.968
## The most pictures of the engine the town may take to stand.
const STAND_FRAMES := 400
## Past the goal's quiet moment of 1.2 s, at 0.1 s a picture.
const FRESH_PICTURES := 14
## Milliseconds into the goal, floors grown, the toys' lift, how much of the floors is seen, the crown's way down.
const AT: Array[Array] = [
	[3300, 3.0, 5.904, 1.0, 1.0],
	[600, 0.0, 0.0, 1.0, 0.0],
	[4500, 3.0, 2.952, 0.5, 0.0],
	[1300, 1.0, 1.968, 1.0, 0.0],
	[2700, 3.0, 5.904, 1.0, 0.0],
	[100, 0.0, 0.0, 1.0, 0.0],
]


func _town_stands() -> void:
	for i in STAND_FRAMES:
		if page.town.is_standing():
			break
		await tree.process_frame
	check(page.town.is_standing(), "the town stands")


func _at_goal(screen: Array = SCREENS[3]) -> void:
	await _to_card(screen, Page.Kind.BIG, Party.GOAL_MS)
	await _town_stands()


## The picture that brings the goal's time to `ms`.
func _at_ms(ms: int) -> void:
	_party().goal_ms = ms - FRAME_MS
	await _pictures(1)


func _press(node_name: String) -> void:
	var found := page.find_child(node_name, true, false) as Button
	check(found != null, node_name + " is there")
	if found != null:
		found.pressed.emit()


func test_the_goal_lots_have_pale_floors_and_no_count() -> void:
	players = 2
	await _at_goal()
	var view := page.town.view
	var pale := view.pale_of(0)
	check(pale != null, "pale floors on the first lot")
	if pale != null:
		check(absf(pale.mesh.get_aabb().end.y - 3 * HIGH) < NEAR, "three: %s" % pale.mesh.get_aabb().end.y)
	var count := view.writing_of(0).find_child("Count", true, false) as Label
	eq(count.visible, false, "no count before the first game")
	eq(view.find_child("GoalLine", true, false) == null, true, "the gold line is for one player alone")


func test_the_picture_is_right_at_any_time_in_any_order() -> void:
	players = 2
	await _at_goal()
	for row: Array in AT:
		await _at_ms(row[0])
		_shows(row[1], row[2], row[3], row[4], "at %s ms" % row[0])


func test_pause_holds_the_picture() -> void:
	await _at_goal()
	await _at_ms(1300)
	_press("PauseGoal")
	await _pictures(30)
	_shows(1.0, 1.968, 1.0, 0.0, "3 s of pause")


func test_a_late_town_starts_in_the_middle() -> void:
	players = 2
	await _to_card(SCREENS[3], Page.Kind.BIG, Party.GOAL_MS)
	check(not page.town.is_standing(), "the town is still building")
	await _at_ms(2900)
	await _town_stands()
	# 0.2 of the crown's 0.5 s way down, eased: 0.4 * 0.4 * (3 - 0.8).
	_shows(3.0, 5.904, 1.0, 0.352, "once it stands")


func test_go_on_leaves_nothing_of_it() -> void:
	players = 2
	await _at_goal()
	await _pictures(FRESH_PICTURES)
	await _at_ms(3300)
	_shows(3.0, 5.904, 1.0, 1.0, "before the press")
	_press("GoOn")
	await _pictures(1)
	eq(_party().phase, Party.Phase.CARD, "on the card")
	var view := page.town.view
	var toy := view.toy_of(0)
	check(absf(toy.position.y - view.house_of(0).toy_spot().y) < NEAR, "toy back on its roof: %s" % toy.position.y)
	var pale := view.pale_of(0)
	eq(pale != null and pale.visible, false, "no pale floors")
	var crown := view.find_child("Crown", true, false) as Node3D
	check(absf(crown.scale.x - 1.0) < NEAR, "crown back to its size: %s" % crown.scale.x)


func test_the_crown_takes_the_first_taken_tower_when_seat_one_is_free() -> void:
	players = 2
	await _to_card(SCREENS[3], Page.Kind.BIG, Party.GOAL_MS)
	_party().player(2).seat = 3
	_party().player(1).seat = 2
	await _pictures(1)
	await _town_stands()
	await _at_ms(3300)
	var view := page.town.view
	var crown := view.find_child("Crown", true, false) as Node3D
	check(absf(crown.scale.x - 0.5) < NEAR, "the crown is down: %s" % crown.scale.x)
	var holder := view.toy_of(1)
	check(holder != null and absf(crown.global_position.x - holder.global_position.x) < NEAR, "over seat 2's toy")


## A free place takes no room on the goal: one player stands in the middle, with no pale foundation beside them.
func test_only_taken_places_are_laid_out() -> void:
	await _at_goal()
	var view := page.town.view
	var toy := view.toy_of(0)
	check(toy != null and absf(toy.global_position.x) < NEAR, "the only player is in the middle: %s"
		% ("no toy" if toy == null else str(toy.global_position.x)))
	for seat: int in [1, 2, 3]:
		eq(view.find_child("Free%d" % seat, true, false) == null, true, "no free place %d" % seat)


func test_floors_toys_and_crown_stay_under_the_title_plate() -> void:
	for screen: int in [3, 2, 0]:
		for count: int in [1, 4, 8]:
			await _to_card(SCREENS[screen], Page.Kind.BIG, Party.GOAL_MS)
			_more_players(count)
			await _pictures(1)
			await _town_stands()
			var label := "%s with %d" % [SCREENS[screen][0], count]
			for ms: int in [100, 2700, 3300]:
				await _at_ms(ms)
				_under_plate(count, label + " at %d ms" % ms)
				if ms == 2700:
					var pale := page.town.view.pale_of(0)
					eq(pale != null and pale.visible, true, label + ": the floors are up")
			unmount()


# Seats 2 to `count` get a player; only the lobby takes one, so the party is put back into it for the joining.
func _more_players(count: int) -> void:
	_party().phase = Party.Phase.LOBBY
	for seat in range(2, count + 1):
		_party().join(seat, seat).name = "P%d" % seat
	_party().phase = Party.Phase.GOAL


func _under_plate(count: int, label: String) -> void:
	var view := page.town.view
	var plate := page.find_child("GoalPage", true, false).find_child("Plate", true, false) as Control
	var limit := plate.get_global_rect().end.y
	# The crown's tips are 0.93 of a toy's over its middle, 3.2 times as large, and smaller on its way down.
	var crown := view.find_child("Crown", true, false) as Node3D
	var tops: Array[Vector3] = [crown.global_position + Vector3(0, 0.93 * 3.2 * crown.scale.y, 0)]
	for i in count:
		var toy := view.toy_of(i)
		check(toy != null, "%s: a toy on lot %d" % [label, i])
		if toy != null:
			tops.append(toy.global_position + Vector3(0, Layout.TOY_HIGH, 0))
	for top in tops:
		var at := view.camera.unproject_position(top)
		check(at.y >= limit, "%s: %s is at %s, the plate ends at %s" % [label, top, at, limit])


func _shows(grown: float, lift: float, alpha: float, down: float, label: String) -> void:
	var view := page.town.view
	var pale := view.pale_of(0)
	var toy := view.toy_of(0)
	var crown := view.find_child("Crown", true, false) as Node3D
	if pale == null or toy == null or crown == null:
		check(false, label + ": floors, toy and crown")
		return
	var material := pale.material_override as ShaderMaterial
	var got := float(material.get_shader_parameter("grown"))
	check(absf(got - grown) < NEAR, "%s: %s floors grown, want %s" % [label, got, grown])
	eq(pale.visible, grown > 0.0 and alpha > 0.0, label + ": seen")
	if grown > 0.0:
		var albedo: Color = material.get_shader_parameter("albedo")
		check(absf(albedo.a - alpha) < NEAR, "%s: alpha %s, want %s" % [label, albedo.a, alpha])
	var up := toy.position.y - view.house_of(0).toy_spot().y
	check(absf(up - lift) < NEAR, "%s: the toy is %s over its roof, want %s" % [label, up, lift])
	# The crown has half its size on the tower.
	var size := lerpf(1.0, 0.5, down)
	check(absf(crown.scale.x - size) < NEAR, "%s: the crown's size is %s, want %s" % [label, crown.scale.x, size])
