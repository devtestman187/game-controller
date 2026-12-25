## A phone's own lot: made from what the host told this phone, built a piece a picture, not built or drawn while the
## player steers, drawn no more once it stands, and light enough for a phone.
extends "res://tests/case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const Message := preload("res://scripts/join/message.gd")
const TownState := preload("res://tests/town_state.gd")

const SCREEN := Vector2i(832, 300)
## The job's limit for the town on a phone.
const MOST_TRIANGLES := 29000
## Far more pictures than one lot's steps.
const PICTURES := 400


func _lot(count: int, won: String) -> PhoneLot.ViewLot:
	# Seat 2 (color 1) with a cap, called Mia, 7 points.
	var told := Message.lot(count, won) if count > 0 else null
	# "TWlh" is Mia in the wire's base64.
	return PhoneLot.lot_of(Message.looks(1, "cap", ""), 2, "TWlh", 7, told)


func _shown_lot(lot: PhoneLot.ViewLot) -> PhoneLot:
	var page := PhoneLot.new()
	await mount(page, SCREEN)
	page.size = Vector2(SCREEN)
	page.show_lot(lot)
	page.set_shown(true)
	await _until_standing(page)
	return page


func _until_standing(page: PhoneLot) -> void:
	for i in PICTURES:
		if page.is_standing():
			return
		await tree.process_frame


func _triangles(node: Node) -> int:
	var sum := 0
	# A hidden node draws nothing, and nothing under it.
	if node is Node3D and not (node as Node3D).visible:
		return 0
	if node is MeshInstance3D:
		sum += (node as MeshInstance3D).mesh.get_faces().size() / 3
	if node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		var shown := many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
		sum += many.mesh.get_faces().size() / 3 * shown
	for child in node.get_children():
		sum += _triangles(child)
	return sum


func test_the_lot_is_what_the_host_told_this_phone() -> void:
	var lot := _lot(2, "cup,statue:house")
	eq([lot.free, lot.seat, lot.name, lot.points], [false, 2, "Mia", 7], "who")
	eq([lot.look.color, lot.look.hat], [1, "cap"], "look")
	eq(lot.rewards.map(func(r: PhoneLot.ViewLot.Reward) -> String: return r.text()), ["cup", "statue:house"], "won")


func test_a_phone_with_nothing_won_has_an_empty_lot() -> void:
	var lot := _lot(0, "")
	eq([lot.free, lot.rewards.size()], [false, 0], "taken, nothing won")


## 9 won and the newest 4 told: the other 5 are only counted, by the "+5" sign.
func test_the_rewards_not_told_are_counted_on_the_lot() -> void:
	var page := await _shown_lot(_lot(9, "cup,car,statue:house,cup"))
	eq(_lot(9, "cup,car,statue:house,cup").rewards.size(), 9, "all counted")
	var more := page.view.signs.get_node_or_null("More0/Text") as Label
	eq(more.text if more != null else "", "+5", "the sign")


## The page's own card says the name and points once; the lot's small card is never seen on a phone.
func test_the_lot_stands_with_its_toy_and_no_small_card() -> void:
	var page := await _shown_lot(_lot(1, "cup"))
	check(page.is_standing(), "standing")
	check(page.view.get_node_or_null("Built/Lot0/Toy") != null, "the toy")
	var card := page.view.signs.get_node_or_null("Card0") as Control
	check(card == null or not card.visible, "no small card")
	page.show_lot(_lot(2, "cup,car"))
	await _until_standing(page)
	check(card == null or not card.visible, "none after the lot changed")


func test_a_lot_put_away_is_out_of_the_tree_and_builds_nothing() -> void:
	var page := PhoneLot.new()
	await mount(page, SCREEN)
	page.size = Vector2(SCREEN)
	page.set_shown(false)
	page.show_lot(_lot(1, "cup"))
	for i in 5:
		await tree.process_frame
	check(not page.view.is_inside_tree(), "out of the tree")
	eq(page.view.get_node("Built").get_child_count(), 0, "nothing built")
	page.set_shown(true)
	await _until_standing(page)
	check(page.is_standing(), "built once shown")
	page.set_shown(false)
	check(not page.view.is_inside_tree(), "put away again")


func test_a_still_lot_is_not_drawn_again() -> void:
	var page := await _shown_lot(_lot(1, "cup"))
	check(page.picture.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "not drawn each picture")
	var drawn := page.draws
	check(drawn > 0, "drawn at all")
	page.show_lot(_lot(1, "cup"))
	for i in 5:
		await tree.process_frame
	eq(page.draws, drawn, "the same lot draws nothing new")
	page.show_lot(_lot(2, "cup,car"))
	await _until_standing(page)
	check(page.draws > drawn, "a new reward is drawn")


func test_the_richest_lot_is_within_the_phones_triangles() -> void:
	for won: String in ["cup,cup,cup,cup", "car,car,car,car",
			"statue:house,statue:house,statue:house,statue:house", "statue:dragon,statue:castle,statue:train,car"]:
		var page := await _shown_lot(_lot(12, won))
		var seen := _triangles(page.view)
		print("phone lot triangles %d for %s" % [seen, won])
		check(seen > 0 and seen <= MOST_TRIANGLES, "%s: %d triangles" % [won, seen])
		unmount()


## A stands, B is queued and partly built, then A is asked for again before B stands.
func test_back_to_the_standing_lot_before_the_next_one_stands_ends_with_it() -> void:
	var page := await _shown_lot(_lot(1, "cup"))
	page.show_lot(_lot(2, "cup,car"))
	TownState.run(page.view, page.view.ahead.left() - 1)
	page.show_lot(_lot(1, "cup"))
	for i in PICTURES:
		if page.view.ahead.left() == 0 and page.is_standing():
			break
		await tree.process_frame
	var fresh := await _shown_lot(_lot(1, "cup"))
	eq(TownState.differences(TownState.of(page.view), TownState.of(fresh.view)), [] as Array[String], "the lot with one cup")
