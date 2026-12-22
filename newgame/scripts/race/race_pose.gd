## One car as it is drawn at one moment. Kept and filled again, so that drawing makes nothing new.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

## In tiles.
var at := Vector2.ZERO
var heading := 0.0
## How far the drift turns the nose past the heading.
var nose := 0.0
## Tiles along the loop with no wrap: what the wheels have rolled, and where the camera is.
var distance := 0.0
var airborne := false
var jump_progress := 0.0


func take(car: RallyCar, track: RallyTrack) -> void:
	at = Vector2(car.x, car.y)
	heading = car.heading
	nose = car.drift_nose_offset_rad() if car.drifting() else 0.0
	distance = car.race_distance(track)
	airborne = car.airborne()
	jump_progress = car.jump_progress()
