## While the own floor flies in on a phone, the toy is seen looking up and smiling: the flying floor stays under its
## face, the upper 40 % of the toy's box (cap, eyes and mouth). One floor of 3 stars flies from 0.6 to 1.3 s; of the
## last game's two, the upper flies from 1.1 to 1.45 s.
extends "res://tests/case.gd"

const Stage := preload("res://tests/party_phone_stage.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Fall := preload("res://scripts/party/screens/phone_fall.gd")
const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")

const FACE_SHARE := 0.4
const PICTURES := 400

var stage: Stage


func unmount() -> void:
	if stage != null:
		stage.free_parts()
		stage = null
	super()


func _face_stays_seen(floors: String, times: Array[float]) -> void:
	for screen: Array in Stage.SCREENS:
		stage = Stage.new()
		await mount(stage.page, screen[0])
		stage.enter(screen[1])
		stage.tell_fall(floors)
		var lot: PhoneLot = stage.page.lot
		for i in PICTURES:
			if lot.is_standing():
				break
			await tree.process_frame
		lot.set_process(false)
		var fall: Fall = lot._fall
		fall.time_s = 0.0
		for at in times:
			lot.advance(at - fall.time_s)
			var toy := stage.toy_box()
			var face := Rect2(toy.position, Vector2(toy.size.x, toy.size.y * FACE_SHARE))
			var flying := stage.floor_box()
			check(flying.has_area() and face.has_area(), "%s at %s s: both seen" % [screen[0], at])
			check(not flying.intersects(face), "%s at %s s: floor %s over the face %s" % [screen[0], at, flying, face])
		unmount()


func test_the_face_is_seen_over_one_flying_floor() -> void:
	await _face_stays_seen("castle2," + Entry.of("", 3).text(), [0.65, 0.8, 0.95, 1.1, 1.25] as Array[float])


func test_the_face_is_seen_over_the_tall_golden_floor() -> void:
	await _face_stays_seen("castle2," + Entry.of("", 3, true).text(), [0.65, 0.8, 0.95, 1.1, 1.25] as Array[float])
