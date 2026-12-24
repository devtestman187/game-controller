## Measures loop_b's edges and stores them in scripts/rally/rally_edges_loop_b.gd. Run it after a change of the track or
## of an edge rule (test_rally_edges_stored.gd says so):
##   godot --headless --path newgame --script res://tests/make_rally_edges.gd
extends SceneTree

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Measure := preload("res://tests/rally/edges_measure.gd")

const PATH := "res://scripts/rally/rally_edges_loop_b.gd"
const CHARS_A_LINE := 100
const TEXT := """## loop_b's edges as measured (tests/rally/edges_measure.gd). Written by tests/make_rally_edges.gd: do not edit by
## hand. The numbers are 64-bit floats in base64, so that not one bit is lost on the way through a script.
extends RefCounted

## Where the outer side's grass begins along the road and how long it runs, in tiles.
const OPEN: Array[String] = [%s]
## Depths at the samples, in tiles: the outer side and the inner one.
const OUTER: Array[String] = [%s]
const INNER: Array[String] = [%s]


static func numbers(chunks: Array[String]) -> PackedFloat64Array:
	return Marshalls.base64_to_raw("".join(PackedStringArray(chunks))).to_float64_array()
"""


func _initialize() -> void:
	var measured := Measure.measure(RallyTrack.by_id("loop_b") as RallyTrack)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(TEXT % [_chunks(PackedFloat64Array([measured.open_from, measured.open_tiles])),
		_chunks(measured.outer), _chunks(measured.inner)])
	file.close()
	print("RALLY_EDGES stored %d and %d depths" % [measured.outer.size(), measured.inner.size()])
	quit()


# The quoted lines of an array's text.
static func _chunks(numbers: PackedFloat64Array) -> String:
	var text := Marshalls.raw_to_base64(numbers.to_byte_array())
	var out := ""
	for from in range(0, text.length(), CHARS_A_LINE):
		out += "\n\t\"%s\"," % text.substr(from, CHARS_A_LINE)
	return out + "\n"
