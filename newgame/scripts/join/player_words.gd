## The short sentences of the Join page: where the client is and why.
extends RefCounted

const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")


## Placeholder words for a device that typed too many wrong codes.
static func wait_words() -> String:
	return "Too many tries. Wait a little."


## The sentence for this state, and for the problem where the state has one; empty where there is nothing to say.
static func of(state: JoinClient.State, problem: String) -> String:
	match state:
		JoinClient.State.CONNECTING:
			return "Looking for the game..."
		JoinClient.State.RECONNECTING:
			return "Can't find the game. Trying again."
		JoinClient.State.JOINING:
			return "Joining..."
		JoinClient.State.NEEDS_CODE:
			match problem:
				Message.WRONG_CODE:
					return "Wrong code. Try again."
				Message.TOO_MANY_ATTEMPTS:
					return "Too many tries. Get the new code."
				Message.UNKNOWN_SECRET:
					return "Your seat is gone. Type the code."
				Message.WAIT:
					return wait_words()
				_:
					return "Type the code again."
		JoinClient.State.FAILED:
			match problem:
				Message.FULL:
					return "The game is full."
				JoinClient.LOST, Message.BYE_ENDED, Message.BYE_CLOSING:
					return "Lost the game."
				_:
					return "Can't join this game."
		_:
			return ""
