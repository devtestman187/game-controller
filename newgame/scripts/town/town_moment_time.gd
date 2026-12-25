## The moment's timeline and its ease: every span in seconds. Together they are the whole moment.
extends RefCounted

## The camera goes from the whole town to the winner's lot (the job's number).
const GLIDE_S := 1.4
## The older rewards move up to make room.
const SHIFT_S := 0.8
## The new reward falls and bounces once (the job's number).
const DROP_S := 1.0
## The toy cheers while the points count up (the job's number).
const CHEER_S := 2.6
## A still look at the lot before leaving it.
const HOLD_S := 0.8
## Back to the whole town (the job's number).
const BACK_S := 1.4

const SHIFT_AT_S := GLIDE_S
const DROP_AT_S := SHIFT_AT_S + SHIFT_S
const CHEER_AT_S := DROP_AT_S + DROP_S
const BACK_AT_S := CHEER_AT_S + CHEER_S + HOLD_S
const TOTAL_S := BACK_AT_S + BACK_S


## 0 before `from_s`, 1 after `from_s + long_s`, starting and ending gently between.
static func eased(time_s: float, from_s: float, long_s: float) -> float:
	return smoothstep(0.0, 1.0, (time_s - from_s) / long_s)
