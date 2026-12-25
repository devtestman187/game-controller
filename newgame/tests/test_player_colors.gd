## The 8 player colors under protan, deutan and tritan color blindness: every pair's distance, and the pairs that are
## too alike today.
extends "res://tests/case.gd"

const Vision := preload("res://tests/color_vision.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")

## The least OKLab distance between two players' colors as any kind sees them. CSS Color Module 4 takes 0.02 in OKLab
## as the just noticeable difference, for patches side by side; cars are small, move and stand apart, so four times that
## is asked (a choice, not a published limit). The puzzle checker asks the same of two different pieces.
const LEAST := 0.08
const NAMES: Array[String] = ["blue", "orange", "purple", "teal", "pink", "yellow", "red", "green"]
## Pairs under LEAST today, with their measured distance. THEY ARE TOO ALIKE: this is the recorded state, not a pass.
## The colors are the owner's to change. A pair not listed here, or a listed one that gets worse, fails; a listed pair
## that reaches LEAST fails too, so that its row is taken out.
const TOO_ALIKE: Dictionary[String, float] = {
	"protan yellow-green": 0.0459,
	"deutan blue-purple": 0.0366,
	"deutan orange-green": 0.0269,
	"deutan teal-pink": 0.0219,
	"tritan blue-teal": 0.0459,
	"tritan pink-red": 0.0658,
}
## A recorded distance is written to 4 places.
const WORSE_BY := 0.0005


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


func test_every_pair_keeps_the_least_distance_or_is_recorded() -> void:
	eq(PlayerColors.COLORS.size(), NAMES.size(), "player colors")
	var measured := 0
	for kind in Vision.KINDS:
		for i in NAMES.size():
			for j in range(i + 1, NAMES.size()):
				measured += 1
				_check_pair(kind, i, j)
	# 8 colors make 28 pairs, seen three ways.
	eq(measured, 84, "pairs measured")


func _check_pair(kind: String, i: int, j: int) -> void:
	var key := "%s %s-%s" % [kind, NAMES[i], NAMES[j]]
	var apart := Colors.distance(Vision.seen(PlayerColors.COLORS[i], kind), Vision.seen(PlayerColors.COLORS[j], kind))
	if not TOO_ALIKE.has(key):
		check(apart >= LEAST, "%s: %.4f apart, needs %.2f" % [key, apart, LEAST])
		return
	check(apart >= TOO_ALIKE[key] - WORSE_BY, "%s got worse: %.4f, was %.4f" % [key, apart, TOO_ALIKE[key]])
	check(apart < LEAST, "%s is now %.4f apart: take its row out of TOO_ALIKE" % [key, apart])
