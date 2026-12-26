## A phone's own lot: the player's trophy house, made from the floors the host told this phone, with the toy on its
## roof. Built a piece a picture, not built or drawn while the player steers, drawn at most every other picture while
## the prizes move and not at all while nothing does, and light enough for a phone. Heights are house_sizes' sums by
## hand: foundation 1.19, roof 0.656, a floor 0.656 a part, 2 parts and one for each star.
extends "res://tests/case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const TownState := preload("res://tests/town_state.gd")
const Ahead := preload("res://scripts/town/town_ahead.gd")

const SCREEN := Vector2i(956, 440)
## The job's limit for a phone's whole picture.
const MOST_TRIANGLES := 29000
## Far more pictures than one house's steps.
const PICTURES := 400
const NEAR := 0.01
## The floors of the richest houses: eight, the newest a statue or the Rally's cup and car.
const OLDER := "dragon3,castle3,train3,rocket3,boat3,-3,windmill3,"
const EIGHT_THREES := "-3,-3,-3,-3,-3,-3,-3,-3"


func _lot(floors: String) -> PhoneLot.ViewLot:
	# Seat 2 (color 1) with a cap, called Mia, 7 points.
	var told := Message.lot(0, "", floors) if floors != "" else null
	# "TWlh" is Mia in the wire's base64.
	return PhoneLot.lot_of(Message.looks(PlayerLook.new(1, "cap"), ""), 2, "TWlh", 7, told)


func _page() -> PhoneLot:
	var page := PhoneLot.new()
	await mount(page, SCREEN)
	page.size = Vector2(SCREEN)
	return page


func _shown_lot(floors: String) -> PhoneLot:
	var page := await _page()
	page.show_lot(_lot(floors))
	page.set_shown(true)
	await _until_standing(page)
	# The test steps the time itself.
	page.set_process(false)
	return page


func _until_standing(page: PhoneLot) -> void:
	for i in PICTURES:
		if page.is_standing():
			return
		await tree.process_frame
	check(false, "the house never stood")


func _toy_height(page: PhoneLot) -> float:
	var toy := page.view.get_node_or_null("Built/Lot0/Toy") as Node3D
	return -1.0 if toy == null else toy.position.y


func _stands_at(page: PhoneLot, want: float, what: String) -> void:
	check(absf(_toy_height(page) - want) < NEAR, "%s: the toy is at %s, not %s" % [what, _toy_height(page), want])


## The pieces still to build.
func _left(page: PhoneLot) -> int:
	var ahead: Ahead = page.view.get("ahead")
	return ahead.left()


func _camera_high(page: PhoneLot) -> float:
	return (page.view.get_node("Camera") as Camera3D).position.y


## Pictures of 20 ms each.
func _pictures(page: PhoneLot, count: int) -> int:
	var before := page.draws
	for i in count:
		page.advance(0.02)
	return page.draws - before


func _triangles(node: Node) -> int:
	var sum := 0
	# A hidden node draws nothing, and nothing under it.
	if node is Node3D and not (node as Node3D).visible:
		return 0
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		sum += (node as MeshInstance3D).mesh.get_faces().size() / 3
	if node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		var shown := many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
		sum += many.mesh.get_faces().size() / 3 * shown
	for child in node.get_children():
		sum += _triangles(child)
	return sum


func test_the_lot_is_what_the_host_told_this_phone() -> void:
	var lot := _lot("-3,lighthouse1x")
	eq([lot.free, lot.seat, lot.name, lot.points], [false, 2, "Mia", 7], "who")
	eq([lot.look.color, lot.look.hat], [1, "cap"], "look")
	eq(lot.entries.map(func(entry: PhoneLot.Entry) -> String: return entry.text()), ["-3", "lighthouse1x"], "floors")


## Parts 5 and 4: 1.19 + 0.656 + 9 * 0.656.
func test_the_house_stands_with_a_floor_for_every_game_and_the_toy_on_its_roof() -> void:
	var page := await _shown_lot("-3,boat2")
	check(page.view.get_node_or_null("Built/Lot0/House") != null, "the house")
	_stands_at(page, 7.75, "two floors")


func test_with_no_floors_the_toy_stands_on_its_foundation() -> void:
	var page := await _shown_lot("")
	eq(page.shown_lot().entries.size(), 0, "nothing won")
	_stands_at(page, 1.846, "bare")


## Nine floors of 3 parts each: 1.846 + 27 * 0.656. The old lawn told four and counted the rest.
func test_every_floor_is_told_and_built() -> void:
	var page := await _shown_lot("-1,-1,-1,-1,-1,-1,-1,-1,-1")
	_stands_at(page, 19.558, "nine floors")


## The page's own card says the name and the points once.
func test_nothing_is_written_on_the_phones_house() -> void:
	var page := await _shown_lot("-3")
	check(page.view.get_node_or_null("Built/Lot0/House") != null, "the house")
	eq(page.view.find_children("*", "Label", true, false).size(), 0, "labels")
	eq(page.view.find_children("*", "Label3D", true, false).size(), 0, "3D labels")


func test_the_page_is_never_empty_while_the_house_is_built() -> void:
	var page := await _page()
	page.show_lot(_lot("-3"))
	page.set_shown(true)
	check(not page.is_standing(), "not standing yet")
	var sky := page.get_node_or_null("LotSky") as ColorRect
	var lawn := page.get_node_or_null("LotLawn") as ColorRect
	check(sky != null and sky.visible and lawn != null and lawn.visible, "plain sky and lawn")
	check(not (page.get_node("LotShown") as Control).visible, "no picture of an unbuilt house")
	await _until_standing(page)
	check((page.get_node("LotShown") as Control).visible, "the picture once it stands")


