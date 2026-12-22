## How often a host answers the finding question. Time comes in with each call. Only the answers given in the last
## window are remembered, so memory stays bounded however many senders ask.
extends RefCounted

const WINDOW_MS := 1000
## In all, so a crowd of questions cannot keep the host busy.
const MOST_ANSWERS := 20
## One sender's share: a phone asks at most twice a second, and 8 phones at that pace still fit under the total.
const MOST_PER_SENDER := 2

## One entry per answer of the last window, the oldest first; the two arrays run side by side.
var _senders: Array[String] = []
var _times_ms: Array[int] = []


## True when this question is to be answered; only answers count against the limits.
func allow(sender: String, now_ms: int) -> bool:
	while not _times_ms.is_empty() and now_ms - _times_ms[0] >= WINDOW_MS:
		_times_ms.pop_front()
		_senders.pop_front()
	if _senders.size() >= MOST_ANSWERS or _senders.count(sender) >= MOST_PER_SENDER:
		return false
	_senders.append(sender)
	_times_ms.append(now_ms)
	return true


## How many answers, each with its sender, are still held.
func remembered() -> int:
	return _senders.size()
