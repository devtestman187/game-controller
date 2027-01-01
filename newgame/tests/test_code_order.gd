## The folders of scripts/ use each other one way only, and the game uses no trial. Each check is proven on planted text:
## order.txt has one import a line, and after it "bad" when the order forbids it or "trial" when it brings a trial in.
extends "res://tests/case.gd"

const Order := preload("res://tests/code_order.gd")
const CodeText := preload("res://tests/code_text.gd")
const Known := preload("res://tests/known_habits.gd")
const SCRIPT := "res://scripts/%s.gd"


## The planted imports as scripts, and those that must be reported with this word.
func _planted(word: String, want: Array[String]) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for line in CodeText.planted("order.txt").split("\n", false):
		var parts := line.split(" ", false)
		if parts.is_empty():
			continue
		var from := SCRIPT % parts[0]
		var to := SCRIPT % parts[1]
		out[from] = "const Other := preload(\"%s\")\n" % to
		if parts.size() > 2 and parts[2] == word:
			want.append("%s -> %s" % [from, to])
	return out


func test_the_folders_use_each_other_one_way_only() -> void:
	eq(Known.changes(Order.against_the_order(CodeText.game()), Known.AGAINST_THE_ORDER), [] as Array[String],
		"imports against the order")


## rally <- race <- join <- party <- party/screens, and shape beside race.
func test_an_import_against_the_order_is_reported() -> void:
	var want: Array[String] = []
	var planted := _planted("bad", want)
	eq(want.size(), 6, "planted ones that are bad")
	eq(Order.against_the_order(planted), want, "against the order")


func test_the_game_uses_no_trial_and_no_speed_test() -> void:
	eq(Known.changes(Order.using_trials(CodeText.game()), Known.USING_TRIALS), [] as Array[String],
		"trials in the game")


## speed_kit.gd is no trial: it is the game's own material kit. A trial may use another.
func test_a_trial_in_the_game_is_reported() -> void:
	var want: Array[String] = []
	var planted := _planted("trial", want)
	eq(want.size(), 5, "planted ones that bring a trial")
	eq(Order.using_trials(planted), want, "trials")
