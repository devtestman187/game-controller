## A versioned JSON file, written so that a cut leaves a whole copy behind: to a second file first, which is then
## renamed over the first. Damage gives nothing and says nothing: JSON.new().parse pushes no engine error.
extends RefCounted

## Added to the path for the second file.
const SECOND_SUFFIX := ".new"
const VERSION_KEY := "version"
## A saved file is far smaller than this; anything longer is not one of ours and is not parsed.
const MAX_BYTES := 65536
## The first and last printable ASCII characters. Everything else is escaped, so the file is plain ASCII and a damaged
## byte is seen before it reaches the engine's text decoder, which would log an error.
const FIRST_PRINTABLE := 32
const LAST_PRINTABLE := 126
## Characters above this take two \u escapes, a surrogate pair (the UTF-16 rule JSON uses).
const LAST_SINGLE_UNIT := 0xFFFF
const HIGH_SURROGATE := 0xD800
const LOW_SURROGATE := 0xDC00
const SURROGATE_BITS := 10
## A NUL written as an escape: the parser logs a line for it and goes on, so it is refused first.
const NUL_ESCAPE := "\\u0000"
## A backslash that is only text; taken out first, so it cannot look like the start of an escape.
const ESCAPED_BACKSLASH := "\\\\"


static func write(path: String, version: int, data: Dictionary) -> Error:
	var held := data.duplicate()
	held[VERSION_KEY] = version
	var file := FileAccess.open(path + SECOND_SUFFIX, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(_plain(JSON.stringify(held)))
	var stored := file.get_error()
	file.close()
	if stored != OK:
		return stored
	return DirAccess.rename_absolute(path + SECOND_SUFFIX, path)


## What was written, without the version. Empty when neither file holds a whole save of this version.
## The second file is tried first: a whole one is always the newer save, since a good write renames it away. The first
## file is the fallback for a second file that is missing or broken.
static func read(path: String, version: int) -> Dictionary:
	return of_version(read_both(path), version)


## What the two files hold, in the order they count in, for a reader that knows several versions.
static func read_both(path: String) -> Array[Dictionary]:
	return [_read_one(path + SECOND_SUFFIX), _read_one(path)]


## As read(), of what read_both() gave.
static func of_version(files: Array[Dictionary], version: int) -> Dictionary:
	for held in files:
		var found: Variant = held.get(VERSION_KEY)
		if typeof(found) == TYPE_FLOAT and found == float(version):
			held.erase(VERSION_KEY)
			return held
	return {}


## Both files, the second one first, so a cut in between leaves the newest whole save.
static func remove(path: String) -> Error:
	for candidate: String in [path + SECOND_SUFFIX, path]:
		if FileAccess.file_exists(candidate):
			var removed := DirAccess.remove_absolute(candidate)
			if removed != OK:
				return removed
	return OK


static func _read_one(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() > MAX_BYTES:
		return {}
	for byte in bytes:
		if byte < FIRST_PRINTABLE or byte > LAST_PRINTABLE:
			return {}
	var text := bytes.get_string_from_ascii()
	if text.replace(ESCAPED_BACKSLASH, "").contains(NUL_ESCAPE):
		return {}
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	return json.data


## The same JSON with every other character as a \u escape; they only occur inside its strings.
static func _plain(text: String) -> String:
	var parts := PackedStringArray()
	for i in text.length():
		var code := text.unicode_at(i)
		if code >= FIRST_PRINTABLE and code <= LAST_PRINTABLE:
			parts.append(text[i])
		elif code <= LAST_SINGLE_UNIT:
			parts.append("\\u%04x" % code)
		else:
			var rest := code - LAST_SINGLE_UNIT - 1
			var low := LOW_SURROGATE + (rest & ((1 << SURROGATE_BITS) - 1))
			parts.append("\\u%04x\\u%04x" % [HIGH_SURROGATE + (rest >> SURROGATE_BITS), low])
	return "".join(parts)
