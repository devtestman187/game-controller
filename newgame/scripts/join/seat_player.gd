## One player the host remembers.
extends RefCounted

## No connection; the sockets number theirs from 0 up.
const NOWHERE := -1

var secret := ""
## Counts the players from 1 and is never given twice, unlike a seat.
var number := 0
var seat := 0
var connection := NOWHERE
## Host time when the connection ended; means something only while nowhere.
var gone_ms := 0
