## Which finished model belongs to a puzzle, by puzzle id, so that the puzzle file format stays as it is. A puzzle
## without one gets a plain version made from its own pieces (a later step).
extends RefCounted

## Puzzle id to the model's script.
const BY_ID: Dictionary[String, String] = {"windmill": "res://scripts/shape/models/windmill.gd"}


## The ids with no model of their own, in the order given.
static func missing(ids: Array[String], models: Dictionary[String, String] = BY_ID) -> Array[String]:
	return ids.filter(func(id: String) -> bool: return not models.has(id))
