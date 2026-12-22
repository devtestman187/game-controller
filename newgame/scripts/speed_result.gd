## One entry of "Last results", as it is kept and shown: which row it was, when, the panel's rows and, for a speed
## run, the two toggles.
extends RefCounted

## The row of the start page that was run.
var title := ""
var smoother_motion := false
var super_resolution := false
## A search for a host, not a speed run: it has no toggles, and its own count of kept entries.
var search := false
## Local day and time, "YYYY-MM-DD HH:MM".
var at := ""
## The numbers of the end panel.
var rows: Array[String] = []


## What a panel shows: the rows that tell entries apart, then the numbers.
func shown_rows() -> Array[String]:
	var out: Array[String] = ["%s, %s" % [title, at]]
	if not search:
		out.append("Smoother motion: %s, Super resolution: %s" % [_on_off(smoother_motion),
			_on_off(super_resolution)])
	out.append_array(rows)
	return out


static func _on_off(on: bool) -> String:
	return "On" if on else "Off"
