## How one player's toy looks, as a list of parts, so more parts can be picked later without a new save format.
## Each number is a choice within its part; 0 is what a new toy starts with.
extends RefCounted

var color := 0
var body := 0
var face := 0
var head_top := 0
var extras: Array[int] = []
