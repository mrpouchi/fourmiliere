extends RefCounted
## Neutral pose dictionary for studio scenes: every key of the pose contract, overridden by [param d].
static func pose(d := {}) -> Dictionary:
	var s := {"speed": 0.0, "walk": 0.0, "turn": 0.0, "state": &"walk", "k": 0.0, "tell": 0.0, "phase": 1, "hp": 1.0, "look": 0.0, "spawn": 0.0, "dead": 0.0, "act": 0.0, "slow": false, "champ": false,
		"dash": false, "hurt": 0.0, "win": false, "crumb": false, "atk": false, "regrow": false, "segs": []}
	s.merge(d, true)
	return s
