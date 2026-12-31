## The two font files are read once and stay: a page built while nothing else showed text read them again, 3 to 5 ms.
extends "res://tests/case.gd"

const Style := preload("res://scripts/style.gd")

const FILES: Array[String] = ["res://assets/fonts/fredoka/Fredoka-Variable.ttf",
	"res://assets/fonts/nunito/Nunito-Variable.ttf"]


func test_a_font_file_stays_when_no_text_uses_it() -> void:
	Style.title_font()
	Style.number_font()
	for file in FILES:
		check(ResourceLoader.has_cached(file), "%s is still held" % file.get_file())


func test_two_texts_share_one_font_file() -> void:
	var one := Style.title_font() as FontVariation
	var other := Style.title_font() as FontVariation
	check(one.base_font == other.base_font, "one file for both")
	check(one != other, "each text may still change its own")
