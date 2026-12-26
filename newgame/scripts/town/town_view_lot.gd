## What the town shows on one lot: plain data, one for each lot in street order. The town knows no party.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Entry := preload("res://scripts/party/party_entry.gd")

## A free lot: no player, only the wooden stand. Everything else is not read.
var free := false
## The player's seat, 1 to 8: the away sign's head is picked by it.
var seat := 0
var name := ""
var look: PlayerLook
var points := 0
## In the order won.
var rewards: Array[Reward] = []
## One for every game played to its points, oldest first: the floors of the player's trophy house.
var entries: Array[Entry] = []
var here := true
var ready := false
## The party has not played yet (the lobby, also after a new party): the row keeps its four places.
var unplayed := false
## Said by the caller, never worked out from the points here.
var leads := false
## Won the party: also stands large on the street, with crown and cup. Said by the caller.
var champion := false
## The last winner's raised arms.
var cheers := false
## How many pale floors to come stand ready over the house (house_pale.gd), and whether they are golden ones.
var pale := 0
var pale_golden := false
## How high the big crown hangs over the lawn, where it is the height to build up to; a gold line marks it. 0: the crown
## hangs over the houses.
var crown_at := 0.0
