extends RefCounted
## What the choice screen says about each ant. Figures come from data/config.json.

const Config := preload("res://src/sim/config.gd")
const Touch := preload("res://src/ui/touch.gd")

## line: her character; attack: how she fights; good, bad: what she is and is not.
const ANTS := {
	"cracheuse": {
		"line": "Directe, précise, un peu vexée.",
		"attack": "Un jet d'acide à la fois, droit et loin, sur l'ennemi près de ta souris.",
		"good": ["Touche à distance", "La plus simple pour commencer"], "bad": "Sage tant qu'elle n'a pas d'objets",
	},
	"reine": {
		"line": "Elle ne se salit pas les mandibules.",
		"attack": "Ne crache pas : ses ouvrières foncent sur ce que tu vises.",
		"good": ["Commence avec {reine_soldiers} soldates et une kamikaze", "Pond des ouvrières contre {lay_cost} nourriture"], "bad": "Sans essaim, elle ne peut rien",
	},
	"legionnaire": {
		"line": "Avance lentement, ne recule jamais.",
		"attack": "Une gerbe de {legion_pellets} gouttes, courte et large.",
		"good": ["Un coeur de plus que les autres", "Redoutable de près"], "bad": "Lente",
	},
	"balle": {
		"line": "Une seule goutte. D'habitude, ça suffit.",
		"attack": "Une goutte énorme par seconde, qui traverse jusqu'à {bullet_pierce} ennemis.",
		"good": ["Le plus gros coup de la colonie", "Aligne les ennemis, elle s'occupe du reste"], "bad": "Deux coeurs seulement",
	},
	"feu": {
		"line": "La patience, elle en a entendu parler.",
		"attack": "Un souffle de flammes, très rapide et très court.",
		"good": ["Brûle tout un groupe à la fois", "Ne s'arrête jamais"], "bad": "Doit s'approcher de tout",
	},
	"moissonneuse": {
		"line": "Rien ne se perd, tout se mange.",
		"attack": "Un jet d'acide, comme la Cracheuse.",
		"good": ["Les ennemis laissent 2 fois plus de miettes", "Boutique 30 % moins chère"], "bad": "Compte sur ses achats pour frapper fort",
	},
	"tisserande": {
		"line": "Elle attend. Les autres viennent.",
		"attack": "Pose un piège de soie là où tu vises : il ralentit et blesse.",
		"good": ["{silk_max} pièges tendus en même temps", "Blesse sans être en face"], "bad": "Ne crache pas : tout est dans le placement",
	},
}


## [param words] with its {keys} replaced by their tuned values, and the pointer by its real name.
static func fill(words: String) -> String:
	if Touch.in_use():
		words = words.replace("de ta souris", "de ton doigt")
	var from := words.find("{")
	if from < 0:
		return words
	var to := words.find("}")
	return words.substr(0, from) + str(Config.n(StringName(words.substr(from + 1, to - from - 1)))) + words.substr(to + 1)
