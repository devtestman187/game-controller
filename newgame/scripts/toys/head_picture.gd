## A player's flat head for the big screen's pages, painted once into a picture and kept, so that it costs one draw.
## The picture is SIDE points square and holds everything: a head with tall ears or hats is drawn a little smaller.
extends RefCounted

const Look := preload("res://scripts/toys/head_picture_look.gd")
const Shape := preload("res://scripts/toys/head_picture_shape.gd")
const Pen := preload("res://scripts/toys/head_picture_pen.gd")
const Animals := preload("res://scripts/toys/head_picture_animals.gd")
const Faces := preload("res://scripts/toys/head_picture_faces.gd")
const Hats := preload("res://scripts/toys/head_picture_hats.gd")
const Job := preload("res://scripts/toys/head_picture_job.gd")
const Step := preload("res://scripts/town/town_step.gd")
const KeptFew := preload("res://scripts/kept_few.gd")

const SIDE := 128
## What stays free at every edge, in points, for the softened edge and the smaller pictures made from this one.
const MARGIN := 1.5
## Where the round head's middle is drawn when nothing needs the room.
const PREFERRED_Y := 70.0

## The most the kept pictures may take, their smaller copies included. A page shows one sheet of 8 heads at 3 times
## SIDE (8 x 786432) and the big head at 5 times (2.2 MB), over the other sheets' 31 small heads (2.7 MB): 11 MB,
## and twice the sharp part for a tap back, 20 MB. A ranking and results of 8 players add 1.4 MB. All four sheets
## sharp on a large screen are 28 MB: the sheet seen longest ago is then painted again.
const MOST_BYTES := 24000000

## The pictures used last, and those being painted, by what they show.
static var _painted := KeptFew.new(MOST_BYTES)
static var _jobs: Dictionary[String, Job] = {}
## Times a picture was finished.
static var painted := 0


## Drops the kept pictures, so that a test sees what gets painted from then on.
static func forget() -> void:
	_painted.clear()
	_jobs.clear()


static func kept() -> int:
	return _painted.size()


static func kept_bytes() -> int:
	return _painted.held()


static func half_painted() -> int:
	return _jobs.size()


## Drops a picture that nobody waits for any more before it is done.
static func abandon(color: Color, look: Look, happy := false, times := 1) -> void:
	_jobs.erase(_key(color, look, happy, times))


## The head, painted the first time and the same picture after that. `happy` is the winner's laugh; `times` paints it
## that many times SIDE, for a head shown large.
static func paint(color: Color, look: Look, happy := false, times := 1) -> Texture2D:
	var key := _key(color, look, happy, times)
	if not _painted.has(key):
		_finish(key, _job(key, color, look, happy, times))
	return _painted.take(key)


## Whether this head is painted already, so that paint() costs nothing.
static func has(color: Color, look: Look, happy := false, times := 1) -> bool:
	return _painted.has(_key(color, look, happy, times))


## What is left of painting this head, in small steps for a page that builds ahead; paint() after the last step costs
## nothing. None when the picture is kept already. `own_bands` is how many bands a head at its own size is cut into.
static func steps(color: Color, look: Look, happy := false, times := 1,
		own_bands := Job.OWN_SIZE_BANDS) -> Array[Step]:
	var out: Array[Step] = []
	var key := _key(color, look, happy, times)
	if _painted.has(key):
		return out
	if not _jobs.has(key):
		_jobs[key] = Job.new(shapes(color, look, happy), SIDE, times, own_bands)
	var job := _jobs[key]
	# Only what is missing: whoever takes one step at a time starts a head that was dropped at its first band again.
	for band in job.bands():
		if not job.is_painted(band):
			out.append(Step.new("head band", job.paint_band.bind(band)))
	out.append(Step.new("head picture", _finish.bind(key, job), true))
	return out


static func _key(color: Color, look: Look, happy: bool, times: int) -> String:
	return "%s %s %s %s %s %d" % [color.to_html(), look.animal, look.face, look.hat, happy, times]


static func _job(key: String, color: Color, look: Look, happy: bool, times: int) -> Job:
	if not _jobs.has(key):
		_jobs[key] = Job.new(shapes(color, look, happy), SIDE, times)
	return _jobs[key]


static func _finish(key: String, job: Job) -> void:
	if not _painted.has(key):
		painted += 1
		var picture := job.picture()
		# 4 bytes a point, and a third more for the smaller copies.
		_painted.put(key, picture, picture.get_width() * picture.get_width() * 16 / 3)
	_jobs.erase(key)


## The head's parts from back to front, placed within the picture's points.
static func shapes(color: Color, look: Look, happy := false) -> Array[Shape]:
	var pen := Pen.new(color)
	Animals.head(pen, look.animal)
	Faces.blush(pen, look.animal, look.face)
	Faces.mouth(pen, look.animal, look.face, happy)
	# A frog's eyes stand on top of its head: its hat is painted first, so that it sits between the bumps.
	if look.animal == "frog":
		Hats.wear(pen, look.animal, look.hat)
		Faces.eyes(pen, look.animal, look.face, happy)
	else:
		Faces.eyes(pen, look.animal, look.face, happy)
		Hats.wear(pen, look.animal, look.hat)
	if look.face == "angel":
		Hats.halo(pen, look.animal, look.hat)
	_place(pen.parts)
	return pen.parts


# Shrinks the parts only as far as they need to fit, keeping the head's middle line in the picture's middle.
static func _place(parts: Array[Shape]) -> void:
	var box := parts[0].bounds()
	for part in parts:
		box = box.merge(part.bounds())
	var from := Animals.MIDDLE
	var wide := maxf(from.x - box.position.x, box.end.x - from.x)
	var size := minf(1.0, minf((SIDE / 2.0 - MARGIN) / wide, (SIDE - MARGIN * 2.0) / box.size.y))
	var middle := clampf(PREFERRED_Y, MARGIN - (box.position.y - from.y) * size,
		SIDE - MARGIN - (box.end.y - from.y) * size)
	var move := Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2(SIDE / 2.0, middle) - from * size)
	for part in parts:
		part.points = move * part.points
		part.radius *= size
