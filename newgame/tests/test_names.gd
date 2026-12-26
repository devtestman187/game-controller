## A player's name: what is allowed (plan, "Messages", Names), the names to pick from (plan, "Words (owner)") and the
## number a double gets.
extends "res://tests/case.gd"

const Names := preload("res://scripts/party/party_names.gd")


func _takes(name: String) -> void:
	eq(Names.clean(name), name, "allowed name kept as it is")


func _refuses(text: String, why: String) -> void:
	eq(Names.clean(text), "", "refused: " + why)


## Without a name a player is "Player N"; with no number known, "Player".
func test_the_name_without_a_name_is_player_and_the_number() -> void:
	for pair: Array in [[0, "Player"], [1, "Player 1"], [8, "Player 8"], [99, "Player 99"]]:
		eq(Names.nameless(pair[0]), pair[1], "number %d" % pair[0])
		_takes(pair[1])


func test_letters_with_accents_are_allowed() -> void:
	for name: String in ["Zoë", "José", "Åsa", "Łukasz", "François", "Šárka", "ÀÖØÞßöøÿ", "Œ Žiž", "Noël"]:
		_takes(name)


func test_a_letter_the_title_font_lacks_is_refused() -> void:
	# Z with a dot, c with acute, r with caron, s with comma: Nunito has them, Fredoka does not.
	for name: String in ["Żaneta", "Ivić", "Dvořák", "Ștefan"]:
		_refuses(name, "a letter one font lacks")


func test_digits_space_hyphen_and_apostrophe_are_allowed() -> void:
	for name: String in ["R2 D2", "Mary-Jane", "O'Neil", "0123456789"]:
		_takes(name)


func test_other_signs_are_refused() -> void:
	# U+00D7 and U+00F7 sit among the accented letters but are signs, not letters.
	for sign: String in [".", "!", "_", "<", "/", "\\", "\"", "@", "×", "÷"]:
		_refuses("a" + sign, "a sign")


## The curly apostrophe (U+2019) is what an iPhone types by itself. It becomes the straight one (U+0027) before the
## checks, so it is allowed; the opening single quote (U+2018) is not an apostrophe and stays refused.
func test_a_curly_apostrophe_becomes_a_straight_one() -> void:
	eq(Names.clean("O\u2019Neil"), "O'Neil", "curly apostrophe made straight")
	eq(Names.clean(" d\u2019Arc "), "d'Arc", "curly apostrophe made straight, spaces trimmed")
	eq(Names.clean("\u2019"), "'", "a name that is only the apostrophe")
	_refuses("a\u2018b", "the opening single quote is not an apostrophe")


func test_letters_of_other_alphabets_and_pictures_are_refused() -> void:
	for other: String in ["א", "Я", "Ω", "中", "Ａ", "\U01F600"]:
		_refuses("a" + other, "not a Latin letter")


func test_control_characters_are_refused_even_at_the_ends() -> void:
	for control: String in ["\t", "\n", "\r", "\u007f", "\u0085"]:
		_refuses("Leo" + control, "control character at the end")
		_refuses(control + "Leo", "control character at the start")
		_refuses("Le" + control + "o", "control character inside")


func test_a_loose_accent_mark_is_refused() -> void:
	_refuses("Zoe\u0308", "combining mark")


func test_spaces_around_a_name_are_trimmed() -> void:
	eq(Names.clean("  Leo  "), "Leo", "trimmed")
	# 10 letters between spaces: the length counts after the trim.
	eq(Names.clean(" Abcdefghij "), "Abcdefghij", "10 characters after trimming")


func test_length_is_1_to_10_characters() -> void:
	_takes("A")
	_takes("Abcdefghij")
	# 10 letters of two bytes each are still 10 characters.
	_takes("ëëëëëëëëëë")
	_refuses("", "empty")
	_refuses("   ", "only spaces")
	_refuses("Abcdefghijk", "11 characters")


func test_a_free_name_gets_no_number() -> void:
	var none: Array[String] = []
	eq(Names.unique("Leo", none), "Leo", "alone")
	var others: Array[String] = ["Mia", "Leon"]
	eq(Names.unique("Leo", others), "Leo", "nobody has it")


func test_a_double_is_found_without_case_and_gets_2() -> void:
	var others: Array[String] = ["LEO"]
	eq(Names.unique("leo", others), "leo 2", "second Leo")
	var accented: Array[String] = ["ZOË"]
	eq(Names.unique("zoë", accented), "zoë 2", "accented capitals")


func test_a_taken_number_gives_the_next() -> void:
	var others: Array[String] = ["Leo", "leo 2", "Leo 3"]
	eq(Names.unique("Leo", others), "Leo 4", "2 and 3 taken")


func test_a_long_double_is_cut_to_8_before_the_number() -> void:
	var others: Array[String] = ["Abcdefghij"]
	eq(Names.unique("Abcdefghij", others), "Abcdefgh 2", "8 letters and the number")
	# "Abcdefg " would leave two spaces before the number.
	var spaced: Array[String] = ["Abcdefg hi"]
	eq(Names.unique("Abcdefg hi", spaced), "Abcdefg 2", "cut at a space")


func test_two_long_names_with_the_same_start_share_the_numbers() -> void:
	var others: Array[String] = ["Abcdefghij", "Abcdefgh 2"]
	eq(Names.unique("Abcdefghij", others), "Abcdefgh 3", "2 taken after the cut")


func test_eight_players_of_one_name_get_1_to_8() -> void:
	var given: Array[String] = []
	for i in 8:
		given.append(Names.unique("Leo", given))
	var want: Array[String] = ["Leo", "Leo 2", "Leo 3", "Leo 4", "Leo 5", "Leo 6", "Leo 7", "Leo 8"]
	eq(given, want, "names of 8 players")
