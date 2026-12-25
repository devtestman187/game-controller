## One player of a party. Data only.
extends RefCounted

const Look := preload("res://scripts/party/party_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Entry := preload("res://scripts/party/party_entry.gd")

## The number that stands for a computer car: real players count from 1 (seat_player.gd).
const COMPUTER := 0

var number := COMPUTER
var seat := 0
var name := ""
var look := Look.new()
var points := 0
## What the player has won in this party, oldest first.
var rewards: Array[Reward] = []
## One entry for every game played to its points, oldest first: the floors of the player's trophy house.
var entries: Array[Entry] = []
## The SHA-256 of the secret the player's phone comes back with, as 64 lowercase hex; empty for a player with no phone.
var secret_hash := ""
var here := false
var ready := false
## How long the player has been away; means something only while not here.
var away_ms := 0
