## One finished speed run as it is kept and shown: which row it was, the two toggles, when, and the panel's rows.
extends RefCounted

## The row of the start page that was run.
var title := ""
var smoother_motion := false
var super_resolution := false
## Local day and time, "YYYY-MM-DD HH:MM".
var at := ""
## The numbers of the end panel.
var rows: Array[String] = []


## What a panel shows: two rows that tell runs apart, then the numbers.
func shown_rows() -> Array[String]:
	var out: Array[String] = [
		"%s, %s" % [title, at],
		"Smoother motion: %s, Super resolution: %s" % [_on_off(smoother_motion), _on_off(super_resolution)],
	]
	out.append_array(rows)
	return out


static func _on_off(on: bool) -> String:
	return "On" if on else "Off"
