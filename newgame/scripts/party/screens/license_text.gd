## The license texts the app must show, as their makers wrote them: the engine's and its parts' from the engine itself,
## the fonts' from the files beside them. Only names and the makers' own lines; no words of ours.
extends RefCounted

## The lines of one block, the piece that is built at once: about a phone's half screen.
const BLOCK_LINES := 12
const FONT_LICENSES: Array[String] = ["res://assets/fonts/fredoka/OFL.txt", "res://assets/fonts/nunito/OFL.txt"]


static func blocks() -> PackedStringArray:
	var lines := PackedStringArray()
	_add(lines, Engine.get_license_text())
	for component: Dictionary in Engine.get_copyright_info():
		_add_component(lines, component)
	var licenses := Engine.get_license_info()
	for key: String in licenses:
		_add(lines, key)
		_add(lines, str(licenses[key]))
	for path in FONT_LICENSES:
		var words := FileAccess.get_file_as_string(path)
		if words == "":
			push_error("no font license: " + path)
		_add(lines, words)
	var out := PackedStringArray()
	for from in range(0, lines.size(), BLOCK_LINES):
		out.append("\n".join(lines.slice(from, from + BLOCK_LINES)))
	return out


# The part's name, and for each of its file groups who holds the rights and under which license.
static func _add_component(lines: PackedStringArray, component: Dictionary) -> void:
	var own := PackedStringArray([str(component["name"])])
	for part: Dictionary in component["parts"]:
		for holder: String in part["copyright"]:
			own.append("© " + holder)
		own.append(str(part["license"]))
	_add(lines, "\n".join(own))


# A text and a blank line after it.
static func _add(lines: PackedStringArray, words: String) -> void:
	lines.append_array(words.replace("\r", "").strip_edges().split("\n"))
	lines.append("")
