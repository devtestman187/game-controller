## A search's summary line as an entry of "Last results", where the owner can read it on a phone.
extends RefCounted

const SpeedResult := preload("res://scripts/speed_result.gd")
## The start page's row title.
const TITLE := "Host and join"
## A row this long stays on the screen, clear of the panel's buttons, at the panel's text size.
const ROW_CHARS := 32


static func of(line: String, at: String) -> SpeedResult:
	var result := SpeedResult.new()
	result.search = true
	result.title = TITLE
	result.at = at
	result.rows = _rows(line)
	return result


## The line without its prefix, its fields packed into rows.
static func _rows(line: String) -> Array[String]:
	var rows: Array[String] = []
	var row := ""
	for field in line.split(" ", false).slice(1):
		var gap := " "
		for part in _parts(field):
			if row == "":
				row = part
			elif row.length() + gap.length() + part.length() > ROW_CHARS:
				rows.append(row)
				row = part
			else:
				row += gap + part
			gap = ""
	if row != "":
		rows.append(row)
	return rows


## A field longer than a row, such as the list of rounds, may break after any of its commas.
static func _parts(field: String) -> PackedStringArray:
	if field.length() <= ROW_CHARS:
		return PackedStringArray([field])
	var parts := field.split(",")
	for i in parts.size() - 1:
		parts[i] += ","
	return parts
