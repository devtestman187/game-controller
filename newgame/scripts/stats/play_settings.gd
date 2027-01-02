## The choices made in "Settings" that the play stats name, read from their files at the moment they are sent.
extends RefCounted

const RaceFile := preload("res://scripts/race/race_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")

const STICK_KNOB := "stick_size"


## camera (the view's number), tilt (degrees), stick (its size in percent) and floating.
static func of(race: RaceFile, tuning_path: String) -> Dictionary:
	var options := Sliders.load_from(race)
	var tuning := Tuning.from_text(GraphicsFile.new(tuning_path).read())
	var out := {"camera": int(options.camera_view), "tilt": roundi(options.camera_tilt_deg),
		"floating": tuning.floating_stick}
	for knob in Tuning.knobs():
		if knob.key == STICK_KNOB:
			out["stick"] = roundi(tuning.shown(knob))
	return out
