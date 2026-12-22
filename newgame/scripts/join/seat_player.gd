## One player the host remembers.
extends RefCounted

## No connection; the sockets number theirs from 0 up.
const NOWHERE := -1

var secret := ""
var seat := 0
var connection := NOWHERE
## Host time when the connection ended; means something only while nowhere.
var gone_ms := 0
