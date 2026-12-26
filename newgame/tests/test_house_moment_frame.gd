## While a floor comes in, nothing that moves leaves the picture or goes behind the title plate: on the TV's and the
## tablets' shapes, with the tallest houses a party can have.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const Show := preload("res://scripts/house/house_moment_show.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The floors come in between the roofs' lift and the last group's end.
const STEP_S := 0.1
const LAST_S := 3.6


static func _lots(newest: Array) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in newest.size():
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.look = PlayerLook.of_color(i)
		var text: String = newest[i]
		for game in 6:
			lot.entries.append(Entry.of_text("-3"))
		lot.entries.append(Entry.of_text(text))
		out.append(lot)
	return out


# The box of a mesh as the camera sees it.
static func _rect(camera: Camera3D, part: MeshInstance3D) -> Rect2:
	var box := part.mesh.get_aabb()
	var out := Rect2(camera.unproject_position(part.global_transform * box.get_endpoint(0)), Vector2.ZERO)
	for i in range(1, 8):
		out = out.expand(camera.unproject_position(part.global_transform * box.get_endpoint(i)))
	return out


func test_no_floor_leaves_the_picture() -> void:
	for screen: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(1024, 768)]:
		for newest: Array in [["-3x"], ["-1x", "-3x"], ["-1", "-2", "-3", "-1", "-2", "-3", "-1", "-3"]]:
			await _watch(screen, newest)


func _watch(screen: Vector2i, newest: Array) -> void:
	var lots := _lots(newest)
	var town := HouseTown.new()
	await mount(town, screen)
	town.show_town(lots, 0, 0)
	await settle()
	var show := Show.new(town, lots)
	var picture := Rect2(Vector2.ZERO, Vector2(screen))
	var plate := Layout.reserved(Vector2(screen), picture, false)[0]
	var seen := 0
	var wrong := ""
	for step in int(LAST_S / STEP_S):
		show.pose(step * STEP_S)
		for i in newest.size():
			for name: String in ["Under", "Newest", "Roof"]:
				var part := town.house_of(i).get_node_or_null(name) as MeshInstance3D
				if part == null or not part.visible:
					continue
				var rect := _rect(town.camera, part)
				seen += 1
				if wrong == "" and (not picture.encloses(rect) or rect.intersects(plate)):
					wrong = "%s of house %d at %.1f s: %s" % [name, i, step * STEP_S, rect]
	check(seen > 0, "nothing was posed")
	eq(wrong, "", "%s %d houses" % [screen, newest.size()])
	show.finish()
	unmount()
