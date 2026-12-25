## What a run of parties found: the first failure of each rule, and how often things happened.
extends RefCounted

var broken: Dictionary[String, String] = {}
var counts: Dictionary[String, int] = {}


func count(what: String) -> void:
	counts[what] = counts.get(what, 0) + 1
