## The result of a Shape Race between teams, with what the party's own result does not say: how far each side got.
## Whoever makes the result fills these in; the big screen's results show them.
extends "res://scripts/party/party_result.gd"

## The pieces each side had on its board at the end, in the order of `sides`.
var placed := PackedInt32Array()
## The pieces of the picture, the same for every side; 0 where no count is shown.
var pieces := 0
