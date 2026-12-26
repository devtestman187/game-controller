## Poses a standing town at a time of the moment after a game (house_moment.gd): the roofs with their toys, the new
## floors that come in from the front, the "+N" signs, the camera, the winners' cheer and the writing's fading. Each
## pose is worked out from the town as it stood when this was made, so any time may follow any other; finish() leaves
## it so. Make it once the town stands with the lots as they are after the game, and always end it with finish().
extends RefCounted

const HouseTown := preload("res://scripts/house/house_town.gd")
const Moment := preload("res://scripts/house/house_moment.gd")
const Act := preload("res://scripts/house/house_moment_act.gd")
const Plus := preload("res://scripts/house/house_moment_plus.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const CrownSky := preload("res://scripts/house/house_crown_sky.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## The name the prizes are held still under.
const HOLD := &"moment"
## The camera's way is looked at in this many even steps, near enough that nothing slips past between two.
const GLIDE_STEPS := 8

var times: Moment

var _town: HouseTown
var _acts: Array[Act] = []
## The close view over the winners; not read when the camera stays on the row.
var _close := Transform3D.IDENTITY
## The row's camera, and the town's aims and the screen's size it was asked for: asking works it out anew.
var _row := Transform3D.IDENTITY
var _row_aims := -1
var _row_view := Vector2.ZERO
var _over := false
var _houses := 0
## The screen's height the page keeps free for its button.
var _below_px := 0.0
## The sky's crown as it was hung over the row; null where there is none.
var _crown: Node3D
var _hung := Transform3D.IDENTITY
## The town's aims when that was read.
var _hung_aims := 0


func _init(town: HouseTown, lots: Array[ViewLot], below_px := 0.0) -> void:
	_town = town
	_below_px = below_px
	var stars: Array[int] = []
	var doubles: Array[bool] = []
	for lot in lots:
		var newest: Entry = null if lot.free or lot.entries.is_empty() else lot.entries[-1]
		stars.append(0 if newest == null else newest.stars)
		doubles.append(newest != null and newest.double)
	times = Moment.new(stars, doubles)
	var crown := town.get_node_or_null("Built/Surroundings/Crown") as Node3D
	if crown != null and crown.visible:
		_crown = crown
		_hung = crown.transform
		_hung_aims = town.aims
	_houses = lots.size()
	# Beside the veil, not in it: the "+N" stay seen while the writings are hidden.
	var layer := town.veil.get_parent()
	for i in lots.size():
		if times.floors_of(i) > 0 and town.house_of(i) != null:
			_acts.append(Act.new(town, i, lots[i], times, layer))
	if not times.close_ones().is_empty():
		_close = _close_eye(lots)
		_place_close_signs(lots)


## The town at `time_s`. Nothing after finish().
func pose(time_s: float) -> void:
	if _over:
		return
	HousePaint.hold(HOLD)
	_town.posed = true
	var row := _row_eye()
	var near := times.nearness(time_s)
	_town.camera.transform = row if near <= 0.0 else Transform3D(row.basis, row.origin.lerp(_close.origin, near))
	# The veil's own alpha: a town that stood late is still fading its signs in.
	_town.veil.modulate.a = times.writing_shown(time_s)
	# It belongs to the picture of the whole row: it leaves with the writing and comes back with it.
	_shrink_crown(times.writing_shown(time_s))
	for act in _acts:
		act.pose(time_s, row.origin)
		act.place_signs(_town.camera, time_s)


func is_over() -> bool:
	return _over


## Where the parts of the houses and toys and the "+N" signs are seen, over the whole row, close to the winners and on
## the way between, as they stand after the game: for what is written over the picture. The toys' arms and hands go
## into `arms` instead, as what is written may have to lie over them. Ask before the first pose().
func covered_px(arms: Array[Rect2]) -> Array[Rect2]:
	var eyes: Array[Transform3D] = [_row_eye()]
	if not times.close_ones().is_empty():
		for step in range(1, GLIDE_STEPS + 1):
			var origin := eyes[0].origin.lerp(_close.origin, float(step) / GLIDE_STEPS)
			eyes.append(Transform3D(eyes[0].basis, origin))
	var camera := _town.camera
	var stood := camera.transform
	var parts: Array[Node] = []
	for i in _houses:
		for whole: Node3D in [_town.house_of(i), _town.toy_of(i)]:
			if whole != null:
				parts.append_array(whole.find_children("*", "MeshInstance3D", true, false))
	var out: Array[Rect2] = []
	var see := func(part: MeshInstance3D) -> void:
		var into := arms if String(part.name).begins_with("Arm") else out
		into.append(_seen(part, camera))
	for step in eyes.size():
		camera.transform = eyes[step]
		if step == 0 and _crown != null:
			see.call(_crown.get_node("Crown") as MeshInstance3D)
		for node in parts:
			var part := node as MeshInstance3D
			if part.mesh != null and part.is_visible_in_tree():
				see.call(part)
		# While close the cheering toys hop; over the whole row they only raise their arms.
		var hops: Array[float] = [0.0]
		if step > 0:
			hops.append(Act.HOP_HIGH)
		for act in _acts:
			act.see_cheer(hops, see)
			out.append_array(act.signs_px(camera, float(step) / GLIDE_STEPS))
	camera.transform = stood
	return out


# A town aimed anew has hung its crown anew, for the screen as it is now: from then on that is the hang to keep.
func _shrink_crown(share: float) -> void:
	if _crown == null:
		return
	if _town.aims != _hung_aims:
		_hung_aims = _town.aims
		_hung = _crown.transform
	CrownSky.shrink(_crown, _hung, share)


func _row_eye() -> Transform3D:
	var view := _town.get_viewport().get_visible_rect().size
	if _town.aims != _row_aims or view != _row_view:
		_row_aims = _town.aims
		_row_view = view
		_row = _town.row_eye()
	return _row


static func _seen(part: MeshInstance3D, camera: Camera3D) -> Rect2:
	var box := part.mesh.get_aabb()
	var out := Rect2(camera.unproject_position(part.global_transform * box.get_endpoint(0)), Vector2.ZERO)
	for corner in range(1, 8):
		out = out.expand(camera.unproject_position(part.global_transform * box.get_endpoint(corner)))
	return out


## Ends it at once, at any time: the town stands as after the game.
func finish() -> void:
	if _over:
		return
	# A town on its way out of the tree has no screen to work the camera from, and is not seen again from here.
	if _town.is_inside_tree():
		pose(Moment.TOTAL_S)
	for act in _acts:
		act.drop()
	_shrink_crown(1.0)
	# Also for a town out of the tree: it may come back.
	_town.veil.modulate.a = 1.0
	HousePaint.release(HOLD)
	_town.posed = false
	if _town.is_inside_tree():
		_town.aim_if_due()
	_over = true


# The "+N" close up stand clear of every house's stars and prizes and of every toy, as the camera sees them there.
func _place_close_signs(lots: Array[ViewLot]) -> void:
	var camera := _town.camera
	var stood := camera.transform
	camera.transform = _close
	var taken: Array[Rect2] = []
	for i in _houses:
		var house := _town.house_of(i)
		if house == null or lots[i].free:
			continue
		var newest := house.get_node_or_null("Newest") as MeshInstance3D
		if newest != null:
			var top := Sizes.height(Entry.floors(lots[i].entries)) - Sizes.ROOF_HIGH
			var half := newest.mesh.get_aabb().end.x - HouseMesh.PILLAR
			taken.append(Plus.front_px(camera, house.global_position, half, top))
		for node in _town.toy_of(i).find_children("*", "MeshInstance3D", true, false):
			var part := node as MeshInstance3D
			if part.mesh != null and part.is_visible_in_tree():
				taken.append(_seen(part, camera))
	var hops: Array[float] = [0.0, Act.HOP_HIGH]
	for act in _acts:
		act.see_cheer(hops, func(part: MeshInstance3D) -> void: taken.append(_seen(part, camera)))
	for act in _acts:
		act.choose_close(camera, taken)
	camera.transform = stood


func _close_eye(lots: Array[ViewLot]) -> Transform3D:
	var feet: Array[Vector3] = []
	var low := INF
	var high := 0.0
	for i in times.close_ones():
		var floors := Entry.floors(lots[i].entries)
		feet.append(_town.spot_of(i))
		low = minf(low, Layout.shown_from(floors, times.floors_of(i)))
		high = maxf(high, Sizes.height(floors))
	var view := _town.get_viewport().get_visible_rect().size
	# The layout keeps its own button free; a page whose button is larger gets that much more, as house_town does.
	var held := maxf(0.0, _below_px - (Layout.BUTTON_PX.y + Layout.BUTTON_EDGE_PX.y) * view.y / Layout.SCREEN_HIGH_PX)
	# The hop over the roof is kept in the frame too.
	return Layout.close(feet, low, high + Act.HOP_HIGH, view, Rect2(Vector2.ZERO, Vector2(view.x, view.y - held)))
