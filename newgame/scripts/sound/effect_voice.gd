## One sound that is playing, as the effects' player keeps it.
extends RefCounted

var node: AudioStreamPlayer
var kind: StringName
## The drifting car whose sound this is; "" for none, and once the sound is on its way out.
var car := ""
var share := 1.0
## The change of `share` in a second.
var change := 0.0
var age_s := 0.0
