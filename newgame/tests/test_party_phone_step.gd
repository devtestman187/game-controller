## The phone's fall in step with the big screen's moment: its group of stars, the time it missed, what waits for the
## floor to land, and the "+" signs inside the safe area.
extends "res://tests/case.gd"

const Fall := preload("res://scripts/party/screens/phone_fall.gd")
const Moment := preload("res://scripts/house/house_moment.gd")


## The big screen's houses of these newest stars: the floor of house `i` leaves at `start` and not before.
func _starts_together(stars: Array[int], i: int, group: int) -> void:
	var doubles: Array[bool] = []
	doubles.resize(stars.size())
	var moment := Moment.new(stars, doubles)
	var start := Fall.new(stars[i], false, group).start_s()
	eq(moment.arrived(i, 0, start), 0.0, "%s house %d: not before %s" % [stars, i, start])
	check(moment.arrived(i, 0, start + 0.02) > 0.0, "%s house %d: moving just after %s" % [stars, i, start])


# 0.6 s of roof, then 1 s for each group of stars that somebody has: a star count nobody has takes no time.
func test_every_mix_of_stars_starts_with_the_big_screen() -> void:
	# [stars of the houses, the group of each]: by hand, the number of lower star counts present.
	var table: Array = [
		[[2], [0]], [[3, 3], [0, 0]], [[3, 1], [1, 0]], [[3, 2], [1, 0]], [[3, 2, 1], [2, 1, 0]],
		[[0, 2, 3], [0, 0, 1]],
	]
	for row: Array in table:
		var stars: Array[int] = []
		stars.assign(row[0])
		for i in stars.size():
			if stars[i] == 0:
				continue
			var group: int = row[1][i]
			eq(Moment.group_of(stars, stars[i]), group, "%s: house %d" % [stars, i])
			near(Fall.new(stars[i], false, group).start_s(), 0.6 + group, "%s: house %d" % [stars, i])
			_starts_together(stars, i, group)


func near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < 0.001, "%s: %s, not %s" % [what, got, want])
