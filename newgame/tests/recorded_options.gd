## A race's options as they were when the races under tests/traces were recorded: the bump strength started at 1 then,
## and another strength is another race.
extends RefCounted

const Options := preload("res://scripts/race/race_options.gd")

const BUMP_STRENGTH := 1.0


static func make() -> Options:
	var options := Options.new()
	options.bump_strength = BUMP_STRENGTH
	return options
