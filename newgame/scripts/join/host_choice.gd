## What to do with what a finder found: ask for the address (NONE), take the one host (ONE), ask which of them
## (SEVERAL), or, when the list is known to be incomplete, offer the part there is (TOO_MANY), even a part of one.
extends RefCounted

const FoundHost := preload("res://scripts/join/found_host.gd")

enum Kind { NONE, ONE, SEVERAL, TOO_MANY }

var kind := Kind.NONE
## Set for ONE only.
var host: FoundHost
## Filled for SEVERAL and TOO_MANY.
var hosts: Array[FoundHost] = []


static func of(found: Array[FoundHost], overflowed: bool) -> RefCounted:
	var choice := new()
	if overflowed:
		choice.kind = Kind.TOO_MANY
		choice.hosts = found.duplicate()
	elif found.size() == 1:
		choice.kind = Kind.ONE
		choice.host = found[0]
	elif found.size() > 1:
		choice.kind = Kind.SEVERAL
		choice.hosts = found.duplicate()
	return choice
