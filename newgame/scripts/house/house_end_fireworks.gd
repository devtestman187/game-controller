## The finale's nine fireworks behind the houses: in the winners' colors and gold, each where the sky is free.
extends Node3D

const Finale := preload("res://scripts/house/house_end_sky.gd")
const Burst := preload("res://scripts/house/house_end_burst.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Crown := preload("res://scripts/town/town_crown.gd")

## A burst's ball is this share of the screen's height from its middle: a quarter of the height wide.
const REACH_SHARE := 0.125
## The second color of a winner's burst and its dying ember, from their color.
const SECOND_LIGHTER := 0.35
const EMBER_DARKER := 0.3

var _bursts: Array[Burst] = []
## What is left of placing them.
var _waiting: Array[Callable] = []


func _init() -> void:
	name = "Fireworks"
	# Until they have their places they would burst in the middle of the town.
	visible = false
	for n in Finale.BURSTS:
		var burst := Burst.new()
		burst.be(n)
		add_child(burst)
		_bursts.append(burst)


## By turns a winner's color with gold inside and gold with their color inside. `behind` is what the evening looks like.
func paint(inks: Array[Color], behind: Vector3) -> void:
	for n in _bursts.size():
		@warning_ignore("integer_division")
		var ink := inks[(n / 2) % inks.size()]
		if n % 2 == 0:
			_bursts[n].set_colors(ink, Crown.GOLD, ink.darkened(EMBER_DARKER), behind)
		else:
			_bursts[n].set_colors(Crown.GOLD, ink.lightened(SECOND_LIGHTER), Crown.DEEP, behind)


func play(since: float) -> void:
	for burst in _bursts:
		burst.set_time(since)


## The stage faces the camera, `deep` in front of it; the places are worked out on the screen, clear of `taken` and,
## where there is room, of the `towers`. The work is only queued: place_next() does a piece of it.
func place(camera: Camera3D, deep: float, taken: Array[Rect2], towers: Array[Rect2]) -> void:
	var screen := camera.get_viewport().get_visible_rect().size
	var radius := screen.y * REACH_SHARE
	# The winners' towers are first.
	var winner := Vector2(towers[0].get_center().x if not towers.is_empty() else screen.x * 0.5, radius)
	var per_px := deep * tan(deg_to_rad(Layout.FOV_DEG) * 0.5) * 2.0 / screen.y
	var unit := radius * per_px / Burst.REACH
	var stage := Transform3D(camera.basis.scaled_local(Vector3.ONE * unit), camera.position - camera.basis.z * deep)
	var sky: Array[Vector2] = []
	var spots: Array[Vector2] = []
	_waiting = [func() -> void:
		sky.assign(Finale.free_sky(screen, taken, radius))
		visible = not sky.is_empty()]
	for n in _bursts.size():
		_waiting.append(func() -> void:
			if sky.is_empty():
				return
			spots.append(Finale.spot(sky, spots, winner, towers))
			var at := (spots[n] - screen * 0.5) * per_px / unit
			_bursts[n].transform = stage
			_bursts[n].put(Vector2(at.x, -at.y)))


## One piece of placing, or all that is left of it.
func place_next(all: bool) -> void:
	while not _waiting.is_empty():
		var next: Callable = _waiting.pop_front()
		next.call()
		if not all:
			return
