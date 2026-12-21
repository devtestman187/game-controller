## One open connection, as the host's rules see it.
extends RefCounted

## 0 until it has joined.
var seat := 0
var opened_ms := 0
var heard_ms := 0
## The newest input seen on this connection.
var seq := 0
