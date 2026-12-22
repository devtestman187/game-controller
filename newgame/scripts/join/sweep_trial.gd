## The numbers of one search, for the trial log. Times are ms on the finder's clock, -1 for what has not happened.
## No addresses.
extends RefCounted

var start_ms := -1
var round_ms: Array[int] = []
var rounds := 0
var first_send_ms := -1
var first_answer_ms := -1
## Counted from 1.
var first_answer_round := -1
## How many sends ended in each error code, OK among them.
var send_results: Dictionary[int, int] = {}
## The last failure to open the socket.
var open_error := OK
