## The finale's fireworks as plain rules: how many burn when, how many sparks that is, and where in the free sky.
extends "res://tests/case.gd"

const Finale := preload("res://scripts/house/house_end_sky.gd")
const Burst := preload("res://scripts/house/house_end_burst.gd")

const SCREEN := Vector2(1920, 1080)
## A quarter of the screen's height wide.
const RADIUS := 135.0


func _alive(t: float) -> int:
	var out := 0
	for n in Finale.BURSTS:
		out += int(Finale.alive(n, t))
	return out


# The most sparks that can be in the picture at `t`: a burst on its way up is the rocket and its litter, an open
# one its two balls and the core of the pop.
func _sparks_at(t: float) -> int:
	var out := 0
	for n in Finale.BURSTS:
		out += (1 + Burst.LITTER_PER_ROCKET) * int(Finale.climbing(n, t))
		out += (Finale.OUTER + Finale.INNER + 1) * int(Finale.burning(n, t))
	return out


# A middle for each burst's ball, one after the other as the fireworks place them; none where there is no free sky.
func _spots(taken: Array[Rect2], winner_x: float, towers: Array[Rect2] = []) -> Array[Vector2]:
	var sky := Finale.free_sky(SCREEN, taken, RADIUS)
	var out: Array[Vector2] = []
	if sky.is_empty():
		return out
	for n in Finale.BURSTS:
		out.append(Finale.spot(sky, out, Vector2(winner_x, RADIUS), towers))
	return out


func test_two_or_three_bursts_are_up_at_every_half_second() -> void:
	# From 0.5 s after the crown sits to the finale's rockets.
	for half in range(1, 8):
		var t := half * 0.5
		var up := 0
		for n in Finale.FINALE_FROM:
			up += int(Finale.alive(n, t))
		check(up >= 2 and up <= 3, "%d bursts at %.1f s" % [up, t])


func test_the_last_second_is_a_finale_of_four_at_once() -> void:
	eq(Finale.BURSTS - Finale.FINALE_FROM, 4, "four in the finale")
	for n in range(Finale.FINALE_FROM, Finale.BURSTS):
		eq(Finale.opens_s(n), Finale.opens_s(Finale.FINALE_FROM), "open together")
	for t: float in [4.6, 5.0, 5.5, 5.9]:
		eq(_alive(t), 4, "at %.1f s" % t)


func test_the_show_takes_6_s() -> void:
	eq(Finale.LASTS_S, 6.0, "length")
	check(_alive(5.95) > 0, "still burning")
	eq(_alive(6.01), 0, "all out")


func test_no_more_than_three_openings_a_second() -> void:
	# WCAG 2.3.1; bursts that open at the same instant are one flash.
	var times: Dictionary[float, bool] = {}
	for n in Finale.BURSTS:
		times[Finale.opens_s(n)] = true
	for from: float in times:
		var near := times.keys().filter(func(o: float) -> bool: return o >= from and o <= from + 1.0)
		check(near.size() <= 3, "%d within 1 s of %.1f" % [near.size(), from])


func test_never_more_sparks_than_shape_races_show() -> void:
	# Shape Race at its fullest: balls of 116 and 46, of 100 and a ring of 46, 64 crackles, a ball of 96, one core.
	var most_there := 116 + 46 + 100 + 46 + 64 + 96 + 1
	var most := 0
	for step in 700:
		most = maxi(most, _sparks_at(step * 0.01))
	# The finale: four bursts of 88 and 28 sparks and a core each.
	eq(most, 4 * (88 + 28 + 1), "sparks at once")
	check(most <= most_there, "%d over %d" % [most, most_there])


func _taken() -> Array[Rect2]:
	# A title card, a corner button, four toys and the button at the foot.
	return [Rect2(460, 0, 1000, 160), Rect2(1560, 30, 320, 110), Rect2(500, 420, 150, 190),
		Rect2(780, 190, 150, 260), Rect2(1060, 520, 150, 190), Rect2(1340, 300, 150, 190),
		Rect2(1540, 930, 360, 120)]


func _check_spots(spots: Array[Vector2], radius: float) -> void:
	eq(spots.size(), Finale.BURSTS, "a place for each")
	for at in spots:
		check(at.x >= radius and at.x <= SCREEN.x - radius and at.y >= radius, "on the screen: %s" % at)
		for box in _taken():
			check(at.distance_to(at.clamp(box.position, box.end)) >= radius, "%s is behind %s" % [at, box])


func test_every_burst_is_in_free_sky_left_and_right_of_the_winner() -> void:
	var spots := _spots(_taken(), 855.0)
	_check_spots(spots, RADIUS)
	if spots.size() != Finale.BURSTS:
		return
	for n in spots.size():
		eq(spots[n].x < 855.0, n % 2 == 0, "burst %d: left and right by turns" % n)
	# Four at once are four places, not one heap.
	for a in range(Finale.FINALE_FROM, Finale.BURSTS):
		for b in range(a + 1, Finale.BURSTS):
			check(spots[a].distance_to(spots[b]) >= RADIUS, "finale %d and %d apart" % [a, b])


func test_a_burst_keeps_clear_of_the_towers_where_there_is_room() -> void:
	# Two towers, just where a burst would like to open: 3 radii left and right of the winner is x 555 and 1365.
	var towers: Array[Rect2] = [Rect2(480, 250, 200, 830), Rect2(1270, 250, 200, 830)]
	var spots := _spots([] as Array[Rect2], 960.0, towers)
	eq(spots.size(), Finale.BURSTS, "a place for each")
	for at in spots:
		for box in towers:
			check(at.distance_to(at.clamp(box.position, box.end)) >= RADIUS, "%s is behind the tower %s" % [at, box])


func test_with_no_sky_on_one_side_the_other_takes_all() -> void:
	var taken := _taken()
	taken.append(Rect2(0, 0, 855, 1080))
	var spots := _spots(taken, 855.0)
	eq(spots.size(), Finale.BURSTS, "a place for each")
	for at in spots:
		check(at.x >= 855.0 + RADIUS, "right of the wall: %s" % at)


func test_a_sky_with_no_room_has_no_burst() -> void:
	eq(_spots([Rect2(0, 0, 1920, 1080)] as Array[Rect2], 960.0).size(), 0, "none")
