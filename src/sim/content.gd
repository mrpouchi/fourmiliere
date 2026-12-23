extends RefCounted
## What the game is made of, as data: playable ants, items, families, enemies per floor, room
## layouts and every text the rules put on screen. Numbers to tune are in data/config.json.

const CHAR_IDS := ["cracheuse", "reine", "legionnaire", "balle", "feu", "moissonneuse", "tisserande"]

## Playable ants. acid: she spits; swarm: her workers fight for her; weaver: she lays silk;
## harvest: more crumbs and a cheaper shop; speed: tuning key of her speed factor.
const CHARS := {
	"cracheuse": {"name": "La Cracheuse", "lines": ["Crache de l'acide", "sur ta cible.", "Objets d'acide."], "hearts": 3, "acid": true},
	"reine": {"name": "La Reine", "lines": ["Ne crache pas.", "Son essaim se bat", "pour elle.", "E : pondre."], "hearts": 3, "swarm": true},
	"legionnaire": {"name": "La Légionnaire", "lines": ["4 coeurs, lente.", "Gerbe d'acide", "courte et large."], "hearts": 4, "acid": true, "speed": &"legion_speed_factor"},
	"balle": {"name": "La Fourmi balle", "lines": ["2 coeurs.", "Tirs lents et", "énormes qui", "transpercent."], "hearts": 2, "acid": true},
	"feu": {"name": "La Fourmi de feu", "lines": ["Flammes à courte", "portée, très", "rapides."], "hearts": 3, "acid": true},
	"moissonneuse": {"name": "La Moissonneuse", "lines": ["Ennemis : 2 fois", "plus de miettes.", "Boutique -30%."], "hearts": 3, "acid": true, "harvest": true},
	"tisserande": {"name": "La Tisserande", "lines": ["Ne crache pas.", "Pose des pièges", "de soie là où", "tu vises."], "hearts": 3, "weaver": true},
}

## How each ant spits, as tuning keys; an ant that is not listed spits like the Cracheuse.
## pellets over spread make a fan; wide: extra jets go outside the fan; kind and big are looks.
const GUNS := {
	"": {"interval": &"acid_interval", "damage": &"acid_damage", "life": &"acid_life"},
	"legionnaire": {"interval": &"legion_interval", "damage": &"legion_damage", "life": &"legion_life", "pellets": &"legion_pellets", "spread": &"legion_spread", "wide": true},
	"balle": {"interval": &"bullet_interval", "damage": &"bullet_damage", "life": &"acid_life", "pierce": &"bullet_pierce", "speed": &"bullet_speed_factor", "big": true},
	"feu": {"interval": &"fire_interval", "damage": &"fire_damage", "life": &"fire_life", "pellets": &"fire_pellets", "spread": &"fire_spread", "kind": "fire"},
}

