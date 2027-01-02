## What a race is started with: the values a player can set, and the lap count. The session clamps them.
extends RefCounted

const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")

## The car speed setting's range; 1 is today's pace.
const CAR_SPEED_MIN := 1.0
const CAR_SPEED_MAX := 5.0
## Where a player starts: twice the rules' own pace.
const CAR_SPEED_DEFAULT := 2.0
## The bump strength setting's range: 0 is today's bump, 1 the strong kick.
const BUMP_STRENGTH_MIN := 0.0
const BUMP_STRENGTH_MAX := 2.0
## Where a player starts: between the strong kick, which players hardly notice, and the strongest.
const BUMP_STRENGTH_DEFAULT := 1.5
## The lap counts a host can choose.
const LAP_CHOICES: Array[int] = [3, 5, 7, 10]
## The car size setting's range, as a share of the model as drawn. It changes the picture, never the rules.
const CAR_SIZE_MIN := 0.5
const CAR_SIZE_MAX := 1.0
## Where the computer drivers start: half strength.
const DRIVER_STRENGTH_DEFAULT := 0.5
## The track on screen: the camera, the town and the small map are made for it.
const DEFAULT_TRACK_ID := "loop_b"

var car_speed := CAR_SPEED_DEFAULT
var bump_strength := BUMP_STRENGTH_DEFAULT
var car_size := CAR_SIZE_MAX
## In tiles; the range is the rules' own.
var jump_tiles := 1.0
var driver_strength := DRIVER_STRENGTH_DEFAULT
var help := SteeringHelp.Help.LIGHT
## 0 is today's drift ("Old"), 1 the "New" one.
var drift := 0
var laps := Rules.LAPS_NORMAL
## The view of the race for one, and the tilt of the two views from above. They change the picture, never the rules.
var camera_view := CameraAbove.View.NEAR
var camera_tilt_deg := CameraAbove.TILT_START_DEG
## A RallyTrack id. Not a player's setting: it is not saved and is on no page.
var track_id := DEFAULT_TRACK_ID
