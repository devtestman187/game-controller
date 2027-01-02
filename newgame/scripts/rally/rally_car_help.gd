## The Light and Strong steering help of a car (rally_car.gd): how fast it turns the nose, and where to.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const CarEdges := preload("res://scripts/rally/rally_car_edges.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")


## The help's turn rate for a car by a wall or not, steered or not; 0 for no help.
static func rate(near: bool, help: SteeringHelp.Help, steered: bool, on_grass: bool) -> float:
	if near:
		# On the grass it beats a held stick by that whole rate, so the car is soon along the road again.
		var held := Rules.STEER_RATE_RAD_PER_S if on_grass and steered else 0.0
		return Rules.WALL_TURN_RATE_RAD_PER_S + held
	if help == SteeringHelp.Help.STRONG and not steered:
		return Rules.STRONG_ALIGN_RATE_RAD_PER_S
	return 0.0


## The nose eased toward the road by `most` at the most.
static func eased(pose: CarEdges.Pose, track: RallyTrack, grass_side: float, most: float) -> float:
	var along := track.tangent_at(track.nearest_progress(pose.x, pose.y))
	# On the grass the way back leads toward the road, not only along it (grass_side is 0 elsewhere).
	var back := grass_side * deg_to_rad(Rules.EDGE_GRASS_HELP_IN_DEG)
	var error := fposmod(atan2(along.y, along.x) - back - pose.heading, TAU)
	if error > PI:
		error -= TAU
	return pose.heading + clampf(error, -most, most)
