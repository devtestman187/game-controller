## The player's name on the picking page: in the toy's card, under the toy, centered, on one line and large.
extends "res://tests/case.gd"

const LookPage := preload("res://scripts/party/screens/look_page.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Readability := preload("res://tests/readability.gd")

## Screen and safe area: an iPhone with 62 pt at both sides, two phones, a tablet and a TV.
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(640, 360), Rect2(0, 0, 640, 360)],
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## Ten of the widest letter: the longest name there is.
const WIDEST := "WWWWWWWWWW"
## The least the name's text may be, as a share of the safe height.
const LEAST_TEXT := 0.04

var page: LookPage


func unmount() -> void:
	super()
	page = null


func _open(words: String, screen: Array) -> void:
	var holder := Control.new()
	var paper := Parts.paper()
	var size_px: Vector2i = screen[0]
	paper.size = Vector2(size_px)
	holder.add_child(paper)
	page = LookPage.new()
	holder.add_child(page)
	await mount(holder, size_px)
	page.lay_out(screen[1])
	page.show_look(PlayerLook.new(2, "tuft"))
	page.show_name(words)
	await settle()


func _label() -> Label:
	return page.find_child("ToyName", true, false) as Label


func _box(node_name: String) -> Rect2:
	return (page.find_child(node_name, true, false) as Control).get_global_rect()


func test_the_name_stands_under_the_toy_and_follows_a_new_one() -> void:
	await _open("Mia", SCREENS[1])
	eq(_label().text, "Mia", "the name")
	page.show_name("Player 1")
	eq(_label().text, "Player 1", "the new name")


## A short name is as high as its strip; a tail like that of its "y" must keep off the card's frame.
func test_a_large_name_keeps_off_the_frame_below_it() -> void:
	for screen: Array in SCREENS:
		var size_px: Vector2i = screen[0]
		var safe: Rect2 = screen[1]
		await _open("Player 1", screen)
		var free := _box("ToyCard").end.y - _label().get_global_rect().end.y
		check(free >= 2 * Parts.edge_px(safe.size.y), "at %s: %s px under the name" % [size_px, free])
		unmount()


func test_the_longest_name_is_one_large_line_clear_of_the_toy_on_every_screen() -> void:
	for screen: Array in SCREENS:
		var size_px: Vector2i = screen[0]
		var safe: Rect2 = screen[1]
		await _open(WIDEST, screen)
		var at := "at %s" % size_px
		var label := _label()
		var px := label.get_theme_font_size("font_size")
		check(px >= safe.size.y * LEAST_TEXT, "%s: font %d under 4%% of %s" % [at, px, safe.size.y])
		var need := label.get_theme_font("font").get_string_size(WIDEST, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var box := label.get_global_rect()
		check(need.x <= box.size.x and need.y <= box.size.y + 0.5, "%s: cut: %s in %s" % [at, need, box.size])
		eq(label.get_line_count(), 1, at + ": lines")
		eq(label.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER, at + ": centered text")
		var card := _box("ToyCard")
		check(card.encloses(box), "%s: %s outside the card %s" % [at, box, card])
		check(absf(box.get_center().x - card.get_center().x) <= 1.0, at + ": centered in the card")
		var toy := _box("Toy")
		check(toy.end.y <= box.position.y + 0.5, "%s: the toy %s on the name %s" % [at, toy, box])
		check(card.encloses(toy), at + ": the toy in the card")
		for other: String in ["ChangeName", "TabColor", "TabHat", "Animal0", "Animal4", "Done"]:
			check(not _box(other).intersects(box), "%s: the name on %s" % [at, other])
		eq(Readability.check(page.get_parent(), Vector2(size_px)).faults, [] as Array[String], at)
		unmount()
