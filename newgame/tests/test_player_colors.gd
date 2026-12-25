## The three sets of 8 player colors: their values, the set in use, and how far apart any two colors stay under
## protan, deutan and tritan color blindness and to normal eyes.
extends "res://tests/case.gd"

const Vision := preload("res://tests/color_vision.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")

const NAMES: Array[String] = ["blue", "orange", "purple", "teal", "pink", "yellow", "red", "green"]
## The three lines of the job (the color help's "The colors"), by set number.
const WANT: Array[Array] = [
	["3096f9", "e78e1f", "8034a4", "1d8675", "fb31b0", "f3c704", "b21f07", "82eba0"],
	["4199fe", "db7600", "754cc2", "23eefc", "e85ea0", "fdfb40", "c02534", "78d987"],
	["2f99f3", "fca44c", "a15dc5", "027569", "ef378d", "f6ec5b", "a2050d", "4df286"]]
## The least OKLab distance between two players' colors, by set and by how they are seen (the job's limits).
const LEAST: Array[Dictionary] = [
	{"normal": 0.13, "protan": 0.11, "deutan": 0.11, "tritan": 0.11},
	{"normal": 0.13, "protan": 0.14, "deutan": 0.14},
	{"normal": 0.13, "tritan": 0.17}]


func test_each_set_has_the_jobs_colors() -> void:
	for set_number in WANT.size():
		PlayerColors.use(set_number)
		for i in NAMES.size():
			eq(PlayerColors.of(i).to_html(false), WANT[set_number][i], "set %d, %s" % [set_number, NAMES[i]])


func test_the_set_in_use_follows_use() -> void:
	eq(PlayerColors.active(), 0, "at first")
	PlayerColors.use(2)
	eq(PlayerColors.active(), 2, "after use(2)")
	eq(PlayerColors.of(0).to_html(false), "2f99f3", "blue in the blue-yellow set")
	PlayerColors.use(0)
	eq(PlayerColors.of(0).to_html(false), "3096f9", "back to everyone")


func test_a_number_that_is_no_set_means_everyone() -> void:
	for wrong: int in [-1, 3, 99]:
		PlayerColors.use(1)
		PlayerColors.use(wrong)
		eq(PlayerColors.active(), 0, "after use(%d)" % wrong)


func test_all_gives_the_eight_colors_of_the_set_in_use() -> void:
	PlayerColors.use(1)
	var got: Array[String] = []
	for color in PlayerColors.all():
		got.append(color.to_html(false))
	var want: Array[String] = []
	want.assign(WANT[1])
	eq(got, want, "red-green")


func test_every_pair_of_each_set_keeps_the_jobs_least_distance() -> void:
	var measured := 0
	for set_number in LEAST.size():
		PlayerColors.use(set_number)
		for kind: String in LEAST[set_number]:
			for i in NAMES.size():
				for j in range(i + 1, NAMES.size()):
					measured += 1
					_check_pair(set_number, kind, Vector2i(i, j))
	# 28 pairs, seen four ways for everyone, three for red-green and two for blue-yellow.
	eq(measured, 252, "pairs measured")


func _check_pair(set_number: int, kind: String, pair: Vector2i) -> void:
	var a := PlayerColors.of(pair.x)
	var b := PlayerColors.of(pair.y)
	if kind != "normal":
		a = Vision.seen(a, kind)
		b = Vision.seen(b, kind)
	var apart := Colors.distance(a, b)
	var least: float = LEAST[set_number][kind]
	check(apart >= least, "set %d %s %s-%s: %.4f apart, needs %.2f" % [set_number, kind, NAMES[pair.x],
		NAMES[pair.y], apart, least])


## A pure red is the first column of each matrix, cut to 0..1 and put back on the sRGB curve, by hand:
## protan (0.152286, 0.114503, -0.003882) is (109, 95, 0); deutan (0.367322, 0.280085, -0.011820) is (163, 144, 0);
## tritan (1.255528, -0.078411, 0.004733) is (255, 0, 15).
func test_a_pure_red_as_each_kind_sees_it() -> void:
	var want: Dictionary[String, String] = {"protan": "6d5f00", "deutan": "a39000", "tritan": "ff000f"}
	for kind: String in want:
		eq(Vision.seen(Color.html("#ff0000"), kind).to_html(false), want[kind], kind + " red")


## Every row of the three matrices adds to 1, so no kind changes a gray.
func test_white_and_gray_stay_as_they_are() -> void:
	for kind in Vision.KINDS:
		for gray: String in ["ffffff", "808080", "000000"]:
			eq(Vision.seen(Color.html(gray), kind).to_html(false), gray, "%s %s" % [kind, gray])


## By hand. Red #d63031 is linear (0.672443, 0.029557, 0.030713), green #7cc242 (0.201556, 0.539480, 0.054480). Through
## the deutan matrix and back on the curve they are (141, 126, 42) and (192, 174, 77). Their OKLab values are
## (0.590575, -0.016261, 0.102784) and (0.747130, -0.018388, 0.117688): 0.1573 apart.
func test_red_and_green_to_a_deutan_are_as_worked_by_hand() -> void:
	var red := Vision.seen(Color.html("#d63031"), "deutan")
	var green := Vision.seen(Color.html("#7cc242"), "deutan")
	var apart := Colors.distance(red, green)
	check(absf(apart - 0.1573) < 0.001, "red to green, deutan: got %.4f, want 0.1573" % apart)
