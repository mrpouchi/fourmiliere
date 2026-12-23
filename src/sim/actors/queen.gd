extends "res://src/sim/actors/actor.gd"
## The playable ant. Her life counts in half hearts.

var r := 5.0
var hp := 6
var max_hp := 6
var inv := 0.0                # seconds of invulnerability left
var dash_t := 0.0             # seconds of dash left
var dash_cd := 0.0            # seconds before the next dash
var dash_max := 1.0           # full dash cooldown with the current items
var dash_dir := 0.0
var dash_hit: Array[RefCounted] = []  # enemies the current dash has already torn
var fire_cd := 0.0
