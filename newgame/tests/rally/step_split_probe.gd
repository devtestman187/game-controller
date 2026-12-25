## A sim with clocks that split each step's time into parts, and each part's time into nearest-point search and the
## rest. Every rule is the sim's own: each override only reads the clock around the call to it. It hangs on RallySim's
## private _contact, _drive, _progress_on_ground, _take_off, on back_half_ids(), RallyCar.edges and car_items: a change
## that moves one of these has to move its clock here.
extends "res://scripts/rally/rally_sim.gd"

const TimedTrack := preload("res://tests/rally/timed_track.gd")
const TimedCarItems := preload("res://tests/rally/timed_car_items.gd")
const TimedCarEdges := preload("res://tests/rally/timed_car_edges.gd")
const TimedBump := preload("res://tests/rally/timed_bump.gd")

## The parts a step is split into; "rest" is what none of the others holds.
const PARTS: Array[String] = ["contact", "edges", "ranking", "drive", "takeoff", "items", "rest"]

# Microseconds, and of those the search's, of the parts this script clocks itself, since the sim was made.
var _usec: Dictionary[String, int] = {"ranking": 0, "drive": 0, "takeoff": 0}
var _search: Dictionary[String, int] = {"ranking": 0, "drive": 0, "takeoff": 0}


func _init(on_track: RallyTrack, slots: Array[RallySlot], rules: RallySettings, draw: Callable) -> void:
	super(on_track, slots, rules, draw)
	var computers: Array[String] = []
	for slot in slots:
		if slot.kind == RallySlot.Kind.CPU:
			computers.append(slot.id)
	_contact = TimedBump.new(track, settings, computers)
	for id: String in cars:
		cars[id].edges = TimedCarEdges.new()
		car_items[id] = TimedCarItems.new(cars[id], world)


func nearest_usec() -> int:
	return (track as TimedTrack).nearest_usec


## {part: microseconds, part + "_search": the search's share of it} since the sim was made, "rest" left out.
func part_usec() -> Dictionary[String, int]:
	var bump := _contact as TimedBump
	var out: Dictionary[String, int] = {"contact": bump.usec, "contact_search": bump.search_usec,
		"edges": 0, "edges_search": 0, "items": 0, "items_search": 0}
	for id: String in cars:
		var edges := cars[id].edges as TimedCarEdges
		out["edges"] += edges.usec
		out["edges_search"] += edges.search_usec
		var items := car_items[id] as TimedCarItems
		out["items"] += items.usec
		out["items_search"] += items.search_usec
	for part: String in _usec:
		out[part] = _usec[part]
		out[part + "_search"] = _search[part]
	# The edges' moves happen inside the drive.
	out["drive"] -= out["edges"]
	out["drive_search"] -= out["edges_search"]
	return out


## The step's ranking.
func back_half_ids() -> Array[String]:
	var searched := nearest_usec()
	var started := Time.get_ticks_usec()
	var out := super()
	_note("ranking", started, searched)
	return out


func _drive(dt: float, inputs: Dictionary[String, Steer.Kind], running: Array[RallyCar],
		back: Array[String]) -> Dictionary[String, Array]:
	var searched := nearest_usec()
	var started := Time.get_ticks_usec()
	var out := super(dt, inputs, running, back)
	_note("drive", started, searched)
	return out


func _progress_on_ground(running: Array[RallyCar]) -> Dictionary[String, float]:
	var searched := nearest_usec()
	var started := Time.get_ticks_usec()
	var out := super(running)
	_note("takeoff", started, searched)
	return out


func _take_off(running: Array[RallyCar], from: Dictionary[String, float], driven: Dictionary[String, Array]) -> void:
	var searched := nearest_usec()
	var started := Time.get_ticks_usec()
	super(running, from, driven)
	_note("takeoff", started, searched)


func _note(part: String, started: int, searched: int) -> void:
	_usec[part] += Time.get_ticks_usec() - started
	_search[part] += nearest_usec() - searched
