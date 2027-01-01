## One sentence the hosts can say: whose it is and what it says, and the color it names, if it names one. Its slug is
## the name of its recordings: the words small and joined with "-", marks dropped.
extends RefCounted

## In the place of the color's word.
const COLOR_MARK := "{color}"
const NO_COLOR := -1
## By color number, as player_colors.gd has them.
const COLOR_WORDS: Array[String] = ["blue", "orange", "purple", "teal", "pink", "yellow", "red", "green"]

## The voice and the words, "man-{color}-wins".
var words: String
var color: int


func _init(line_words: String, color_number := NO_COLOR) -> void:
	words = line_words
	color = color_number


func names_a_color() -> bool:
	return color != NO_COLOR


func slug() -> String:
	return words.replace(COLOR_MARK, COLOR_WORDS[color]) if names_a_color() else words
