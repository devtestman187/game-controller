## Keeps the whole mix below full scale: with everything at once, and both loudnesses at 100, it went over.
extends RefCounted

## A little under the -1 dB the mix may reach: between two samples the sound runs higher than either.
const CEILING_DB := -2.0


## Puts the limiter on the master bus, once.
static func ensure() -> void:
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = CEILING_DB
	AudioServer.add_bus_effect(0, limiter)
