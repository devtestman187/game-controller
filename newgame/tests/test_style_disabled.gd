## The greyed button (Again with no phone in): its box must tell it from a live button, and its text must still read at
## 4.5:1 on the paper for a reader of 6. The numbers are the owner's readability floor and the card's own colors.
extends "res://tests/case.gd"

const Style := preload("res://scripts/style.gd")
const Readability := preload("res://tests/readability.gd")

const SCREEN := Vector2i(956, 440)
const PAPER := Color("fff6e4")
const INK := Color("241c3a")
const CORNER_PX := 16
const BORDER_PX := 2
const TEXT_PX := 24


func _greyed() -> Button:
	var b := Style.button("Again")
	b.disabled = true
	b.position = Vector2(100, 150)
	b.size = Vector2(300, 80)
	b.add_theme_font_size_override("font_size", TEXT_PX)
	return b


func _on_paper(b: Button) -> Control:
	var stage := Control.new()
	stage.size = Vector2(SCREEN)
	var paper := ColorRect.new()
	paper.color = PAPER
	paper.size = Vector2(SCREEN)
	stage.add_child(paper)
	stage.add_child(b)
	return stage


# Contrast ratio of two colors, by the WCAG formula; the luminance comes from the readability check's own helper.
func _ratio(a: Color, b: Color) -> float:
	var hi := maxf(Readability._lum(a), Readability._lum(b))
	var lo := minf(Readability._lum(a), Readability._lum(b))
	return (hi + 0.05) / (lo + 0.05)


func test_greyed_text_reads_at_4_5_to_1_on_paper() -> void:
	var stage := _on_paper(_greyed())
	await mount(stage, SCREEN)
	var result: Dictionary = Readability.check(stage, Vector2(SCREEN))
	eq(result.seen, 1, "texts the readability check looked at")
	eq(result.faults, [] as Array[String], "readability faults on the greyed button")


func test_greyed_box_is_paper_with_a_thin_border_and_the_same_corners() -> void:
	var box := _greyed().get_theme_stylebox("disabled") as StyleBoxFlat
	eq(box.bg_color, PAPER, "greyed box fill")
	eq(box.border_width_left, BORDER_PX, "greyed box border width")
	eq(box.corner_radius_top_left, CORNER_PX, "greyed box corner radius")


func test_greyed_box_differs_from_the_live_box() -> void:
	var b := _greyed()
	var box := b.get_theme_stylebox("disabled") as StyleBoxFlat
	var live := b.get_theme_stylebox("normal") as StyleBoxFlat
	check(box.bg_color != live.bg_color, "greyed fill is the live fill %s" % live.bg_color)
	check(box.border_color != live.border_color, "greyed border is the live border %s" % live.border_color)


func test_greyed_text_is_one_grey_and_weaker_than_ink() -> void:
	var text := _greyed().get_theme_color("font_disabled_color")
	check(text.r == text.g and text.g == text.b, "greyed text is not one grey: %s" % text)
	check(text.a == 1.0, "greyed text is see-through: alpha %s" % text.a)
	check(_ratio(text, PAPER) * 2.0 < _ratio(INK, PAPER),
		"greyed text %s is not clearly weaker than ink" % text)


func test_greyed_text_differs_from_the_live_text() -> void:
	var b := _greyed()
	check(b.get_theme_color("font_disabled_color") != b.get_theme_color("font_color"),
		"greyed text is the live text color")
