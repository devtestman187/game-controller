## The street's few sizes, on their own: the title's ground needs them and not the whole of town_layout.gd.
extends RefCounted

## How far a lot reaches back from its front edge at z 0.
const DEEP := 8.4
## The far and near edges (z) of the pavement and of the street in front of the lots.
const PAVEMENT_Z := Vector2(0.5, 1.7)
const STREET_Z := Vector2(1.9, 5.7)