## Items: name, what it does, who can find it (acid, swarm, all), rarity 0-4.
## active: rooms to clear before each use; fam: the companion it brings.
const ITEMS := {
	"split": {"name": "Acide divisé", "desc": "Ton acide part en trois jets.", "pool": "acid", "rarity": 2},
	"concentrated": {"name": "Acide concentré", "desc": "+60% de dégâts. Gros jets.", "pool": "acid", "rarity": 1},
	"gland": {"name": "Glande rapide", "desc": "Tu craches 50% plus vite.", "pool": "acid", "rarity": 1},
	"bounce": {"name": "Acide rebondissant", "desc": "L'acide rebondit deux fois sur les murs.", "pool": "acid", "rarity": 1},
	"pierce": {"name": "Acide perforant", "desc": "L'acide traverse jusqu'à 3 ennemis.", "pool": "acid", "rarity": 3},
	"homing": {"name": "Acide chercheur", "desc": "L'acide se courbe vers ta cible.", "pool": "acid", "rarity": 2},
	"corrode": {"name": "Acide qui ronge", "desc": "L'acide fond les armures : la cible prend +50% de dégâts pendant 3 s.", "pool": "acid", "rarity": 3},
	"puddle": {"name": "Flaque acide", "desc": "Chaque impact laisse une flaque qui brûle.", "pool": "acid", "rarity": 3},
	"heavy": {"name": "Goutte lourde", "desc": "+25% de dégâts. Les jets repoussent les ennemis.", "pool": "acid", "rarity": 1},
	"double": {"name": "Double glande", "desc": "Tu craches deux jets côte à côte.", "pool": "acid", "rarity": 2},
	"back": {"name": "Crachat arrière", "desc": "Un jet part aussi derrière toi.", "pool": "acid", "rarity": 0},
	"sticky": {"name": "Acide collant", "desc": "Les ennemis touchés sont ralentis pendant 2 s.", "pool": "acid", "rarity": 0},
	"explosive": {"name": "Acide explosif", "desc": "Chaque jet explose et blesse les ennemis autour.", "pool": "acid", "rarity": 4},
	"orbit": {"name": "Goutte orbitale", "desc": "Une goutte d'acide tourne autour de toi, blesse et bloque les tirs.", "pool": "acid", "rarity": 2},
	"range": {"name": "Glande longue", "desc": "Ton acide va plus loin et plus vite.", "pool": "acid", "rarity": 0},
	"rage": {"name": "Rage de reine", "desc": "Quand tu es touchée : +60% de dégâts et tir plus rapide pendant 5 s.", "pool": "acid", "rarity": 2},
	"wings": {"name": "Ailes de reine", "desc": "+15% de vitesse, dash rechargé 2 fois plus vite.", "pool": "all", "rarity": 2},
	"carapace": {"name": "Carapace", "desc": "+1 coeur, et toute ta vie revient.", "pool": "all", "rarity": 1},
	"mandibles": {"name": "Mandibules de reine", "desc": "Ton dash déchiquette les ennemis traversés.", "pool": "all", "rarity": 2},
	"antennae": {"name": "Antennes", "desc": "Révèle l'étage et sa salle secrète.", "pool": "all", "rarity": 0},
	"war": {"name": "Phéromone de guerre", "desc": "Tes ouvrières font +50% de dégâts.", "pool": "swarm", "rarity": 2},
	"speedph": {"name": "Phéromone de vitesse", "desc": "Tes ouvrières courent et mordent plus vite.", "pool": "swarm", "rarity": 1},
	"encircle": {"name": "Phéromone d'encerclement", "desc": "Ta cible est ralentie quand l'essaim l'attaque.", "pool": "swarm", "rarity": 1},
	"guard": {"name": "Phéromone de garde", "desc": "Les ouvrières près de toi bloquent les tirs.", "pool": "swarm", "rarity": 3},
	"jelly": {"name": "Gelée royale", "desc": "Pondre coûte 3, et chaque oeuf donne des jumelles.", "pool": "swarm", "rarity": 4},
	"nest": {"name": "Nid de soldates", "desc": "Trois soldates te rejoignent.", "pool": "swarm", "rarity": 1},
	"fireeggs": {"name": "Oeufs de feu", "desc": "Une kamikaze en plus. Explosions plus grosses, repousse 2 fois plus vite.", "pool": "swarm", "rarity": 3},
	"honeypot": {"name": "Fourmi pot-de-miel", "desc": "+1 nourriture par salle, et elle te soigne de temps en temps.", "pool": "swarm", "rarity": 2},
	"bomb": {"name": "Bombe d'acide", "desc": "Objet actif : une explosion autour de toi, casse aussi les murs fissurés.", "pool": "all", "rarity": 2, "active": 2},
	"call": {"name": "Appel de l'essaim", "desc": "Objet actif : 3 soldates t'aident jusqu'à la fin de la salle.", "pool": "all", "rarity": 1, "active": 3},
	"shield": {"name": "Carapace de verre", "desc": "Objet actif : invincible pendant 4 s.", "pool": "all", "rarity": 2, "active": 2},
	"honeyrain": {"name": "Pluie de miel", "desc": "Objet actif : tous les ennemis ralentis 4 s, et un demi-coeur rendu.", "pool": "all", "rarity": 1, "active": 3},
	"spitter": {"name": "Larve cracheuse", "desc": "Compagnon : une larve te suit et crache sur ta cible.", "pool": "all", "rarity": 2, "fam": "spitter"},
	"aphid": {"name": "Puceron", "desc": "Compagnon : te soigne un demi-coeur toutes les 3 salles.", "pool": "all", "rarity": 2, "fam": "aphid"},
	"firefly": {"name": "Luciole", "desc": "Compagnon : tourne autour de toi, éclaire et brûle les ennemis.", "pool": "all", "rarity": 3, "fam": "firefly"},
	"sucre": {"name": "Sucre de canne", "desc": "+20% de vitesse.", "pool": "all", "rarity": 0},
	"graine": {"name": "Graine de vie", "desc": "+1 coeur et un coeur rendu.", "pool": "all", "rarity": 0},
	"oeil": {"name": "Oeil composé", "desc": "Ton acide va 30% plus vite et un peu plus loin.", "pool": "acid", "rarity": 0},
	"trefle": {"name": "Trèfle", "desc": "Plus de miettes, et 2 fois plus de coffres.", "pool": "all", "rarity": 1},
	"aiguillon": {"name": "Aiguillon", "desc": "+0,5 de dégâts à chaque jet.", "pool": "acid", "rarity": 2},
	"ecorce": {"name": "Écorce", "desc": "Plus longue invincibilité après un coup.", "pool": "all", "rarity": 1},
	"ambre": {"name": "Larme d'ambre", "desc": "Chaque 4e crachat est énorme : 3 fois les dégâts.", "pool": "acid", "rarity": 2},
	"spores": {"name": "Spores", "desc": "Les ennemis tués explosent en spores qui blessent leurs voisins.", "pool": "all", "rarity": 2},
	"pollen": {"name": "Pollen doré", "desc": "+15% de dégâts et +15% de cadence.", "pool": "acid", "rarity": 2},
	"cocon": {"name": "Cocon", "desc": "Invincible 1,5 s en entrant dans une salle pleine.", "pool": "all", "rarity": 0},
	"mue": {"name": "Mue", "desc": "Une fois par étage, un coup mortel te laisse à un demi-coeur.", "pool": "all", "rarity": 3},
	"aimant": {"name": "Phéromone d'attraction", "desc": "+1 miette par salle vidée, le butin vole plus vite vers toi.", "pool": "all", "rarity": 0},
	"scarabee_or": {"name": "Scarabée d'or", "desc": "+5 nourriture, et la boutique coûte 25% moins cher.", "pool": "all", "rarity": 1},
	"tempete": {"name": "Tempête acide", "desc": "Toutes les 3 s en combat, 8 gouttes partent autour de toi.", "pool": "acid", "rarity": 3},
	"cle_or": {"name": "Clé d'or", "desc": "+2 clés pour les coffres.", "pool": "all", "rarity": 1},
}
## Items locked until an unlock condition is met.
const LOCKED := ["pierce", "guard", "corrode", "puddle", "antennae", "jelly", "fireeggs", "honeypot"]
const UNLOCK_HINT := {
	"pierce": "Bats le boss de l'étage 1", "guard": "Bats le boss de l'étage 1", "corrode": "Tue 40 ennemis en une partie",
	"puddle": "Bats la reine guêpe", "antennae": "Ouvre une salle secrète", "jelly": "Aie 8 ouvrières en même temps",
	"fireeggs": "Réussis une salle de défi", "honeypot": "Achète en boutique",
}
## Name of each rarity, 0 to 4.
const RARITY := ["Commun", "Peu commun", "Rare", "Épique", "Légendaire"]

