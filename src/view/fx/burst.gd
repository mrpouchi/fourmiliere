extends RefCounted
## One line of a recipe, ready to use: which shape is thrown, how many, where to and how it lives.
## Pairs are ranges; distances in tiles, times in seconds. Written as a dictionary in recipes.gd.

# size over life
const POP := 0                 # there at once, shrinks late
const PUFF := 1                # opens up, then melts
const FADE := 2                # shrinks from the start
const SWELL := 3               # grows and goes, no edge at either end
const CLOUD := 4               # keeps opening; its colour makes it thin out
const CURVES := 5
# orientation
const TUMBLE := 0
const FACE := 1                # faces the camera
const ALONG := 2               # points where it goes, stretched by its speed
const SWAY := 3                # flutters like a leaf
# what the ground does to it, when it is not a bounce of 0..1
const FREE := -1.0             # nothing
const SPLASH := -2.0           # flattens there and dries

var shape := 0
var n := 1
var arc := TAU                 # angle it spreads over, around the direction of the effect
var even := false              # regular spacing instead of chance
var r := Vector2.ZERO          # distance from the middle at the start
var y := Vector2(0.2, 0.2)
var v := Vector2.ONE           # speed outward (negative: inward)
var up := Vector2.ZERO
var fall := 14.0
var drag := 0.5
var hop := 0.35
var size := Vector2(0.1, 0.1)
var fixed := false             # keeps its size whatever the size of the effect
var life := Vector2(0.5, 0.5)
var wait := Vector2.ZERO
var col: Variant = 0           # a Color, or the number of one of the paints given with the effect
var to: Variant = null         # colour at the end; none = the same
var vary := 0.25               # difference of brightness from piece to piece
var curve := POP
var fades := false             # transparent at the end
var way := TUMBLE
var spin := 9.0


func _init(spec: Dictionary) -> void:
	for key: String in spec:
		var value: Variant = spec[key]
		if value is Array:
			value = Vector2(value[0], value[1])
		elif get(key) is Vector2:
			value = Vector2(value, value)
		set(key, value)
	if to == null:
		to = col
	fades = curve == CLOUD


## The colour [param c] stands for.
func ink(c: Variant, paint: Array) -> Color:
	if c is Color:
		return c
	return paint[mini(c, paint.size() - 1)] if not paint.is_empty() else Color.WHITE
