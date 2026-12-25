## Where one reward of a lot stands, and how big. Data.
extends RefCounted

const Reward := preload("res://scripts/party/party_reward.gd")

var reward: Reward
var at: Vector3
var scale: float
## True for the last one won, which is shown big.
var newest: bool


func _init(won: Reward, where: Vector3, size: float, is_newest: bool) -> void:
	reward = won
	at = where
	scale = size
	newest = is_newest
