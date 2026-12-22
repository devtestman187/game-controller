## The wrong codes of one address.
extends RefCounted

## Since the last wait began, or the first try.
var wrong := 0
## The length of the last wait; 0 before the first.
var wait_ms := 0
## Codes from the address are not looked at before this.
var until_ms := 0
