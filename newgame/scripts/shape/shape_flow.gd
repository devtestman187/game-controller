## Which screen of the Shape Race play loop shows, and the 3-2-1 before a round. It knows no nodes and no clock: the
## caller gives the step time.
extends RefCounted

const Constants := preload("res://scripts/shape/shape_constants.gd")

## ENDING is between the finished picture and the end card (shape_finale.gd times it).
## TUNE is the sliders page, reached from the choice.
enum Screen { CHOOSE, COUNT, PLAY, ENDING, END, TUNE }

const COUNT_FROM := 3
## One number of the count, today's countdown pace.
const NUMBER_S := 1.0

var screen: Screen = Screen.CHOOSE

var _count_left_s: float = 0.0


func count_down() -> void:
	screen = Screen.COUNT
	_count_left_s = COUNT_FROM * NUMBER_S


## True on the one step that ends the count and starts the play. A stall counts as one short step, as in the round,
## so that no number is skipped.
func step(dt_s: float) -> bool:
	if screen != Screen.COUNT:
		return false
	_count_left_s -= clampf(dt_s, 0.0, Constants.MAX_STEP_S)
	if _count_left_s > 0.0:
		return false
	play()
	return true


func number() -> int:
	return ceili(_count_left_s / NUMBER_S)


func play() -> void:
	screen = Screen.PLAY


func celebrate() -> void:
	screen = Screen.ENDING


func finish() -> void:
	screen = Screen.END


func choose() -> void:
	screen = Screen.CHOOSE


func tune() -> void:
	screen = Screen.TUNE