## Three items of one family transform the ant.
const FAMILY := {
	"venin": ["corrode", "sticky", "puddle", "explosive", "heavy", "spores"],
	"vol": ["wings", "range", "orbit", "back", "sucre", "cocon"],
	"colonie": ["nest", "war", "speedph", "jelly", "guard", "honeypot", "encircle", "fireeggs", "call"],
}
## Name and effect of each transformation.
const TRANSFORM := {
	"venin": ["Venimeuse", "+40% de dégâts, acide violet"],
	"vol": ["Ailée", "Plus rapide, dash 2 fois plus souvent"],
	"colonie": ["Mère de la colonie", "+3 ouvrières max et 2 soldates"],
}

const FLOOR_NAME := {1: "Étage 1 - Les racines", 2: "Étage 2 - Les galeries humides", 3: "Étage 3 - Le nid de guêpes"}
const FLOOR_SUB := {1: "Trouve et bats la reine guêpe", 2: "Les termites t'attendent", 3: "La reine guêpe t'attend"}

## Bosses: name, the line under it, and where it waits.
const BOSSES := {
	"centi": {"name": "Scolopendre", "sub": "Gardienne des racines", "at": Vector2(130, 28)},
	"rhino": {"name": "Scarabée rhinocéros", "sub": "Il charge tout droit", "at": Vector2(136, 40)},
	"tqueen": {"name": "Reine des termites", "sub": "Elle garde les galeries", "at": Vector2(136, 34)},
	"mantis": {"name": "Mante religieuse", "sub": "Elle frappe en arc", "at": Vector2(136, 40)},
	"wqueen": {"name": "Reine guêpe", "sub": "Elle a détruit ta colonie", "at": Vector2(136, 40)},
}
## Bosses that may wait at the end of each floor.
const FLOOR_BOSSES := {1: ["centi", "rhino"], 2: ["tqueen", "mantis"], 3: ["wqueen"]}