## One piece a picture: the last piece alone shows the house.
func test_the_house_is_built_a_piece_a_picture() -> void:
	var page := await _page()
	page.show_lot(_lot(OLDER + "-3"))
	page.set_shown(true)
	var pieces := _left(page)
	check(pieces > 10, "%d pieces" % pieces)
	var longest := 0
	for i in pieces - 1:
		var from := Time.get_ticks_usec()
		TownState.run(page.view, 1)
		longest = maxi(longest, Time.get_ticks_usec() - from)
	check(not page.is_standing(), "not before the last piece")
	TownState.run(page.view, 1)
	check(page.is_standing(), "after the last")
	print("phone house longest piece %.1f ms of %d" % [longest / 1000.0, pieces])


func test_a_lot_put_away_is_out_of_the_tree_builds_and_draws_nothing() -> void:
	var page := await _page()
	page.set_shown(false)
	page.show_lot(_lot("-3"))
	for i in 5:
		await tree.process_frame
	check(not page.view.is_inside_tree(), "out of the tree")
	eq(page.view.get_node("Built").get_child_count(), 0, "nothing built")
	page.set_shown(true)
	await _until_standing(page)
	check(page.is_standing(), "built once shown")
	page.set_shown(false)
	check(not page.view.is_inside_tree(), "put away again")
	eq(_pictures(page, 10), 0, "drawings while put away")


func test_moving_prizes_are_drawn_every_other_picture() -> void:
	var page := await _shown_lot("-3")
	eq(_pictures(page, 10), 5, "drawings in 10 pictures")
	check(page.picture.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "never each picture")


func test_a_house_with_no_floors_is_drawn_once() -> void:
	var page := await _page()
	page.show_lot(_lot(""))
	page.set_shown(true)
	await _until_standing(page)
	check(page.draws > 0, "drawn at all")
	eq(_pictures(page, 10), 0, "drawings after")
	check(not page.is_processing(), "nothing steps")


## The prizes ease to rest over HousePaint.EASE_S (0.33 s); from then on nothing moves.
func test_a_still_street_is_not_drawn() -> void:
	var page := await _shown_lot("-3")
	HousePaint.hold(&"test")
	_pictures(page, 30)
	eq(_pictures(page, 10), 0, "drawings at rest")
	HousePaint.release(&"test")
	eq(_pictures(page, 10), 5, "drawings once it moves again")


## Eight floors of 5 parts: the five older than the newest three are 16.4 high, over the foundation's 1.19.
func test_the_camera_glides_once_from_the_foot_to_the_top() -> void:
	var page := await _shown_lot(EIGHT_THREES)
	var top := _camera_high(page)
	page.glide()
	var foot := _camera_high(page)
	check(absf(top - foot - 17.59) < NEAR, "starts %s under the top" % (top - foot))
	var draws := _pictures(page, 50)
	var half := _camera_high(page)
	check(half > foot + 1.0 and half < top - 1.0, "on its way after 1 s: %s" % half)
	check(draws <= 25, "%d drawings in 50 pictures" % draws)
	_pictures(page, 200)
	check(absf(_camera_high(page) - top) < NEAR, "ends at the top")


func test_a_glide_asked_before_the_house_stands_starts_when_it_does() -> void:
	var page := await _page()
	page.show_lot(_lot(EIGHT_THREES))
	page.glide()
	page.set_shown(true)
	await _until_standing(page)
	page.set_process(false)
	var foot := _camera_high(page)
	_pictures(page, 200)
	check(absf(_camera_high(page) - foot - 17.59) < NEAR, "from the foot: %s" % (_camera_high(page) - foot))


func test_a_champions_toy_wears_the_crown() -> void:
	var page := await _page()
	var lot := _lot("-3")
	lot.champion = true
	page.show_lot(lot)
	page.set_shown(true)
	await _until_standing(page)
	check(page.view.get_node_or_null("Built/Lot0/House") != null, "on its house")
	var crown := page.view.get_node_or_null("Built/Lot0/Toy/Crown") as Node3D
	check(crown != null and crown.is_visible_in_tree(), "the crown")


func test_the_richest_house_is_within_the_phones_triangles() -> void:
	for floors: String in [OLDER + "-3", OLDER + "dragon3", OLDER + "-3x", EIGHT_THREES]:
		var page := await _shown_lot(floors)
		var seen := _triangles(page.view)
		print("phone house triangles %d for %s" % [seen, floors])
		check(seen > 3000 and seen <= MOST_TRIANGLES, "%s: %d triangles" % [floors, seen])
		unmount()


## A stands, B is queued and partly built, then A is asked for again before B stands.
func test_back_to_the_standing_lot_before_the_next_one_stands_ends_with_it() -> void:
	var page := await _shown_lot("-3")
	page.show_lot(_lot("-3,boat2"))
	TownState.run(page.view, _left(page) - 1)
	page.show_lot(_lot("-3"))
	for i in PICTURES:
		if _left(page) == 0 and page.is_standing():
			break
		await tree.process_frame
	# 1.846 + 5 parts.
	_stands_at(page, 5.126, "one floor again")
