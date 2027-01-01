## What lies under each car on the big screen: a disc in the seat's color under a player's car, a plain shadow under a
## computer car. All shadows are one draw and all discs another. Cars are named by their index in the grid's order by
## the one who places them, and by their id by the one who reads.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
## Keeps both grounds over the road. One mesh serves every seat: its marked corners take the instance's color.
const DISC_SHADER := preload("res://scripts/race/race_disc.gdshader")

## The disc, as half widths in units before the car's scale, and how wide its rim in the seat's full color is. The
## middle inside it is pale, so that the car stands out against it.
const HALO := Vector2(2.4, 3.0)
const HALO_RIM := 0.7
## How much of the seat's color the middle keeps over white.
const PALE_SHARE := 0.25
const DISC_CORNERS := 24
## The middle lies this far over the rim, and each car's disc this far over the one before it, in units before the
## car's scale: at one height two that overlap would flicker.
const FILL_UP := 0.006
const CAR_UP := 0.012
## The computer car's shadow, as half widths in units before the car's scale.
const SHADE := Vector2(1.5, 1.8)
## A MultiMesh's buffer holds, for each instance, three rows of four numbers for its place and then, for a disc, a
## tint and the seat's color, four numbers each. The tint is white, so that it colors nothing: without one, the
## Compatibility renderer tinted the disc green. The whole buffer is written, which the headless renderer keeps too,
## so that the tests read what is drawn.
const PLACE_NUMBERS := 12
const COLOR_NUMBERS := 4

var _ids: Array[String] = []
## The draws, and each one's buffer.
var _multis: Array[MultiMesh] = []
var _buffers: Array[PackedFloat32Array] = []
## Per car: its draw, where its numbers start in that draw's buffer and how high its disc is lifted.
var _draw_of: Array[int] = []
var _starts: Array[int] = []
var _lifts: Array[float] = []
## Per car: where its ground lies, without the lift.
var _places: Array[Transform3D] = []


func _init(kit: Kit, looks: Array[CarLook], players: Array[RacePlayer], parent: Node) -> void:
	var seated: Array[String] = []
	for player in players:
		seated.append(player.id)
	var shadowed: Array[CarLook] = []
	var disced: Array[CarLook] = []
	for i in looks.size():
		var seat := seated.has(looks[i].id)
		(disced if seat else shadowed).append(looks[i])
		_ids.append(looks[i].id)
		_lifts.append(CAR_UP * i if seat else 0.0)
		_places.append(Transform3D.IDENTITY)
	_draw_of.resize(looks.size())
	_starts.resize(looks.size())
	# A draw with no car in it is not made at all.
	if not shadowed.is_empty():
		_add_draw(kit.multi(shade_mesh(), "Shadows", [], false, parent), shadowed, false)
	if not disced.is_empty():
		_add_draw(kit.multi(disc_mesh(), "Discs", [], false, parent), disced, true)


## The plain shadow's mesh, which the race for one puts under each of its cars too.
static func shade_mesh() -> ArrayMesh:
	return Kept.mesh(&"shade", func() -> ArrayMesh:
		var shade := Models.Mesher.new()
		shade.disc(Vector3.ZERO, SHADE, Kit.ROAD.darkened(0.4))
		return shade.mesh(_material()))


## The disc in the seat's color under a player's car, kept like the shadow.
static func disc_mesh() -> ArrayMesh:
	return Kept.mesh(&"disc", _disc_mesh)


