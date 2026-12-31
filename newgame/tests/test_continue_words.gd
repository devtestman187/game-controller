## The word that leads on is "Continue" everywhere, and it fits its buttons and question on every screen, in the size
## the button had and never under the readability floor (docs/kid-readability.md).
extends "res://tests/case.gd"

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const GoOnPage := preload("res://scripts/party/screens/go_on_page.gd")

const WIDE_SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800),
	Vector2i(1920, 1080), Vector2i(2560, 1600)]
## The free room a button keeps at each side of its words, as a share of its width.
const SIDE_FREE := 0.06


## 14 px on a phone (under 500 px high), else 2.5 % of the screen's height.
func _floor_px(size: Vector2i) -> int:
	return 14 if size.y < 500 else ceili(size.y * 0.025)


func _fits(b: Button, rect: Rect2, share: float, size: Vector2i) -> void:
	var at := "%s %s" % [b.name, size]
	var px := b.get_theme_font_size("font_size")
	eq(px, int(size.y * share), at + " text size")
	check(px >= _floor_px(size), at + " under the floor")
	check(b.size.is_equal_approx(rect.size), "%s grew to %s from %s" % [at, b.size, rect.size])
	var words := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	check(words <= b.size.x * (1.0 - 2.0 * SIDE_FREE), "%s words %.0f px in %.0f px" % [at, words, b.size.x])


func test_the_word_is_continue() -> void:
	eq(Parts.onward_words(true), "Continue", "after the last game")
	eq(Parts.onward_words(false), "Next game", "before it")


func test_the_question_and_its_button_fit_every_screen() -> void:
	for size: Vector2i in WIDE_SIZES:
		var page := GoOnPage.new()
		await mount(page, size)
		var area := Rect2(Vector2.ZERO, size)
		page.lay_out(area)
		await settle()
		var go := page.find_child("GoOn", true, false) as Button
		eq(go.text, "Continue", "button")
		_fits(go, Parts.main_rect(area), Parts.MAIN_TEXT, size)
		var title := page.find_child("GoOnTitle", true, false) as Label
		eq(title.text, "Continue your party?", "question")
		# The question's share of the height (go_on_page.gd TITLE_TEXT): it did not have to shrink to fit.
		eq(title.get_theme_font_size("font_size"), int(size.y * 0.09), "%s question size" % [size])
		eq(title.get_line_count(), 1, "%s question lines" % [size])
		unmount()


## The goal and reward pages use the flat button's place, the phone's pages the main one.
func test_continue_fits_the_flat_and_the_main_button() -> void:
	for size: Vector2i in WIDE_SIZES:
		var area := Rect2(Vector2.ZERO, size)
		for row: Array in [[Parts.flat_rect(area), Parts.FLAT_TEXT], [Parts.main_rect(area), Parts.MAIN_TEXT]]:
			var b := Parts.main_button("GoOn", Parts.onward_words(true))
			await mount(b, size)
			Parts.place(b, row[0], row[1], area)
			await settle()
			eq(b.text, "Continue", "words")
			_fits(b, row[0], row[1], size)
			unmount()
