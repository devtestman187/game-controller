## What a player sees on a page of the evening: the words and buttons shown, the town with what is written on its
## houses, and the waiting until a town stands. The evening's pages and checks are in party_evening_case.gd.
extends "res://tests/party_whole_case.gd"

## What the town still has to build; the big screen's houses and a phone's lot both have one.
const Ahead := preload("res://scripts/town/town_ahead.gd")

const RewardHeadline := preload("res://scripts/party/screens/reward_headline.gd")

## A town is built a piece a frame; this is far more frames than any town has pieces.
const TOWN_FRAMES := 900
## The card tries some 24 sizes, 6 a frame; this is far more frames than that.
const CARD_FRAMES := 60


## Controls of this class that are on the page's own picture and not faded out.
func _controls(page: Page, type: String) -> Array[Control]:
	var out: Array[Control] = []
	for node: Node in page.find_children("*", type, true, false):
		var control := node as Control
		if control.is_visible_in_tree() and not control.is_queued_for_deletion() \
				and control.get_viewport() == page.get_viewport() and _alpha(control) > 0.5:
			out.append(control)
	return out


static func _alpha(item: CanvasItem) -> float:
	var alpha := item.self_modulate.a
	while item != null:
		alpha *= item.modulate.a
		item = item.get_parent() as CanvasItem
	return alpha


func _buttons(page: Page) -> Array[Button]:
	var out: Array[Button] = []
	for control in _controls(page, "Button"):
		out.append(control as Button)
	return out


## Every word on the page, the buttons' too; line breaks read as spaces.
func texts(page: Page) -> PackedStringArray:
	var out: PackedStringArray = []
	for control in _controls(page, "Label") + _controls(page, "Button"):
		var said := str(control.get("text")).replace("\n", " ")
		if said != "":
			out.append(said)
	return out


## The town a player sees on this page, or null: the big screen's own, or the picture of a phone's lot.
func town(page: Page) -> Node3D:
	for node: Node in page.find_children("Built", "Node3D", true, false):
		var built := node as Node3D
		if not built.is_visible_in_tree():
			continue
		var view := built.get_parent() as Node3D
		var picture := view.get_parent() as SubViewport
		if picture == null:
			return view
		var shown := picture.get_parent().get_node_or_null("LotShown") as Control
		if shown != null and shown.is_visible_in_tree():
			return view
	return null


## What is written on the houses, by lot: {name, points, away}. Empty while the town is not to be seen.
func cards(page: Page) -> Dictionary[int, Dictionary]:
	var out: Dictionary[int, Dictionary] = {}
	var view := town(page)
	if view == null:
		return out
	# What the town holds once it is on the screen. The veil over the signs is not asked: close up the moment hides
	# them on purpose (test_house_moment_show.gd).
	var signs := view.get_node("Over/Veil/Signs") as Control
	if not signs.visible or signs.modulate.a < 0.99:
		return out
	for child in signs.get_children():
		var card := child as Control
		if not card.visible or not String(card.name).begins_with("Writing"):
			continue
		var points := card.get_node("Count") as Label
		out[int(String(card.name).substr(7))] = {"name": (card.get_node("Name") as Label).text,
			"points": points.text if points.visible else "", "away": (card.get_node("Away") as Label).visible}
	return out


## Whether a toy in this page's town wears the crown: the champion's out on the street, or on the lot.
func _crowned(page: Page) -> bool:
	var view := town(page)
	if view == null:
		return false
	for path: String in ["Built/Champ0/Toy/Crown", "Built/Lot0/Toy/Crown"]:
		var crown := view.get_node_or_null(path) as Node3D
		if crown != null and crown.is_visible_in_tree():
			return true
	return false


## Waits, picture by picture, until the town's name cards are to be seen and nothing of it is left to build (a lot
## changes a piece a frame, so until then it may show what stood before).
func wait_for_town(page: Page, lots: int) -> void:
	for i in TOWN_FRAMES:
		if cards(page).size() == lots and _left_to_build(page) == 0:
			return
		tick(0)
		await tree.process_frame
	check(false, "the town with %d name cards came up" % lots)


## Waits, picture by picture, until the big screen's winners' card has found its size. It is searched in the card's own
## pictures, which pictures() does not give; a card that found none has no words, and the check after this says so.
func wait_for_card(at: String) -> void:
	var card := big.find_child("WonCard", true, false) as RewardHeadline
	for i in CARD_FRAMES:
		if not card.searching:
			break
		await tree.process_frame
	check(not card.searching, at + ": the winners' card found its size")
	# The page shows the card at the host's next step.
	tick(0)


func _left_to_build(page: Page) -> int:
	var ahead: Ahead = town(page).get("ahead")
	return ahead.left()
