## What to do with what a finder found: ask for the address (NONE), take the one host (ONE), ask which of them
## (SEVERAL), or, when the list is known to be incomplete, ask for the address rather than offer a part (TOO_MANY).
extends RefCounted

const FoundHost := preload("res://scripts/join/found_host.gd")

enum Kind { NONE, ONE, SEVERAL, TOO_MANY }

var kind := Kind.NONE
## Set for ONE only.
var host: FoundHost
## Filled for SEVERAL only.
var hosts: Array[FoundHost] = []


static func of(found: Array[FoundHost], overflowed: bool) -> RefCounted:
	var choice := new()
	if overflowed:
		choice.kind = Kind.TOO_MANY
	elif found.size() == 1:
		choice.kind = Kind.ONE
		choice.host = found[0]
	elif found.size() > 1:
		choice.kind = Kind.SEVERAL
		choice.hosts = found.duplicate()
	return choice
