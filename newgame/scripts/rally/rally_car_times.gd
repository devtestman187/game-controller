## One car's times in seconds of racing, as RallyTimes keeps them.
extends RefCounted

## A time there is none of yet; a page shows nothing for it.
const NO_TIME := -1.0

## The lap just run; lap 1 counts from the start signal.
var last_s := NO_TIME
var best_s := NO_TIME
## The lap just run less the lap before (below 0 is faster). It may be any sign, so has_split says whether there is one.
var split_s := 0.0
var has_split := false
## Time behind the car that was first at the last mark this car passed; none for that car itself.
var gap_s := NO_TIME
## RallyTimes' place in the race: the next mark to pass, and when the running lap began.
var next_mark := 0
var lap_began_s := 0.0
