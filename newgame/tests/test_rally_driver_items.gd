## The computer driver keeps its own list of a track's bolts and pads. It must steer for what lies on the road it
## drives now, also when the track has been given other items.
extends "res://tests/rally/rally_items_case.gd"

const Plan := preload("res://scripts/rally/rally_driver_plan.gd")
const Line := preload("res://scripts/rally/rally_driver_line.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")


func test_the_driver_steers_for_the_nearest_bolt_or_pad_the_track_has_now() -> void:
	var on_road: Array[ItemSpec] = [ItemSpec.new(ItemSpec.Kind.SHIELD, 8.5, -0.3),
			ItemSpec.new(ItemSpec.Kind.PAD, 9.5, -0.9), ItemSpec.new(ItemSpec.Kind.BOLT, 9.0, 0.5)]
	var track := track_with(on_road)
	var slots: Array[RallySlot] = [RallySlot.new("c0", RallySlot.Kind.CPU)]
	var sim := RallySim.new(track, slots, RallySettings.new(), RallySim.seeded_draw(1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	# At full strength the driver goes for every item.
	var plan := Plan.new(1.0, rng, Line.new(0))
	# From 8.0 the shield is no target; the bolt at 9.0 is 1.0 ahead, the pad at 9.5 is farther.
	_aims(plan.aim(sim, sim.cars["c0"], 8.0), 0.5, 1.0, "the bolt")
	# Past the bolt: the pad, 0.4 ahead, its -0.9 held to the 0.6 the driver goes off the middle.
	_aims(plan.aim(sim, sim.cars["c0"], 9.1), -0.6, 0.4, "then the pad")
	var others: Array[ItemSpec] = [ItemSpec.new(ItemSpec.Kind.PAD, 10.0, 0.2)]
	track.items = others
	_aims(plan.aim(sim, sim.cars["c0"], 9.1), 0.2, 0.9, "the new track's pad")


func _aims(got: Vector2, lateral: float, ahead: float, what: String) -> void:
	near(got.x, lateral, 1e-6, what + ", across")
	near(got.y, ahead, 1e-6, what + ", ahead")
