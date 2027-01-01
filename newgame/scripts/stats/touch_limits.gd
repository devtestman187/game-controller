## The touch counts' limits that both ends of the wire read. Apart from touch_count.gd, so that the codec's checks,
## which the title reads before it takes a press, do not bring the counting in with them.
extends RefCounted

const GRID_COLUMNS := 6
const GRID_ROWS := 3
const MOST_COUNT := 100000 ## Counts stop here in the result (a message has a size limit).
const MOST_SECONDS := 36000.0 ## Seconds stop here in the result: ten hours.
