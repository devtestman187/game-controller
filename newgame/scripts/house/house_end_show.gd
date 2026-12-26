## What the end of a party does to the standing town, `seconds` after it was seen: a crown for each winner comes down
## from the one place in the sky onto their toy, and when it sits the winners cheer, without the hat that would be
## under the crown. The other toys hang their arms. No toy is made anew: its meshes are changed, and leave() gives
## them back. A child of the town while the end page shows it.
extends Node3D

const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const HouseTown := preload("res://scripts/house/house_town.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const HouseEnd := preload("res://scripts/house/house_end.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Step := preload("res://scripts/town/town_step.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## A toy's meta: the pose this show last gave it.
const POSED := &"end_pose"
## The crown waits with its middle this far down the screen, where there is sky: the camera is the board's and does not
## step back for it.
const SKY_SHARE := 0.24
## From the crown's foot to its middle, in town units, as large as it is in the sky.
const CROWN_HALF_HIGH := 1.6
## The camera looks down, so the waiting crown's highest point on the screen is a tip at its back: this far over the
## foot and behind the middle (town units). It stays this share of the screen's height under the top.
const CROWN_TIP_UP := 3.65
const CROWN_TIP_BACK := 2.8
const TOP_SHARE := 0.015
## The evening behind the houses, so that the fireworks show as they do in Shape Race's: its color, how much of the
## sky it covers, and how long it takes to fall and to lift.
const DUSK := Color("#1d2657")
const DUSK_MOST := 0.62
const DUSK_FALLS_S := 0.4
const DUSK_LIFTS_S := 0.8
## Down this share of the sheet the evening is full; under it, it fades to nothing where the sheet meets the lawn.
const DUSK_FULL_TO := 0.6
## The fireworks burst this far behind the houses, in town units, and in front of the small houses at the back.
const BEHIND := 8.0
## Where each of the three opens, in shares of the screen: beside and over the houses, under the title.
const BURSTS_AT: Array[Vector2] = [Vector2(0.17, 0.36), Vector2(0.83, 0.34), Vector2(0.67, 0.27)]
## The widest ball's reach as a share of the screen's height.
const BURST_REACH := 0.13
## The second color of a burst and its dying ember, from the winner's color.
const SECOND_LIGHTER := 0.35
const EMBER_DARKER := 0.3

var _view: HouseTown
var _hangs_at := -1.0
var _lots: Array[ViewLot] = []
## The places in _lots whose players win the crown.
var _winners: Array[int] = []
var _toys := Toy.new(Kit.new())
## The meshes a pose will need, made one a picture while the crown is on its way.
var _ahead: Array[Step] = []
## Made with the crown still on its way, so that the landing has nothing to build.
var _fireworks: Fireworks
var _warm_up: MultiMeshInstance3D
var _dusk: MeshInstance3D


## `hangs_at` is the house height a party for one's crown hangs at, whether it is won or not; -1 for a party of more,
## whose crown waits in the sky.
func setup(view: HouseTown, lots: Array[ViewLot], winners: Array[int], hangs_at := -1.0) -> void:
	_hangs_at = hangs_at
	_view = view
	_lots = lots
	_winners = winners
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
		_fireworks = Fireworks.new()
		_fireworks.name = "Fireworks"
		add_child(_fireworks)
		_warm_up = Fireworks.warm_up_node()
		add_child(_warm_up)
		_dusk = _sheet()
		add_child(_dusk)
	_paint_fireworks()


func play(seconds: float) -> void:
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
	(surround.get_node("Crown") as Node3D).visible = false
	for n in range(1, _lots.size()):
		var extra := surround.get_node_or_null("Crown%d" % n)
		if extra != null:
			surround.remove_child(extra)
			extra.free()


# One round of the three, the first rocket leaving as the crown sits.
func _play_fireworks(since: float) -> void:
	if _fireworks == null:
		return
	_place_fireworks()
	_fireworks.set_time(Fireworks.begins_s() + since if since >= 0.0 else -1.0)
	var lasts := Fireworks.ends_s() - Fireworks.begins_s()
	var dark := DUSK_MOST * minf(clampf(since / DUSK_FALLS_S, 0.0, 1.0),
		clampf((lasts + DUSK_LIFTS_S - since) / DUSK_LIFTS_S, 0.0, 1.0))
	(_dusk.material_override as StandardMaterial3D).albedo_color.a = dark
	_dusk.visible = dark > 0.0
	if _warm_up != null and since >= 0.0:
		_warm_up.queue_free()
		_warm_up = null


func _paint_fireworks() -> void:
	var first := PackedVector3Array()
	var second := PackedVector3Array()
	var ember := PackedVector3Array()
	for n in BURSTS_AT.size():
		var ink := _lots[_winners[n % _winners.size()]].look.ink()
		first.append(_rgb(ink))
		second.append(_rgb(ink.lightened(SECOND_LIGHTER)))
		ember.append(_rgb(ink.darkened(EMBER_DARKER)))
	var paint := _fireworks.material_override as ShaderMaterial
	paint.set_shader_parameter("paint_a", first)
	paint.set_shader_parameter("paint_b", second)
	paint.set_shader_parameter("ember", ember)


# The stage faces the camera, behind the houses, its places and size worked out from the screen.
func _place_fireworks() -> void:
	var camera := _view.camera
	var screen := camera.get_viewport().get_visible_rect().size
	var deep := camera.position.length() + BEHIND
	var per_px := deep * tan(deg_to_rad(Layout.FOV_DEG) * 0.5) * 2.0 / screen.y
	var reach := Fireworks.PLACES[2].w
	var size := BURST_REACH * screen.y * per_px / reach
	_fireworks.transform = Transform3D(camera.basis.scaled(Vector3.ONE * size),
		camera.position - camera.basis.z * deep)
	var places := PackedVector4Array()
	for n in BURSTS_AT.size():
		var at := (BURSTS_AT[n] - Vector2(0.5, 0.5)) * screen * per_px / size
		places.append(Vector4(at.x, -at.y, Fireworks.PLACES[n].z, Fireworks.PLACES[n].w))
	_fireworks.set_places(places)
	if _warm_up != null:
		_warm_up.transform = _fireworks.transform
	_place_dusk(camera, deep + 0.5, screen * per_px)


# A sheet across the picture, facing the camera, from over its top down to where it meets the lawn.
func _place_dusk(camera: Camera3D, deep: float, seen: Vector2) -> void:
	var middle := camera.position - camera.basis.z * deep
	var up := camera.basis.y
	var top := seen.y * 0.6
	var bottom := -middle.y / up.y
	_dusk.transform = Transform3D(camera.basis.scaled_local(Vector3(seen.x * 1.2, top - bottom, 1)),
		middle + up * (top + bottom) * 0.5)


static func _sheet() -> MeshInstance3D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, DUSK_FULL_TO, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill_to = Vector2(0, 1)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	material.albedo_color = Color(DUSK, 0.0)
	var out := MeshInstance3D.new()
	out.name = "Dusk"
	out.mesh = QuadMesh.new()
	out.material_override = material
	out.visible = false
	return out


func _surround() -> Node3D:
	return _view.get_node_or_null("Built/Surroundings") as Node3D


# One crown's mesh, drawn once for each winner: they start as one and part on the way down.
func _place_crowns(share: float) -> void:
	var surround := _surround()
	if surround == null:
		return
	var first := surround.get_node("Crown") as Node3D
	# drop() hangs the crown over a house of this height.
	# A crown nobody wins stays at its own height; one that is won waits in the sky like any other.
	var stays := _winners.is_empty() and _hangs_at >= 0.0
	var from := _hangs_at if stays else _sky_foot() - Layout.TOY_HIGH - Surround.CROWN_GAP
	if stays:
		first.visible = true
		Surround.drop(first, 0.0, from, Vector3.ZERO)
	var n := 0
	for i: int in _winners:
		var toy := _view.toy_of(i)
		if toy == null:
			continue
		var called := "Crown" if n == 0 else "Crown%d" % n
		var crown := surround.get_node_or_null(called) as Node3D
		if crown == null:
			crown = first.duplicate() as Node3D
			crown.name = called
			surround.add_child(crown)
		var onto := (toy.get_parent() as Node3D).position + toy.position + Vector3(0, Surround.HEAD_HIGH, 0)
		crown.visible = true
		Surround.drop(crown, share, from, onto)
		n += 1


# The height of the waiting crown's foot: in the sky, and never under the toys.
func _sky_foot() -> float:
	var camera := _view.camera
	var screen := camera.get_viewport().get_visible_rect().size
	var at := Vector2(screen.x * 0.5, screen.y * SKY_SHARE)
	var from := camera.project_ray_origin(at)
	var way := camera.project_ray_normal(at)
	var seen := from.y - way.y * from.z / way.z
	var at_top := Vector2(at.x, screen.y * TOP_SHARE)
	var top_from := camera.project_ray_origin(at_top)
	var top_way := camera.project_ray_normal(at_top)
	var highest := top_from.y + top_way.y * (-CROWN_TIP_BACK - top_from.z) / top_way.z
	return minf(seen - CROWN_HALF_HIGH, highest - CROWN_TIP_UP)


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)


static func _bare(look: PlayerLook) -> PlayerLook:
	return PlayerLook.new(look.color, "")
