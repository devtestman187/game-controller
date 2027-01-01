## What the end of a party does to the standing town, `seconds` after it was seen: a crown for each winner comes in from
## over the picture and sinks onto their toy, and when it sits the winners cheer, without the hat that would be under
## the crown, and the fireworks go up behind the houses. The other toys hang their arms. No toy is made anew: its meshes
## are changed, and leave() gives them back. A child of the town while the end page shows it.
extends Node3D

const EndFireworks := preload("res://scripts/house/house_end_fireworks.gd")
const Finale := preload("res://scripts/house/house_end_sky.gd")
const DUSK_SHADER := preload("res://scripts/house/house_end_dusk.gdshader")
const HouseTown := preload("res://scripts/house/house_town.gd")
const HouseCrown := preload("res://scripts/house/house_crown.gd")
const HouseEnd := preload("res://scripts/house/house_end.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Step := preload("res://scripts/town/town_step.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## Whether a winner's crown sits on their toy in the picture last posed, and whether the evening's fireworks are up in
## it; for their sounds.
var crown_seen := false
var fireworks_seen := false

## A toy's meta: the pose this show last gave it.
const POSED := &"end_pose"
## A winner's crown comes in this large beside its size in the sky; several come smaller, so that they pass side by side.
const CROWN_IN := 0.75
const CROWNS_IN := 0.6
## How far beside its toy a crown comes in (town units), toward the middle of the town: the curve of its way.
const CROWN_SWAY := 1.6
## The crown's lowest point starts this far over the picture's upper edge (town units).
const CROWN_OUT := 0.9
## The evening behind the houses, so that the fireworks show: its color, how much of the sky it covers, how long it
## takes to fall and to lift, and the middle tone of what it falls over.
const DUSK := Vector3(0.114, 0.149, 0.341)
const DUSK_MOST := 0.68
const DUSK_FALLS_S := 0.4
const DUSK_LIFTS_S := 0.8
const DAY_TONE := Vector3(0.6, 0.78, 0.78)
## From here on nothing moves any more: the crown sits, the last spark is out and the day is back.
const RESTS_S := HouseEnd.SITS_S + Finale.LASTS_S + DUSK_LIFTS_S
## The fireworks burst this far behind the houses, in town units, and in front of the small houses at the back.
const BEHIND := 8.0
## What no burst opens behind: a toy from its feet up, and a winner's with the crown on it (town units).
const TOY_MARGIN := 0.2
const CROWNED_MORE := 1.6

var _view: HouseTown
var _hangs_at := -1.0
var _lots: Array[ViewLot] = []
## The places in _lots whose players win the crown.
var _winners: Array[int] = []
## The page's title and buttons on the screen: no burst opens behind them.
var _kept: Array[Rect2] = []
var _toys := Toy.new(Kit.new())
## The meshes a pose will need, made one a picture while the crown is on its way.
var _ahead: Array[Step] = []
## Made with the crown still on its way, so that the landing has nothing to build.
var _fireworks: EndFireworks
var _dusk: MeshInstance3D
## The camera and screen the bursts were last placed for.
var _placed_for: Array = []
## The town's count of aims when a play() left everything as it stays; a town aimed since has hung its crown its own
## way. -1 while something still moves.
var _rests_at := -1


## `hangs_at` is the house height a party for one's crown hangs at, whether it is won or not; -1 for a party of more.
## `kept` is what the page has on the screen.
func setup(view: HouseTown, lots: Array[ViewLot], winners: Array[int], hangs_at := -1.0,
		kept: Array[Rect2] = []) -> void:
	_hangs_at = hangs_at
	_view = view
	_lots = lots
	_winners = winners
	_kept = kept
	_placed_for = []
	_rests_at = -1
	_ahead.clear()
	for i in _lots.size():
		var lot := _lots[i]
		if lot.free:
			continue
		_ahead.append_array(_toys.ready_steps(lot.look, false, not lot.here))
		if _winners.has(i):
			_ahead.append_array(_toys.ready_steps(_bare(lot.look), true, not lot.here))
	if _winners.is_empty():
		return
	if _fireworks == null:
		_fireworks = EndFireworks.new()
		add_child(_fireworks)
		_dusk = _sheet()
		add_child(_dusk)
	var inks: Array[Color] = []
	for i in _winners:
		inks.append(_lots[i].look.ink())
	_fireworks.paint(inks, DUSK * DUSK_MOST + DAY_TONE * (1.0 - DUSK_MOST))


func play(seconds: float) -> void:
	# The page stays open for as long as the players like: once all has come to rest on a town that stands, nothing is
	# worked out again until the town builds or is aimed, or setup() is called.
	var over := seconds >= RESTS_S and _view.ahead.left() == 0
	if over and _rests_at == _view.aims:
		return
	_rests_at = _view.aims if over and _ahead.is_empty() and _all_toys_stand() else -1
	if not _ahead.is_empty():
		var next: Step = _ahead.pop_front()
		next.run.call()
	var sits := HouseEnd.sits(seconds)
	for i in _lots.size():
		var toy := _view.toy_of(i)
		if _lots[i].free or toy == null:
			continue
		var wins := sits and _winners.has(i)
		if toy.get_meta(POSED, "") != str(wins):
			_toys.pose(toy, _bare(_lots[i].look) if wins else _lots[i].look, wins, not _lots[i].here)
			toy.set_meta(POSED, str(wins))
	_place_crowns(HouseEnd.down(seconds))
	_play_fireworks(seconds - HouseEnd.SITS_S)
	crown_seen = sits and not _winners.is_empty() and _view.toy_of(_winners[0]) != null
	# Placed only once every toy stands, and hidden where no sky is free for them.
	fireworks_seen = crown_seen and not _placed_for.is_empty() and _fireworks.visible \
		and seconds - HouseEnd.SITS_S < Finale.LASTS_S


func _all_toys_stand() -> bool:
	for i in _lots.size():
		if not _lots[i].free and _view.toy_of(i) == null:
			return false
	return true


## The town is every page's: the toys are dressed as they were and the one crown is left.
func leave() -> void:
	for i in _lots.size():
		var toy := _view.toy_of(i)
		if toy != null and toy.has_meta(POSED):
			_toys.pose(toy, _lots[i].look, _lots[i].cheers, not _lots[i].here)
			toy.remove_meta(POSED)
	var surround := _surround()
	if surround == null:
		return
	# The next page may have asked for the sky's crown before this one closed: whoever asks for it has the last word.
	# Hidden first: the town hangs a crown anew only when it is not as it was asked to be.
	(surround.get_node("Crown") as Node3D).visible = false
	if _view.crown_asked:
		_view.show_crown(true)
	for n in range(1, _lots.size()):
		var extra := surround.get_node_or_null("Crown%d" % n)
		if extra != null:
			surround.remove_child(extra)
			extra.free()


# The finale, the first rocket leaving as the crown sits.
func _play_fireworks(since: float) -> void:
	if _fireworks == null:
		return
	_place_fireworks()
	# A little a picture while the crown is on its way; all at once when they are about to be seen.
	_fireworks.place_next(since >= 0.0)
	_fireworks.play(since)
	var dark := DUSK_MOST * minf(clampf(since / DUSK_FALLS_S, 0.0, 1.0),
		clampf((Finale.LASTS_S + DUSK_LIFTS_S - since) / DUSK_LIFTS_S, 0.0, 1.0))
	(_dusk.material_override as ShaderMaterial).set_shader_parameter("dark", dark)
	_dusk.visible = dark > 0.0


# Worked out once for a camera and a screen, when every toy stands.
func _place_fireworks() -> void:
	var camera := _view.camera
	var screen := camera.get_viewport().get_visible_rect().size
	var seen: Array = [camera.global_transform, screen]
	if seen == _placed_for:
		return
	var deep := camera.position.length() + BEHIND
	var per_px := deep * tan(deg_to_rad(Layout.FOV_DEG) * 0.5) * 2.0 / screen.y
	_place_dusk(camera, deep + 0.5, screen * per_px)
	var taken := _kept.duplicate()
	var towers: Array[Rect2] = []
	var half := (Sizes.width(_lots.size()) + Sizes.ROOF_MORE) * 0.5
	for i in _lots.size():
		if _lots[i].free:
			continue
		var toy := _view.toy_of(i)
		if toy == null:
			return
		var wins := _winners.has(i)
		var box := _toy_box(toy, TOY_MARGIN + (CROWNED_MORE if wins else 0.0))
		taken.append(box)
		var foot := (toy.get_parent() as Node3D).position + toy.position
		var side := camera.unproject_position(foot + Vector3(half, 0, 0)).x - camera.unproject_position(foot).x
		var tower := Rect2(box.get_center().x - side, box.end.y, side * 2.0, screen.y - box.end.y)
		towers.insert(0 if wins else towers.size(), tower)
	_fireworks.place(camera, deep, taken, towers)
	_placed_for = seen


# What the toy covers on the screen, `over` higher than it stands.
func _toy_box(toy: Node3D, over: float) -> Rect2:
	var camera := _view.camera
	var foot := (toy.get_parent() as Node3D).position + toy.position
	var from := foot - Vector3(Layout.TOY_STANDING_HALF + TOY_MARGIN, TOY_MARGIN, Layout.TOY_DEEP_HALF)
	var all := AABB(from, Vector3(Layout.TOY_STANDING_HALF * 2.0 + TOY_MARGIN * 2.0, Layout.TOY_HIGH + over,
		Layout.TOY_DEEP_HALF * 2.0))
	var out := Rect2(camera.unproject_position(all.get_endpoint(0)), Vector2.ZERO)
	for i in range(1, 8):
		out = out.expand(camera.unproject_position(all.get_endpoint(i)))
	return out


# A sheet across the picture, facing the camera, from over its top down to where it meets the lawn.
func _place_dusk(camera: Camera3D, deep: float, seen: Vector2) -> void:
	var middle := camera.position - camera.basis.z * deep
	var up := camera.basis.y
	var top := seen.y * 0.6
	var bottom := -middle.y / up.y
	_dusk.transform = Transform3D(camera.basis.scaled_local(Vector3(seen.x * 1.2, top - bottom, 1)),
		middle + up * (top + bottom) * 0.5)


static func _sheet() -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = DUSK_SHADER
	material.set_shader_parameter("dusk", DUSK)
	material.set_shader_parameter("behind", DAY_TONE)
	var out := MeshInstance3D.new()
	out.name = "Dusk"
	out.mesh = QuadMesh.new()
	out.material_override = material
	out.visible = false
	return out


func _surround() -> Node3D:
	return _view.get_node_or_null("Built/Surroundings") as Node3D


# One crown's mesh, drawn once for each winner, each on its own way down.
func _place_crowns(share: float) -> void:
	var surround := _surround()
	if surround == null:
		return
	var first := surround.get_node("Crown") as Node3D
	# A crown nobody wins stays in its sky, over a house of the height to reach.
	if _winners.is_empty() and _hangs_at >= 0.0:
		first.visible = true
		HouseCrown.drop(first, 0.0, _hangs_at, Vector3.ZERO)
	var ontos: Array[Vector3] = []
	var middle := 0.0
	for i: int in _winners:
		var toy := _view.toy_of(i)
		if toy == null:
			return
		ontos.append((toy.get_parent() as Node3D).position + toy.position + Vector3(0, HouseCrown.HEAD_HIGH, 0))
		middle += ontos[-1].x
	# All sway the same way, so that they stay side by side.
	var sway := CROWN_SWAY if middle <= 0.0 else -CROWN_SWAY
	var large := CROWN_IN if ontos.size() == 1 else CROWNS_IN
	for n in ontos.size():
		var called := "Crown" if n == 0 else "Crown%d" % n
		var crown := surround.get_node_or_null(called) as Node3D
		if crown == null:
			crown = first.duplicate() as Node3D
			crown.name = called
			surround.add_child(crown)
		crown.visible = true
		var high := _over_the_picture(ontos[n].z, large)
		HouseCrown.put(crown, HouseEnd.crown_foot(share, high, ontos[n], sway),
			lerpf(large, HouseCrown.LOW_SIZE, share))


# The height of a crown's foot from which all of it is over the screen's upper edge.
func _over_the_picture(z: float, size: float) -> float:
	var camera := _view.camera
	var top := Vector2(camera.get_viewport().get_visible_rect().size.x * 0.5, 0.0)
	var from := camera.project_ray_origin(top)
	var way := camera.project_ray_normal(top)
	var front := z + Crown.RIM_RADIUS * HouseCrown.SCALE * size
	return from.y + way.y * (front - from.z) / way.z + CROWN_OUT


static func _bare(look: PlayerLook) -> PlayerLook:
	var out := look.copy()
	out.hat = ""
	return out
