## Who stands on the Rally's podium and what they stand on: the numbered steps on their raft, the toys, the lily pad for
## a fourth and the vehicles beside the pool. Units are the whale fountain's own.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Style := preload("res://scripts/style.gd")

const STEP_WIDE := 3.04
const STEP_DEEP := 2.24
## First, second, third: how high each step is and its color.
const HIGH: Array[float] = [2.4, 1.84, 1.48]
## Gold, silver and bronze.
const BLOCKS: Array[Color] = [Color("#ffc93c"), Color("#d6dae0"), Color("#d4834a")]
const PLANKS: Array[Color] = [Color("#c58a4d"), Color("#b1763d")]
const RING := Color("#e84a3c")
const LEAF := Color("#3f9a4e")
const LEAF_LIGHT := Color("#63bd62")
## The figure's height in units: at 1080p it is some 100 px high from the pond's camera.
const NUMBER_HIGH := 1.4
const NUMBER_PX := 200
const NUMBER_INK := Color("#241c3a")


## The car ids that stand, first place first, out of the race's order. Two or more players stand without computers; a
## lone player has the computer racers beside them.
static func who(order: Array[String], humans: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for id in order:
		if humans.size() < 2 or humans.has(id):
			out.append(id)
	return out


## Each step's place from the raft's middle (x) and its height (y): first in the middle, second left, third right. Two
## steps stand about the middle.
static func spots(steps: int) -> Array[Vector2]:
	var shift := STEP_WIDE * 0.5 if steps == 2 else 0.0
	var at: Array[float] = [0.0, -STEP_WIDE, STEP_WIDE]
	var out: Array[Vector2] = []
	for i in steps:
		out.append(Vector2(at[i] + shift, HIGH[i]))
	return out


static func raft_wide(steps: int) -> float:
	return steps * STEP_WIDE


## The raft with its steps, the middle of its deck's top at the origin.
static func raft(steps: int, paint: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	var wide := raft_wide(steps) - 0.3
	var planks := steps * 4
	for i in planks:
		var x := -wide / 2.0 + wide * (i + 0.5) / planks
		m.box(Vector3(x, -0.15, 0), Vector3(wide / planks - 0.04, 0.3, STEP_DEEP), PLANKS[i % 2])
	for x: float in [-wide / 2.0, wide / 2.0]:
		m.cylinder(Vector3(x, -0.15, 0), Vector3(0.2, 0.2, STEP_DEEP + 0.15), RING, 10, Basis(Vector3.RIGHT, PI / 2.0))
	var places := spots(steps)
	for i in places.size():
		var x := places[i].x
		var high := places[i].y
		var c := BLOCKS[i]
		m.box(Vector3(x, high * 0.5, 0), Vector3(STEP_WIDE - 0.1, high - 0.04, STEP_DEEP), c)
		m.box(Vector3(x, high - 0.09, 0.02), Vector3(STEP_WIDE - 0.02, 0.18, STEP_DEEP + 0.1), c.lightened(0.45))
		m.box(Vector3(x, 0.08, 0.02), Vector3(STEP_WIDE - 0.02, 0.16, STEP_DEEP + 0.1), c.darkened(0.25))
	return m.mesh(paint)


## The big figure on the front of step `place` (0 is first).
static func number(place: int, spot: Vector2) -> Label3D:
	var out := Label3D.new()
	out.name = "Number%d" % (place + 1)
	out.text = str(place + 1)
	out.font = Style.title_font()
	out.font_size = NUMBER_PX
	out.outline_size = 56
	out.pixel_size = NUMBER_HIGH / (NUMBER_PX * 0.7)
	out.modulate = Color.WHITE
	out.outline_modulate = NUMBER_INK
	out.position = Vector3(spot.x, maxf((spot.y - 0.18) * 0.5, 0.74), STEP_DEEP * 0.5 + 0.09)
	return out


## The lily pad, its top at 0.19.
static func pad(paint: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, 0.08, 0), Vector3(1.05, 1.05, 0.16), LEAF, 20)
	m.cylinder(Vector3(0, 0.17, 0), Vector3(0.88, 0.88, 0.04), LEAF_LIGHT, 20)
	return m.mesh(paint)
