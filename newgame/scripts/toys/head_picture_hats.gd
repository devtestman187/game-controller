## The six hats and the angel's halo. Every hat ends above the eyes.
extends RefCounted

const Pen := preload("res://scripts/toys/head_picture_pen.gd")

const HAIR := Color("#8f6b4c")
const GOLD := Color("#ffd34d")
## The halo's middle over each hat, and over animals that stick out further than the round head does.
const HALO_Y := 16.0
const HALO_Y_OVER_HAT: Dictionary[String, float] = {"party": -11.0, "antenna": -14.0, "cap": 2.0, "tuft": -8.0,
	"bow": 5.0}
const HALO_Y_OVER_ANIMAL: Dictionary[String, float] = {"bunny": -13.0, "dino": -6.0}
## A frog's eyes stand on top of its head, so its hats sit this much higher, on the two bumps.
const FROG_LIFT: Dictionary[String, float] = {"party": 18.0, "antenna": 2.0, "bow": 19.0, "cap": 25.0, "tuft": 14.0}
## The party hat's tip and foot, and half the foot's width.
const CONE_TIP := 11.0
const CONE_FOOT := 40.0
const CONE_HALF := 21.0


static func wear(pen: Pen, animal: String, hat: String) -> void:
	var before := pen.parts.size()
	pen.tag = &"hat"
	match hat:
		"antenna":
			pen.line(PackedVector2Array([Vector2(64, 34), Vector2(64, 14)]), Pen.INK, 6.5)
			pen.ringed(Vector2(64, 12), Vector2(9, 9), Pen.WHITE)
			pen.oval(Vector2(64, 12), Vector2(3.5, 3.5), pen.deep)
		"bow":
			var loop := Pen.tilted(Vector2(51.5, 32), Vector2(12.5, 9), 0.25)
			pen.outlined(loop, Pen.WHITE)
			pen.outlined(Pen.mirrored(loop), Pen.WHITE)
			pen.ringed(Vector2(64, 32.5), Vector2(6, 7), pen.deep)
		"cap":
			pen.outlined(Pen.arc(Vector2(63, 46), Vector2(30, 24), 180, 360), pen.deep)
			# The peak grows out of the cap to one side, a shade darker so that it reads as its own part.
			pen.outlined(PackedVector2Array([Vector2(66, 38.5), Vector2(84, 37.5), Vector2(99, 39.5),
				Vector2(108, 43.5), Vector2(106, 46.5), Vector2(92, 47.5), Vector2(66, 45.5)]),
				pen.deep.lerp(Color.BLACK, 0.15))
			pen.line(Pen.arc(Vector2(63, 46), Vector2(16, 24), 195, 250), Color(1, 1, 1, 0.45), 4.0)
			pen.ringed(Vector2(63, 22), Vector2(5.5, 4), Pen.WHITE)
		"tuft":
			_tuft(pen)
		"party":
			_party(pen)
	pen.tag = &""
	if animal == "frog":
		var lift: float = FROG_LIFT.get(hat, 0.0)
		for i in range(before, pen.parts.size()):
			pen.parts[i].points = Transform2D(0.0, Vector2(0, -lift)) * pen.parts[i].points


# Three locks fanning from one spot, far enough apart not to read as a crown; the middle one in front.
static func _tuft(pen: Pen) -> void:
	# Each lock: first foot, its side's bend, tip, the other side's bend, second foot.
	for lock: PackedVector2Array in [
			PackedVector2Array([Vector2(54, 37), Vector2(48, 20), Vector2(34, 17), Vector2(58, 14), Vector2(67, 32)]),
			PackedVector2Array([Vector2(61, 32), Vector2(70, 14), Vector2(94, 17), Vector2(80, 20), Vector2(74, 37)]),
			PackedVector2Array([Vector2(56, 35), Vector2(52, 14), Vector2(70, 4), Vector2(66, 18), Vector2(73, 35)])]:
		var points := PackedVector2Array()
		for half in 2:
			var from := half * 2
			for i in 9:
				var t := i / 8.0
				points.append(lock[from].lerp(lock[from + 1], t).lerp(lock[from + 1].lerp(lock[from + 2], t), t))
		pen.outlined(points, HAIR, 3.0)


static func _party(pen: Pen) -> void:
	pen.outlined(PackedVector2Array([Vector2(64 - CONE_HALF, CONE_FOOT), Vector2(64 + CONE_HALF, CONE_FOOT),
		Vector2(64, CONE_TIP)]), Pen.WHITE)
	# Bands of the player's color, each as its upper and lower edge, clipped to the cone.
	for band: Vector2 in [Vector2(20, 25), Vector2(31.5, 38)]:
		var upper := CONE_HALF * (band.x - CONE_TIP) / (CONE_FOOT - CONE_TIP)
		var lower := CONE_HALF * (band.y - CONE_TIP) / (CONE_FOOT - CONE_TIP)
		pen.polygon(PackedVector2Array([Vector2(64 - upper, band.x), Vector2(64 + upper, band.x),
			Vector2(64 + lower, band.y), Vector2(64 - lower, band.y)]), pen.deep)
	pen.ringed(Vector2(64, 10), Vector2(7, 7), Pen.WHITE)


static func halo(pen: Pen, animal: String, hat: String) -> void:
	var over_animal: float = HALO_Y_OVER_ANIMAL.get(animal, HALO_Y)
	var over_hat: float = HALO_Y_OVER_HAT.get(hat, HALO_Y)
	if animal == "frog":
		var lift: float = FROG_LIFT.get(hat, 0.0)
		# Less than the hat's lift: the halo may come close to it, and the head stays about as large as the others.
		over_hat -= lift * 0.4
	var at := Vector2(64, minf(over_animal, over_hat))
	pen.tag = &"halo"
	# In two halves, as a line may not close into a ring; all the ink first, so that none crosses the gold.
	for ink: bool in [true, false]:
		for half: float in [0.0, 180.0]:
			pen.line(Pen.arc(at, Vector2(27, 8), half, half + 180.0), Pen.INK if ink else GOLD, 11.0 if ink else 5.5)
	pen.tag = &""
