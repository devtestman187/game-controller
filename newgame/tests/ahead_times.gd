## The times of a builder that runs one step a picture, as parts for Case.smallest().
extends RefCounted

const Ahead := preload("res://scripts/party/screens/shape_page_ahead.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")


## Follows until all is built, `wait_ms` apart once the picture is built and only the model's load is waited for, at
## most `most` pictures. Each step's time in ms, in order. How often the model's step comes round depends on the load,
## so those are one last part, at their longest.
static func of(ahead: Ahead, host: HostPage, wait_ms: int, most: int) -> Array[float]:
	var took: Array[float] = []
	var waited := false
	for i in most:
		var waiting := ahead.built()
		var began := Time.get_ticks_usec()
		ahead.follow(host)
		var ms := (Time.get_ticks_usec() - began) / 1000.0
		if waiting and waited:
			took[-1] = maxf(took[-1], ms)
		else:
			took.append(ms)
		waited = waiting
		if ahead.built() and ahead.left() == 0:
			break
		if ahead.built():
			OS.delay_msec(wait_ms)
	return took
