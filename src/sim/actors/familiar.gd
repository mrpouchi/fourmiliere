extends "res://src/sim/actors/actor.gd"
## A companion given by an item: spitter, aphid or firefly.

var kind := "spitter"
var cd := 0.0
var rooms := 0                # rooms cleared together (the aphid heals every few)