## Lays a car's ground there.
func place(i: int, at: Transform3D) -> void:
	_places[i] = at
	var drawn := at * _lift(i)
	var draw := _draw_of[i]
	var from := _starts[i]
	# Three rows of four, written out: loops with indexing cost twice as much, and this runs for every car.
	var x := drawn.basis.x
	var y := drawn.basis.y
	var z := drawn.basis.z
	var origin := drawn.origin
	_buffers[draw][from] = x.x
	_buffers[draw][from + 1] = y.x
	_buffers[draw][from + 2] = z.x
	_buffers[draw][from + 3] = origin.x
	_buffers[draw][from + 4] = x.y
	_buffers[draw][from + 5] = y.y
	_buffers[draw][from + 6] = z.y
	_buffers[draw][from + 7] = origin.y
	_buffers[draw][from + 8] = x.z
	_buffers[draw][from + 9] = y.z
	_buffers[draw][from + 10] = z.z
	_buffers[draw][from + 11] = origin.z


## Draws the grounds where they were last laid or moved to, each draw's whole buffer at once.
func write() -> void:
	for draw in _multis.size():
		_multis[draw].buffer = _buffers[draw]


## Moves a car's ground along.
func shift(i: int, by: Vector3) -> void:
	place(i, Transform3D(_places[i].basis, _places[i].origin + by))


## Where the ground under this car lies.
func place_of(id: String) -> Transform3D:
	return _places[_ids.find(id)]


## Where its mesh is drawn: its place, a disc lifted over it.
func drawn_of(id: String) -> Transform3D:
	var i := _ids.find(id)
	return _places[i] * _lift(i)


func mesh_of(id: String) -> Mesh:
	return _multis[_draw_of[_ids.find(id)]].mesh


func _lift(i: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, _lifts[i], 0))


# Gives these cars the instances of an empty MultiMesh, and a disc its seat's color.
func _add_draw(node: MultiMeshInstance3D, looks: Array[CarLook], colored: bool) -> void:
	var many := node.multimesh
	# Only an empty MultiMesh takes a new format.
	many.use_colors = colored
	many.use_custom_data = colored
	many.instance_count = looks.size()
	var stride := PLACE_NUMBERS + (2 * COLOR_NUMBERS if colored else 0)
	var buffer := PackedFloat32Array()
	buffer.resize(stride * looks.size())
	for slot in looks.size():
		var i := _ids.find(looks[slot].id)
		_draw_of[i] = _multis.size()
		_starts[i] = slot * stride
		if colored:
			var color := PlayerColors.of(looks[slot].color)
			var tint := slot * stride + PLACE_NUMBERS
			for part in COLOR_NUMBERS:
				buffer[tint + part] = 1.0
				buffer[tint + COLOR_NUMBERS + part] = color[part]
	_multis.append(many)
	_buffers.append(buffer)


# The rim in the seat's color, its corners marked with a 1 in their UV, and inside it the pale middle, marked 2.
static func _disc_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	# The rim is a ring, not a whole disc under the middle: held over the road, the two would cross each other.
	var inner := HALO - Vector2.ONE * HALO_RIM
	for i in DISC_CORNERS:
		var a := Vector2.from_angle(TAU * i / DISC_CORNERS)
		var b := Vector2.from_angle(TAU * (i + 1) / DISC_CORNERS)
		m.quad(PackedVector3Array([_on_ground(a * inner), _on_ground(a * HALO), _on_ground(b * HALO),
			_on_ground(b * inner)]), Kit.WHITE)
	m.disc(Vector3(0, FILL_UP, 0), inner, Kit.WHITE, DISC_CORNERS)
	var arrays := m.mesh(null).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var marks := PackedVector2Array()
	for p in points:
		marks.append(Vector2(2.0 if p.y > FILL_UP / 2.0 else 1.0, 0.0))
	arrays[Mesh.ARRAY_TEX_UV] = marks
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, _material())
	return out


static func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, 0, at.y)


## One disc drawn as the cars' discs are (instances with a color and custom data, which makes a shader of their own),
## for the loading screen (race_effects.gd). The caller owns the node.
static func warm_up_node() -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _disc_mesh()
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	var out := MultiMeshInstance3D.new()
	out.name = "WarmUp"
	out.multimesh = many
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = DISC_SHADER
	material.set_shader_parameter("pale_share", PALE_SHARE)
	return material
