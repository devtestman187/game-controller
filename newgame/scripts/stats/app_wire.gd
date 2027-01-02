## What only the app itself does as it opens: its facts are read and the notes on the game's own errors begin. The
## start page loads it by name, and only as the app's main scene, so that no page brings any of it in.
extends RefCounted

const NameFile := preload("res://scripts/party/name_file.gd")
const AppFile := preload("res://scripts/stats/app_file.gd")
const ErrorNotes := preload("res://scripts/stats/error_notes.gd")
const PhoneStats := preload("res://scripts/stats/phone_stats.gd")
const StatsGate := preload("res://scripts/stats/stats_gate.gd")

## The run's one logger, or null.
static var notes: ErrorNotes = null


## What begin() does. The test runner replaces it (case.gd), so that a test that opens the app's main scene reads no
## file of the player's and registers no logger.
static var opener: Callable = func() -> void:
	wire(AppFile.start())
	StatsGate.begin()


static func begin() -> void:
	opener.call()


## Registers the logger once for the run.
static func wire(can_crash: bool) -> void:
	if notes != null:
		return
	# Reading this device's own name notes it, so that it is hidden from the first error on.
	NameFile.new().saved()
	notes = ErrorNotes.new(can_crash)
	OS.add_logger(notes)
	PhoneStats.errors = notes.count
