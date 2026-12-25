## The one material of every trophy house (house_paint.gdshader) and what is written to it: the clock, once a picture
## however many houses there are, every few seconds the one prize of the street that hops, and, only while the street
## comes to rest or starts again, how much it moves.
extends RefCounted

const Motion := preload("res://scripts/house/house_motion.gd")
const SHADER := preload("res://scripts/house/house_paint.gdshader")

## The hops are drawn from this seed, so that a run can be made again.
const SEED := 20261225
## From moving to rest and back: quick, and no snap.
const EASE_S := 0.33

static var _material: ShaderMaterial
## One per house in the tree; each answers with the ids of the prizes it shows.
static var _houses: Array[Callable] = []
static var _random := RandomNumberGenerator.new()
static var _clock := 0.0
static var _next_hop := Motion.HOP_EVERY_S
static var _hop := Vector2(Motion.NO_PRIZE, 0.0)
static var _frame := -1
## Who holds the street still, each under its own name, so that one letting go never undoes another.
static var _holds: Dictionary[StringName, bool] = {}
## 1 moving, 0 at rest.
static var _ease := 1.0


static func material() -> ShaderMaterial:
	if _material == null:
		_material = _made()
	return _material


## Brings every prize and flag to rest, and holds the clock: for a pause, and while a new floor falls in. They ease
## there and back over EASE_S of the pictures that follow, and stay so while anyone holds. When the last house leaves
## the tree every hold ends, so none can outlive the street it was for.
static func hold(who: StringName) -> void:
	_holds[who] = true


static func release(who: StringName) -> void:
	_holds.erase(who)


static func is_still() -> bool:
	return not _holds.is_empty()


static func join(ids: Callable) -> void:
	if not _houses.has(ids):
		_houses.append(ids)


static func leave(ids: Callable) -> void:
	_houses.erase(ids)
	if _houses.is_empty():
		_holds.clear()


## Moves the clock on by a picture's time; every house calls this and the first one of a picture counts.
static func tick(delta_s: float, frame: int) -> void:
	if frame == _frame:
		return
	_frame = frame
	var want := 0.0 if is_still() else 1.0
	if _ease != want:
		_ease = move_toward(_ease, want, delta_s / EASE_S)
		material().set_shader_parameter("moving", _ease)
	if is_still():
		return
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
		"depth_kept": Motion.DEPTH_KEPT, "light_depth": Motion.LIGHT_DEPTH, "turn_flat": Motion.TURN_FLAT,
		"turn_most": deg_to_rad(Motion.TURN_DEG), "shown_most": deg_to_rad(Motion.SHOWN_MOST_DEG),
		"turn_period_least_s": Motion.TURN_PERIOD_LEAST_S, "turn_period_spread_s": Motion.TURN_PERIOD_SPREAD_S,
		"turn_period_per": Vector2(Motion.TURN_PERIOD_PER_COLOR, Motion.TURN_PERIOD_PER_PART),
		"turn_phase_per": Vector2(Motion.TURN_PHASE_PER_COLOR, Motion.TURN_PHASE_PER_PART),
		"pivot_reach": Motion.PIVOT_REACH, "pivot_steps": Motion.PIVOT_STEPS, "lift_steps": Motion.LIFT_STEPS,
		"hop_lift_most": Motion.HOP_LIFT_MOST, "hop_seconds": Motion.HOP_SECONDS, "hop_crouch": Motion.HOP_CROUCH,
		"hop_squash": Motion.HOP_SQUASH, "hop_tuck": Motion.HOP_TUCK, "hop_land": Motion.HOP_LAND,
		"hop_spring": Motion.HOP_SPRING, "gleam_every_s": Motion.GLEAM_EVERY_S,
		"gleam_seconds": Motion.GLEAM_SECONDS, "gleam_slant": Motion.GLEAM_SLANT, "gleam_reach": Motion.GLEAM_REACH,
		"gleam_wide": Motion.GLEAM_WIDE, "gleam_strength": Motion.GLEAM_STRENGTH, "flag_wave": Motion.FLAG_WAVE,
		"flag_deep": Motion.FLAG_DEEP, "flag_hz": Motion.FLAG_HZ, "flag_waves": Motion.FLAG_WAVES,
		"flag_long": Motion.FLAG_LONG,
	}
	for name: String in uniforms:
		out.set_shader_parameter(name, uniforms[name])
	return out
