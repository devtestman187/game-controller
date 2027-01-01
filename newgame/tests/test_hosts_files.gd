## The hosts' recordings in the project: one for every line the game asks for, none besides, and small enough to ship.
extends "res://tests/case.gd"

const Takes := preload("res://scripts/sound/hosts_takes.gd")
const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const Shape := preload("res://scripts/party/screens/hosts_shape_words.gd")

const PUZZLES := "res://data/shape/index.json"
## Who made the voices: the one file beside the recordings.
const CREDITS := "CREDITS.md"
## Rally: 7 plain lines, 3 numbers of the count and 7 for each of 8 colors. Shape Race: 11 plain, 4 for the two sides,
## one for each of 8 colors.
const RALLY_LINES := 66
const SHAPE_LINES := 23
## The whole folder, and one recording: the app stays small, and a line is a short sentence.
const FOLDER_MOST_BYTES := 7 * 1024 * 1024
const SHORTEST_S := 0.4
const LONGEST_S := 3.5
## In an Ogg Vorbis file's first packet: the packet's mark, 4 bytes of version, then the number of channels.
const VORBIS_MARK: Array[int] = [1, 0x76, 0x6f, 0x72, 0x62, 0x69, 0x73]
const VERSION_BYTES := 4


func _files() -> Array[String]:
	var out: Array[String] = []
	# In an export only the .import files are listed; here both are, and the recordings are what counts.
	for file in DirAccess.get_files_at(Takes.FOLDER):
		if not file.ends_with(".import") and file != CREDITS:
			out.append(file)
	return out


func _asked() -> Array[String]:
	var rally := Rally.slugs()
	var shape := Shape.slugs()
	eq([rally.size(), shape.size()], [RALLY_LINES, SHAPE_LINES], "the lines of the two games")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PUZZLES))
	var puzzles: Array = index.puzzles
	check(puzzles.size() > 0, "there are pictures to name")
	for puzzle: Variant in puzzles:
		var id: String = puzzle if puzzle is String else puzzle.id
		shape.append(Shape.name_line(id))
	return rally + shape


func _takes_of(slug: String) -> Array[String]:
	var out: Array[String] = []
	for number in range(1, Takes.TAKES_MOST + 1):
		out.append("%s-%d.ogg" % [slug, number])
	return out


func test_every_line_the_game_asks_for_has_a_take() -> void:
	var files := _files()
	var without: Array[String] = []
	for slug in _asked():
		if not _takes_of(slug).any(func(file: String) -> bool: return files.has(file)):
			without.append(slug)
	eq(without, [] as Array[String], "lines without a recording")


func test_no_file_is_there_that_nobody_asks_for() -> void:
	var wanted: Dictionary[String, bool] = {}
	for slug in _asked():
		for file in _takes_of(slug):
			wanted[file] = true
	var files := _files()
	check(files.size() > 0, "there are recordings")
	eq(files.filter(func(file: String) -> bool: return not wanted.has(file)), [] as Array[String], "unasked files")


func test_the_whole_folder_is_at_most_7_mb() -> void:
	var bytes := 0
	for file in _files():
		bytes += FileAccess.get_file_as_bytes(Takes.FOLDER.path_join(file)).size()
	check(bytes > 0 and bytes <= FOLDER_MOST_BYTES, "%d bytes" % bytes)


func test_every_recording_is_short_mono_and_plays_once() -> void:
	var wrong: Array[String] = []
	var files := _files()
	check(files.size() > 0, "there are recordings")
	for file in files:
		var path := Takes.FOLDER.path_join(file)
		var stream := load(path) as AudioStreamOggVorbis
		if stream == null:
			wrong.append(file + " does not load")
			continue
		var length := stream.get_length()
		if length < SHORTEST_S or length > LONGEST_S or stream.loop or _channels(path) != 1:
			wrong.append("%s: %.2f s, loop %s, %d channels" % [file, length, stream.loop, _channels(path)])
	eq(wrong, [] as Array[String], "recordings out of bounds")


# From the file itself: the stream does not tell.
func _channels(path: String) -> int:
	var bytes := FileAccess.get_file_as_bytes(path)
	for at in bytes.size() - VORBIS_MARK.size() - VERSION_BYTES:
		if range(VORBIS_MARK.size()).all(func(i: int) -> bool: return bytes[at + i] == VORBIS_MARK[i]):
			return bytes[at + VORBIS_MARK.size() + VERSION_BYTES]
	return 0
