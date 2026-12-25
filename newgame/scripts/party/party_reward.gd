## One reward a player has won. The kind says which game it was: a cup and a car are a Rally's, a statue is a Shape
## Race's. Data, with the one-line text a save and a message carry.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Reward := preload("res://scripts/party/party_reward.gd")

## One of Message.REWARD_*.
var kind: String
## The Shape Race's puzzle id; "" for a Rally's kinds.
var puzzle: String


func _init(reward_kind: String, puzzle_id := "") -> void:
	kind = reward_kind
	puzzle = puzzle_id


## "cup", "car", or "statue:" and the puzzle's id.
func text() -> String:
	return kind if puzzle == "" else kind + Message.PUZZLE_MARK + puzzle


## The reward of a text that party_checks.gd accepts.
static func of_text(entry: String) -> Reward:
	var parts := entry.split(Message.PUZZLE_MARK)
	return Reward.new(parts[0], parts[1] if parts.size() > 1 else "")
