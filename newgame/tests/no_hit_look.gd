## The hit look switched off, for the fixtures: they record where cars are seen without a hit. A driven race can put real
## bumps between computer cars, and those would lean a car in the picture; test_race_hit_view covers the hit itself. The
## race still runs through the poses, which now hand every bump to this look and keep none.
extends "res://scripts/race/race_hit_look.gd"


func update(_sim: RallySim, _events: Array[RallySimEvent], _time_s: float) -> void:
	pass
