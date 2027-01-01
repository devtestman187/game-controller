## One firework of the finale: Shape Race's spark mesh and shader with one ball of its own, so that each burst has its
## own place, color and time. Shape Race's show is not touched.
extends "res://scripts/shape/shape_fireworks.gd"

const Finale := preload("res://scripts/house/house_end_sky.gd")

## The ball's reach in stage units; the node's size turns it into pixels.
const REACH := 18.0
## The inner ball's reach beside the outer one's.
const INNER_REACH := 0.55
## Sparks this much larger than Shape Race's: seen from across a room over a lighter sky.
const SPARK_SIZE := 1.9
## The air's brake, the sparks' weight (they sink less than Shape Race's, to stay in their free sky) and the tail's
## length in seconds.
const BRAKE := 10.0
const WEIGHT := 7.0
const TAIL_S := 0.14
## The rocket starts this many reaches under its burst, behind the houses.
const RISE := 2.4
## A crackle that never starts.
const NEVER_S := 9.0

static var _shared: MultiMesh

## Which of the finale's bursts this is.
var _nth := 0


func be(nth: int) -> void:
	_nth = nth
	name = "Burst%d" % nth


func set_colors(first: Color, second: Color, ember: Color, behind: Vector3) -> void:
	var paint := material_override as ShaderMaterial
	paint.set_shader_parameter("paint_a", _colors([first, first, first] as Array[Color]))
	paint.set_shader_parameter("paint_b", _colors([second, second, second] as Array[Color]))
	paint.set_shader_parameter("ember", _colors([ember, ember, ember] as Array[Color]))
	paint.set_shader_parameter("behind", behind)


## Where it opens, in stage units.
func put(at: Vector2) -> void:
	var paint := material_override as ShaderMaterial
	var place := Vector4(at.x, at.y, Finale.opens_s(_nth), REACH)
	var air := Vector4(BRAKE, WEIGHT, TAIL_S, Finale.LIVES_S[_nth])
	var more := Vector4(0.0, NEVER_S, Finale.CLIMB_S, at.y - REACH * RISE)
	paint.set_shader_parameter("place", PackedVector4Array([place, place, place]))
	paint.set_shader_parameter("air", PackedVector4Array([air, air, air]))
	paint.set_shader_parameter("more", PackedVector4Array([more, more, more]))


## t_s: the time since the crown sat.
func set_time(t_s: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("now", t_s)
	visible = Finale.alive(_nth, t_s)


# Every burst has the same sparks: what differs is in its material and its place.
func _sparks() -> MultiMesh:
	if _shared == null:
		_shared = super()
	return _shared


func _write_sparks() -> void:
	_ball(0, Finale.OUTER, 1.0, false)
	_ball(0, Finale.INNER, INNER_REACH, true)
	for i in _numbers.size():
		var numbers := _numbers[i]
		numbers.a *= SPARK_SIZE
		_numbers[i] = numbers
	_add(Color(0, 0, 0, 0), Color(Kind.ROCKET, 0, 0.5, 1.0))
	_add(Color(0, 0, 0, 0), Color(Kind.CORE, 0, 0.5, 1.0))
	for i in LITTER_PER_ROCKET:
		var way := _on_ball(i, LITTER_PER_ROCKET)
		_add(Color(way.x, way.y, way.z, 1.0), Color(Kind.LITTER, 0, (i + 0.5) / LITTER_PER_ROCKET, 1.0))