## Enemies met on each floor. The tuning keys cost_<kind> and weight<floor>_<kind> say how many
## and how often; late: only in rooms at least that far from the start.
const FOES := {
	1: [{"kind": "termite"}, {"kind": "nasute"}, {"kind": "gnat"}, {"kind": "beetle", "late": &"budget_beetle_depth"}],
	2: [{"kind": "termite"}, {"kind": "nasute"}, {"kind": "beetle"}, {"kind": "spider"}, {"kind": "roller"}, {"kind": "worm"}],
	3: [{"kind": "wasp"}, {"kind": "gnat"}, {"kind": "worm"}, {"kind": "roller"}, {"kind": "spider"}, {"kind": "nasute"}],
}

## Titles and subtitles of the messages of a run.
const SAY := {
	"curse": ["Salle maudite", "Elle t'a pris un coeur"],
	"challenge": ["Salle de défi", "Survis à 3 vagues"],
	"wave": ["Vague %d / 3", ""],
	"challenge_won": ["Défi réussi", "Ton trophée t'attend"],
	"unlock": ["Objet débloqué", "%s (prochaines parties)"],
	"mue": ["Mue", "Tu survis de justesse"],
	"boss_down": ["Victoire : %s", "Une trappe mène plus bas"],
	"victory": ["%s est tombée", "La colonie peut renaître"],
	"transform": ["Transformation : %s", "%s"],
	"active": ["%s", "%s (F ou clic droit)"],
	"secret": ["Passage secret", "Une cachette derrière le mur"],
}

const HINTS := {
	"aim": "Maintiens le clic : tu vises l'ennemi près de ta souris",
	"aim_swarm": "Maintiens le clic : l'essaim attaque près de ta souris",
	"dash": "Espace : dash pour esquiver",
	"key": "Il faut une clé pour ouvrir ce coffre",
	"full": "Ton essaim est au complet",
	"poor": "Pas assez de nourriture",
	"heart": "Tu es déjà en pleine forme",
	"lay": "E : pondre un oeuf (%d nourriture)",
	"wall": "Ce mur sonne creux... vise-le",
}

## What the shop offers, in the order of its stands.
const SHOP := ["heart", "item", "key"]
const SHOP_SWARM := ["heart", "item", "egg"]

## Hand-made 17 x 9 room layouts: R rock, M mushroom (a light), . floor.
const TEMPLATES := [
	[".................", ".M.............M.", "...RR.......RR...", ".................", ".................", ".................", "...RR.......RR...", ".M.............M.", "................."],
	[".................", ".................", ".....M.....M.....", ".......RRR.......", "......RRRRR......", ".......RRR.......", ".....M.....M.....", ".................", "................."],
	[".................", "..RRRRR...RRRRR..", ".................", "M...............M", ".................", "M...............M", ".................", "..RRRRR...RRRRR..", "................."],
	[".................", "....R.......R....", ".M......R......M.", "..R...........R..", "......R...R......", "..R...........R..", ".M......R......M.", "....R.......R....", "................."],
	["RRR...........RRR", "RR.............RR", "R.......M.......R", ".................", ".....R.....R.....", ".................", "R.......M.......R", "RR.............RR", "RRR...........RRR"],
	["..M.....M.....M..", ".................", "M....R.....R....M", ".................", "........M........", ".................", "M....R.....R....M", ".................", "..M.....M.....M.."],
	[".................", ".....RRR.RRR.....", "....R.......R....", "...R....M....R...", ".................", "...R.........R...", "....R.......R....", ".....RRR.RRR.....", "................."],
	[".................", ".RRRRRR...RRRRRR.", ".................", ".................", ".M.............M.", ".................", ".................", ".RRRRRR...RRRRRR.", "................."],
]
## Layouts of the special rooms: T a pedestal, S a shop stand, K the merchant.
const SPECIAL := {
	"start": [".................", ".M.............M.", ".................", ".................", ".................", ".................", ".................", ".M.............M.", "................."],
	"treasure": [".................", ".................", "......M...M......", ".................", "........T........", ".................", "......M...M......", ".................", "................."],
	"shop": [".................", "...K.............", ".................", ".M.............M.", ".....S..S..S.....", ".M.............M.", ".................", ".................", "................."],
	"boss": ["M...............M", ".................", ".................", ".................", ".................", ".................", ".................", ".................", "M...............M"],
	"challenge": [".................", ".M.............M.", "...R.........R...", ".................", ".................", ".................", "...R.........R...", ".M.............M.", "................."],
	"curse": [".................", ".................", ".......M.M.......", ".................", "........T........", ".................", ".......M.M.......", ".................", "................."],
	"secret": [".................", ".................", ".....M.....M.....", ".................", "........T........", ".................", ".....M.....M.....", ".................", "................."],
}


## The family an item belongs to, or "" when none.
static func family_of(id: String) -> String:
	for f: String in FAMILY:
		if id in FAMILY[f]:
			return f
	return ""
