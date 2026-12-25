## The pushing as it was before it ended early, word for word: it goes on until a round pushes nobody.
extends "res://scripts/race/race_spread.gd"


func _push(at: Array[Vector2], within: Array[Rect2]) -> void:
	rounds_run = 0
	var pushed := true
	while pushed and rounds_run < ROUNDS:
		rounds_run += 1
		pushed = false
		for i in at.size():
			at[i] = at[i].clamp(within[i].position, within[i].end)
		for i in at.size():
			for j in range(i + 1, at.size()):
				var between := at[j] - at[i]
				var far := between.length()
				if far >= APART:
					continue
				pushed = true
				var push := between.normalized() * (APART - far) / 2.0
				at[i] -= push
				at[j] += push
