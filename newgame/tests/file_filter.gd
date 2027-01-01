## Which test files a run takes, by the start of their names: run.gd's --only and --skip.
extends RefCounted


## The files of `names` that the two comma-separated lists of prefixes leave, in order of name. An empty list filters
## nothing; with both, --only comes first.
static func test_files(names: PackedStringArray, only: String, skip: String) -> Array[String]:
	var only_prefixes := only.split(",", false)
	var skip_prefixes := skip.split(",", false)
	var out: Array[String] = []
	for name in names:
		if not (name.begins_with("test_") and name.ends_with(".gd")):
			continue
		if (only_prefixes.is_empty() or _starts_with_any(name, only_prefixes)) \
				and not _starts_with_any(name, skip_prefixes):
			out.append(name)
	out.sort()
	return out


static func _starts_with_any(name: String, prefixes: PackedStringArray) -> bool:
	for prefix in prefixes:
		if name.begins_with(prefix):
			return true
	return false
