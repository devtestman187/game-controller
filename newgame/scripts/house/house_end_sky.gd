## The finale's fireworks as plain times and places: which of the nine bursts is up when, how many sparks that is, and
## where each one opens in the sky that is free. Times are seconds since the crown sat.
extends RefCounted

## A burst's rocket climbs this long before it opens.
const CLIMB_S := 0.6
## When each burst opens and how long its ball burns. The first five come one after the other, so that two or three are
## up at different stages; the last four open together.
const OPENS_S: Array[float] = [0.6, 1.0, 1.9, 3.1, 3.5, 4.5, 4.5, 4.5, 4.5]
const LIVES_S: Array[float] = [1.9, 1.9, 1.9, 1.1, 1.0, 1.5, 1.5, 1.5, 1.5]
const BURSTS := 9
## The first of the four.
const FINALE_FROM := 5
## The last spark is out.
const LASTS_S := 6.0
## One burst's sparks: its ball, the smaller ball in it and the core of the pop; on the way up, the rocket and its
## litter. At most four balls are up, under what Shape Race's show has at once.
const OUTER := 88
const INNER := 28
const CLIMBING := 27
const BURNING := OUTER + INNER + 1
## Times are sums and differences of tenths: this much is the same instant.
const SAME_S := 0.001
## The sky is searched in steps of this share of a burst's radius, down to this share of the screen's height.
const GRID := 0.25
const SKY_DOWN_TO := 0.55
## A ball stays this far inside the screen's edges.
const EDGE_PX := 2.0
## A burst likes to open this many radii left or right of the winner, high up, and away from the others that are up.
const ASIDE := 3.0
const ASIDE_PULL := 0.2
const HIGH_PULL := 0.3
## A ball behind a tower at all weighs this much, and each pixel of it more: any place beside the towers wins.
const HIDDEN_AT_ALL := 2000.0
const HIDDEN_PULL := 10.0
## Farther from the others than this many radii is no better.
const APART := 3.0


static func opens_s(n: int) -> float:
	return OPENS_S[n]


static func climbing(n: int, t: float) -> bool:
	return t >= OPENS_S[n] - CLIMB_S - SAME_S and t < OPENS_S[n] - SAME_S


static func burning(n: int, t: float) -> bool:
	return t >= OPENS_S[n] - SAME_S and t < OPENS_S[n] + LIVES_S[n] - SAME_S


static func alive(n: int, t: float) -> bool:
	return climbing(n, t) or burning(n, t)


## The most sparks that can be in the picture at `t`.
static func sparks_at(t: float) -> int:
	var out := 0
	for n in BURSTS:
		out += CLIMBING * int(climbing(n, t)) + BURNING * int(burning(n, t))
	return out


## A middle for each burst's ball of this radius, in the screen's pixels: on the screen and behind nothing in `taken`,
## left and right of the winner by turns while both sides have room. Behind a tower only where there is no room beside
## them: the burst would be half hidden. Empty where there is no free sky at all.
static func spots(screen: Vector2, taken: Array[Rect2], winner_x: float, radius: float,
		towers: Array[Rect2] = []) -> Array[Vector2]:
	var sky := free_sky(screen, taken, radius)
	var out: Array[Vector2] = []
	if sky.is_empty():
		return out
	for n in BURSTS:
		out.append(spot(sky, out, Vector2(winner_x, radius), towers))
	return out


## The next burst's place of spots(), after those `before`: `winner` is where across the winner is, and the radius.
static func spot(sky: Array[Vector2], before: Array[Vector2], winner: Vector2, towers: Array[Rect2]) -> Vector2:
	var left := before.size() % 2 == 0
	var side := sky.filter(func(at: Vector2) -> bool: return (at.x < winner.x) == left)
	var aside := winner.x + winner.y * (-ASIDE if left else ASIDE)
	return _best(side if not side.is_empty() else sky, before, Vector2(aside, winner.y), towers)


## Every middle the search tries: on the screen and behind nothing in `taken`.
static func free_sky(screen: Vector2, taken: Array[Rect2], radius: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var step := radius * GRID
	var y := radius + EDGE_PX
	while y <= maxf(radius + EDGE_PX, screen.y * SKY_DOWN_TO):
		var x := radius + EDGE_PX
		while x <= screen.x - radius - EDGE_PX:
			var at := Vector2(x, y)
			if taken.all(func(box: Rect2) -> bool: return at.distance_to(at.clamp(box.position, box.end)) >= radius):
				out.append(at)
			x += step
		y += step
	return out


## `like` is where across it would be, and its radius.
static func _best(places: Array, before: Array[Vector2], like: Vector2, towers: Array[Rect2]) -> Vector2:
	var radius := like.y
	var n := before.size()
	var best: Vector2 = places[0]
	var most := -INF
	for at: Vector2 in places:
		var near := radius * APART
		for other in n:
			if _together(n, other):
				near = minf(near, at.distance_to(before[other]))
		var score := near - absf(at.x - like.x) * ASIDE_PULL - at.y * HIGH_PULL
		for box in towers:
			var into := radius - at.distance_to(at.clamp(box.position, box.end))
			if into > 0.0:
				score -= HIDDEN_AT_ALL + into * HIDDEN_PULL
		if score > most:
			most = score
			best = at
	return best


# Whether two bursts are ever up at the same time.
static func _together(a: int, b: int) -> bool:
	return OPENS_S[a] - CLIMB_S < OPENS_S[b] + LIVES_S[b] and OPENS_S[b] - CLIMB_S < OPENS_S[a] + LIVES_S[a]
