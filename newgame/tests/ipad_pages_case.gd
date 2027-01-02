## What the walks through every page at iPad sizes share: the three screens, the touch floor of their 2 px to the
## point, and the look at the page in front. With -- --shots=<folder> and a window, each page is saved as a picture.
extends "res://tests/party_phone_case.gd"

const Checks := preload("res://tests/page_checks.gd")
const Limits := preload("res://scripts/limits.gd")

## iPad, iPad Pro 13 and iPad mini in their own px; the home bar takes 20 points (40 px) at the bottom.
const IPADS: Array = [
	[Vector2i(2360, 1640), Rect2(0, 0, 2360, 1600)],
	[Vector2i(2732, 2048), Rect2(0, 0, 2732, 2008)],
	[Vector2i(2266, 1488), Rect2(0, 0, 2266, 1448)],
]

var _floor_px := 0.0
var _found: Array[String] = []
var _walked: Array[String] = []


func _at_ipad_floor() -> void:
	if _floor_px <= 0.0:
		_floor_px = Limits.MIN_TOUCH_PX
		Limits.MIN_TOUCH_PX = Limits.touch_floor_px(2.0)


func unmount() -> void:
	if _floor_px > 0.0:
		Limits.MIN_TOUCH_PX = _floor_px
		_floor_px = 0.0
	super()


## Looks at what the shell shows now, as the page of this name.
func _look(root: Control, screen: Array, page_name: String) -> void:
	await _frames()
	var size: Vector2i = screen[0]
	_walked.append(page_name)
	var faults := Checks.faults(root, Vector2(size), screen[1])
	for fault in faults:
		# The race's ranking has no panel by design: its contrast is measured on the real picture, as in
		# test_race_party_hud.gd.
		if fault.begins_with("Rank") and fault.ends_with("no background panel over 3D"):
			continue
		if fault.begins_with("LicenseText") and _is_scrolled_past(fault, faults):
			continue
		_found.append("%s %dx%d %s" % [page_name, size.x, size.y, fault])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			# A viewport nothing shows is not drawn unless told to be.
			var view := root.get_viewport() as SubViewport
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			await _frames()
			await RenderingServer.frame_post_draw
			var image := view.get_texture().get_image()
			image.save_png("%s/%s-%d.png" % [arg.substr(8), page_name, size.x])


## The licenses scroll: by design their text is cut at the view's edges, runs past two lines and off the screen, and a
## block that runs off the screen has no paper behind all of it, so its contrast is the other blocks' to show.
func _is_scrolled_past(fault: String, faults: Array[String]) -> bool:
	if fault.ends_with("clipped") or fault.ends_with(" lines") or fault.contains(": off screen"):
		return true
	var off := fault.get_slice(":", 0) + ": off screen"
	return fault.contains(": contrast") and faults.any(func(other: String) -> bool: return other.begins_with(off))


## Says every fault in a line of its own, and fails once per walk.
func _report(least_pages: int) -> void:
	for line in _found:
		print("IPAD-FAULT " + line)
	print("IPAD-PAGES %s" % " ".join(_walked))
	check(_walked.size() >= least_pages, "pages looked at: %s" % [_walked])
	eq(_found.size(), 0, "faults (see IPAD-FAULT lines)")
	_found.clear()
	_walked.clear()
