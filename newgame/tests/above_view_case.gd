## What the tests of the views from above measure: each screen's HUD as the race lays it out, the player's car as it is
## drawn (race_car_outline.gd), and what one picture breaks. Each screen's picture is worked out from the camera.
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const FakeRace := preload("res://tests/fake_race.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Outline := preload("res://tests/race_car_outline.gd")

## A 956x440 and an 844x390 phone with their notches, a 4:3 tablet and a 1080p screen.
const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(844, 390), Vector2i(1024, 768), Vector2i(1920, 1080)]
const NOTCHES: Array[Vector4] = [Vector4(47, 0, 47, 21), Vector4(47, 0, 47, 21), Vector4(0, 0, 0, 0),
	Vector4(0, 0, 0, 0)]
## Sides of the outline round an arrow's disc, drawn outside it.
const DISC_SIDES := 32


## One screen and what of the HUD lies over it: each cover's box, and the shape drawn in it.
class Screen:
	var size: Vector2
	var covers: Dictionary[String, Rect2] = {}
	var shapes: Dictionary[String, PackedVector2Array] = {}


var _outline := Outline.new()


# A chip, the map and the Back are cards that fill their box; an arrow is a disc in its box.
static func _cover(screen: Screen, name: String, box: Rect2) -> void:
	screen.covers[name] = box
	if name.ends_with("arrow"):
		var disc := PackedVector2Array()
		for i in DISC_SIDES:
			var out := box.size.x * 0.5 / cos(PI / DISC_SIDES)
			disc.append(box.get_center() + Vector2.from_angle(TAU * i / DISC_SIDES) * out)
		screen.shapes[name] = disc
	else:
		screen.shapes[name] = PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
			Vector2(box.position.x, box.end.y)])


## Each screen's HUD with every text at its longest, as the race lays it out. The count is not among them: it has a
## rule of its own.
func _screens() -> Array[Screen]:
	var out: Array[Screen] = []
	for i in SCREENS.size():
		var options := Options.new()
		options.laps = 10
		var race := FakeRace.new(options, 1)
		race.lap_shown = 10
		race.bolts_shown = 99
		race.last_call_s = 10.0
		var hud := Hud.new()
		await mount(hud, SCREENS[i])
		var notch := NOTCHES[i]
		hud.lay_out(Rect2(notch.x, notch.y, SCREENS[i].x - notch.x - notch.z, SCREENS[i].y - notch.y - notch.w))
		hud.refresh(race, Steer.Kind.NONE, 0.0)
		await settle()
		var screen := Screen.new()
		screen.size = Vector2(SCREENS[i])
		var boxes: Dictionary[String, Rect2] = {"place": hud.place_chip.get_rect(), "lap": hud.lap_chip.get_rect(),
			"bolts": hud.bolts_chip.get_rect(), "last call": hud.call_chip.get_rect(), "map": hud.map.get_rect(),
			"back": hud.back_rect(), "left arrow": hud.arrows.arrow_rect(Steer.Kind.LEFT),
			"right arrow": hud.arrows.arrow_rect(Steer.Kind.RIGHT)}
		for name: String in boxes:
			_cover(screen, name, boxes[name])
		out.append(screen)
		unmount()
	return out


func _on_screen(camera: Camera3D, point: Vector3, size: Vector2) -> Vector2:
	var local := camera.transform.affine_inverse() * point
	var half := tan(deg_to_rad(camera.fov) * 0.5) * -local.z
	return Vector2(local.x / (half * size.x / size.y) + 1.0, 1.0 - local.y / half) * size * 0.5


# Counts what this picture breaks, by screen and by what is broken.
func _judge(world: RaceWorld, road: Vector3, screens: Array[Screen], what: String, faults: Dictionary) -> void:
	# Worked out once for all screens: a screen only scales and shifts the outlines.
	var seen := Outline.seen(world.camera, _outline.parts(world))
	var boxes: Array[Rect2] = []
	for outline in seen:
		boxes.append(Outline.around(outline))
	var all := boxes[0]
	for box in boxes:
		all = all.merge(box)
	for screen in screens:
		var place := Outline.to_pixels(screen.size)
		var car: Rect2 = place * all
		var broken: Array[String] = []
		if not Rect2(Vector2.ZERO, screen.size).encloses(car):
			broken.append("car off the screen")
		if not Rect2(Vector2.ZERO, screen.size).has_point(_on_screen(world.camera, road, screen.size)):
			broken.append("road ahead off the screen")
		for cover: String in screen.covers:
			if car.intersects(screen.covers[cover]) and _meets(seen, boxes, place, screen, cover):
				broken.append("car behind " + cover)
		for fault in broken:
			var key := "%s %dx%d: %s" % [what, screen.size.x, screen.size.y, fault]
			faults[key] = int(faults.get(key, 0)) + 1


# Whether any part's outline lies over the cover's shape.
func _meets(seen: Array[PackedVector2Array], boxes: Array[Rect2], place: Transform2D, screen: Screen,
		cover: String) -> bool:
	for i in seen.size():
		var box: Rect2 = place * boxes[i]
		if box.intersects(screen.covers[cover]):
			if not Geometry2D.intersect_polygons(place * seen[i], screen.shapes[cover]).is_empty():
				return true
	return false
