## What one animal's head is, in the units of a head of radius 1 round the origin, the face toward +Z and +X the toy's
## left: its parts, and where its eyes, mouth, cheeks, hats and halo sit. heads.gd makes one for each animal.
extends RefCounted

const Part := preload("res://scripts/toys/head_part.gd")

var animal := ""
## The parts with the ink outline, and the flat ones laid on them, which have none.
var parts: Array[Part] = []
var details: Array[Part] = []
## The trunk's middle line from the face to its tip: x, y, z and the radius there. Empty without a trunk.
var trunk: Array[Vector4] = []
## One eye's place (the other mirrors it), and how far forward the eyes are drawn: 0 lies them on the skull.
var eye := Vector2(0.34, 0.1)
var eye_front := 0.0
## The middle of the mouth, which is always at x 0, and its size against the plain head's.
var mouth_high := -0.39
var mouth_size := 1.0
## How much wider the laughing mouths are, where something hides their middle.
var laugh_wide := 1.0
## How much further the tongue hangs out than on the plain head.
var tongue_long := 1.0
## And how much wider the tongue is.
var tongue_wide := 1.0
## How far behind their usual place the angel's wings sit, in the body's units, so that a mane does not cut them.
var wings_back := 0.0
## And how much lower, so that they come out under a mane and stay close to the torso.
var wings_drop := 0.0
## The same as wings_back on Rally's driver, whose head is not tipped back, so that a mane stands elsewhere behind it.
var wings_back_driving := 0.0
var cheek := Vector2(0.6, -0.2)
## A snout the mouth lies on, or null.
var muzzle: Part
## A hat that is moved or tilted for this head.
var hat_moves: Dictionary[String, Transform3D] = {}
## The halo's height with no hat under it.
var halo_high := 1.35
## Where the leader's crown goes against its usual place on the top of the head (town_crown.gd).
var crown_place := Transform3D.IDENTITY
