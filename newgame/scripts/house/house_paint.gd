## The one material of every trophy house (house_paint.gdshader) and the two things that are written to it: the clock,
## once a picture however many houses there are, and every few seconds the one prize of the street that hops.
extends RefCounted

const Motion := preload("res://scripts/house/house_motion.gd")
const SHADER := preload("res://scripts/house/house_paint.gdshader")

## The hops are drawn from this seed, so that a run can be made again.
const SEED := 20261225

static var _material: ShaderMaterial
## One per house in the tree; each answers with the ids of the prizes it shows.
static var _houses: Array[Callable] = []
static var _random := RandomNumberGenerator.new()
static var _clock := 0.0
static var _next_hop := Motion.HOP_EVERY_S
static var _hop := Vector2(Motion.NO_PRIZE, 0.0)
static var _frame := -1
static var _still := false


static func material() -> ShaderMaterial:
	if _material == null:
		_material = _made()
	return _material


## Holds every prize and flag where it rests, and the clock with them: for a pause, and while a new floor falls in.
static func still(on: bool) -> void:
	_still = on
	material().set_shader_parameter("moving", 0.0 if on else 1.0)


static func is_still() -> bool:
	return _still


static func join(ids: Callable) -> void:
	if not _houses.has(ids):
		_houses.append(ids)


static func leave(ids: Callable) -> void:
	_houses.erase(ids)


## Moves the clock on by a picture's time; every house calls this and the first one of a picture counts.
static func tick(delta_s: float, frame: int) -> void:
	if _still or frame == _frame:
		return
	_frame = frame
	_clock += delta_s
	if _clock >= _next_hop:
		_next_hop = _clock + Motion.HOP_EVERY_S
		_hop = Vector2(_pick(), _clock)
		material().set_shader_parameter("hop", _hop)
	material().set_shader_parameter("clock", _clock)


static func clock() -> float:
	return _clock


## (the id of the prize that hopped last, the clock at its start).
static func hop() -> Vector2:
	return _hop


static func _pick() -> int:
	var all := PackedInt32Array()
	for ids in _houses:
		var more: PackedInt32Array = ids.call()
		all.append_array(more)
	return Motion.NO_PRIZE if all.is_empty() else all[_random.randi() % all.size()]


static func _made() -> ShaderMaterial:
	_random.seed = SEED
	var out := ShaderMaterial.new()
	out.shader = SHADER
	var uniforms: Dictionary[String, Variant] = {
		"id_color": Motion.ID_COLOR, "kind_step": Motion.KIND_STEP, "gleam_step": Motion.GLEAM_STEP,
		"share_span": Motion.SHARE_SPAN, "sway_slope": Motion.SWAY_SLOPE, "bob_squash": Motion.BOB_SQUASH,
		"period_least_s": Motion.PERIOD_LEAST_S, "period_spread_s": Motion.PERIOD_SPREAD_S,
		"period_per": Vector2(Motion.PERIOD_PER_COLOR, Motion.PERIOD_PER_PART),
		"phase_per": Vector2(Motion.PHASE_PER_COLOR, Motion.PHASE_PER_PART),
		"hop_seconds": Motion.HOP_SECONDS, "hop_squash": Motion.HOP_SQUASH, "hop_lift": Motion.HOP_LIFT,
		"hop_crouch": Motion.HOP_CROUCH, "gleam_every_s": Motion.GLEAM_EVERY_S,
		"gleam_seconds": Motion.GLEAM_SECONDS, "gleam_slant": Motion.GLEAM_SLANT, "gleam_reach": Motion.GLEAM_REACH,
		"gleam_wide": Motion.GLEAM_WIDE, "gleam_strength": Motion.GLEAM_STRENGTH, "flag_wave": Motion.FLAG_WAVE,
		"flag_deep": Motion.FLAG_DEEP, "flag_hz": Motion.FLAG_HZ, "flag_waves": Motion.FLAG_WAVES,
		"flag_long": Motion.FLAG_LONG,
	}
	for name: String in uniforms:
		out.set_shader_parameter(name, uniforms[name])
	return out
