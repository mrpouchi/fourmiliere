// PROTOTYPE - NOT FOR PRODUCTION
// Question: est-ce que diriger un essaim au clic tout en esquivant reste amusant pendant toute une partie de 2 étages ?
// Date: 2026-12-02
// Every tuning value lives here, each with value, min, max and step. The game reads them live
// through tune.<name> (index.html); the tweak panel, an add-on, writes them back here.
// Unités : px = pixels du jeu (la salle fait 272 x 144 px), s = secondes, demi = demi-coeur.
window.CONFIG = {
  seed: 1, // every gameplay random call reads rng(), seeded from this (or ?seed= in the address)
  volume: { value: 0.5, min: 0, max: 1, step: 0.05 },

  // La reine
  queen_speed: { value: 80, min: 40, max: 140, step: 5 }, // px/s
  acid_damage: { value: 1, min: 0.25, max: 4, step: 0.25 }, // par jet
  acid_interval: { value: 0.36, min: 0.1, max: 1, step: 0.02 }, // s entre deux crachats
  acid_speed: { value: 170, min: 80, max: 320, step: 10 }, // px/s
  acid_life: { value: 1.4, min: 0.4, max: 3, step: 0.1 }, // s avant que le jet s'évapore
  dash_speed: { value: 270, min: 120, max: 450, step: 10 }, // px/s
  dash_time: { value: 0.16, min: 0.06, max: 0.4, step: 0.01 }, // s, intouchable pendant ce temps
  dash_cooldown: { value: 0.9, min: 0.2, max: 3, step: 0.05 }, // s
  hurt_invuln: { value: 1, min: 0.3, max: 2.5, step: 0.1 }, // s d'invincibilité après un coup
  queen_light: { value: 70, min: 30, max: 140, step: 5 }, // px, rayon de la lueur de la reine
  ambient_light: { value: 0.42, min: 0.1, max: 1, step: 0.02 }, // 0 = noir complet, 1 = tout éclairé

  legion_pellets: { value: 5, min: 1, max: 9, step: 1 }, // la Légionnaire : jets par gerbe
  legion_spread: { value: 0.42, min: 0.1, max: 1, step: 0.02 }, // radians de chaque côté
  legion_life: { value: 0.42, min: 0.2, max: 1.5, step: 0.02 }, // s : portée courte
  legion_damage: { value: 0.7, min: 0.2, max: 3, step: 0.05 }, // par jet
  legion_interval: { value: 0.5, min: 0.15, max: 1.5, step: 0.05 }, // s entre deux gerbes
  bullet_interval: { value: 1.0, min: 0.3, max: 3, step: 0.05 }, // la Fourmi balle
  bullet_damage: { value: 3.5, min: 1, max: 10, step: 0.25 },
  fire_interval: { value: 0.12, min: 0.05, max: 0.5, step: 0.01 }, // la Fourmi de feu
  fire_damage: { value: 0.3, min: 0.05, max: 2, step: 0.05 },
  fire_pellets: { value: 3, min: 1, max: 7, step: 1 },
  fire_spread: { value: 0.3, min: 0.05, max: 1, step: 0.05 },
  fire_life: { value: 0.3, min: 0.1, max: 1, step: 0.02 },
  silk_interval: { value: 0.7, min: 0.2, max: 2, step: 0.05 }, // la Tisserande : s entre deux pièges
  silk_life: { value: 6, min: 1, max: 15, step: 0.5 }, // s
  silk_dps: { value: 2.2, min: 0.5, max: 8, step: 0.1 }, // dégâts par seconde dans la soie
  fam_damage: { value: 0.6, min: 0.1, max: 3, step: 0.1 }, // Larve cracheuse, par jet
  music_volume: { value: 0.6, min: 0, max: 1, step: 0.05 },
  wasp_hp: { value: 4, min: 1, max: 20, step: 0.5 },
  gnat_hp: { value: 1, min: 0.5, max: 5, step: 0.5 }, // les moucherons viennent par 3
  worm_hp: { value: 6, min: 1, max: 20, step: 0.5 },
  roller_hp: { value: 7, min: 1, max: 20, step: 0.5 },
  rhino_hp: { value: 160, min: 30, max: 500, step: 10 }, // boss possible de l'étage 1
  mantis_hp: { value: 280, min: 50, max: 800, step: 10 }, // boss possible de l'étage 2
  wasp_queen_hp: { value: 420, min: 80, max: 1000, step: 10 }, // boss final, étage 3
  rooms_floor3: { value: 13, min: 6, max: 18, step: 1 },
  budget_floor3: { value: 10, min: 2, max: 20, step: 0.5 },
  budget_max3: { value: 18, min: 4, max: 28, step: 1 },
  chest_chance: { value: 0.12, min: 0, max: 1, step: 0.02 }, // coffre en vidant une salle
  key_drop: { value: 0.1, min: 0, max: 1, step: 0.02 }, // clé en vidant une salle
  price_key: { value: 4, min: 1, max: 20, step: 1 },
  champion_chance: { value: 0.12, min: 0, max: 1, step: 0.02 }, // ennemi champion : 2x vie, meilleur butin
  orbit_damage: { value: 1.5, min: 0.25, max: 5, step: 0.25 }, // Goutte orbitale, par contact
  rage_time: { value: 5, min: 1, max: 12, step: 0.5 }, // s de Rage de reine

  // L'essaim (surtout la Reine)
  reine_soldiers: { value: 3, min: 0, max: 8, step: 1 }, // + 1 kamikaze au départ
  worker_cap: { value: 10, min: 3, max: 24, step: 1 }, // ouvrières en même temps
  soldier_hp: { value: 3, min: 1, max: 10, step: 1 }, // les ouvrières peuvent mourir
  worker_hp: { value: 2, min: 1, max: 10, step: 1 }, // kamikaze, soigneuse, porteuse
  worker_invuln: { value: 0.8, min: 0.2, max: 2, step: 0.1 }, // s après un coup
  lay_cost: { value: 5, min: 1, max: 15, step: 1 }, // nourriture pour pondre un oeuf
  hatch_time: { value: 1.2, min: 0.2, max: 4, step: 0.1 }, // s avant l'éclosion
  worker_speed: { value: 110, min: 50, max: 200, step: 5 }, // px/s
  soldier_damage: { value: 0.4, min: 0.1, max: 3, step: 0.1 }, // par morsure
  soldier_bite: { value: 0.6, min: 0.15, max: 1.5, step: 0.05 }, // s entre deux morsures
  kamikaze_damage: { value: 4.5, min: 1, max: 20, step: 0.5 }, // par explosion
  kamikaze_radius: { value: 26, min: 10, max: 60, step: 2 }, // px
  kamikaze_regrow: { value: 9, min: 1, max: 20, step: 0.5 }, // s avant que la kamikaze revienne
  nurse_heal_every: { value: 30, min: 5, max: 90, step: 1 }, // s de combat pour un demi-coeur
  carrier_forage: { value: 1, min: 0, max: 5, step: 1 }, // nourriture rapportée par salle vidée

  // Ennemis
  enemy_contact: { value: 1, min: 1, max: 4, step: 1 }, // demi-coeurs perdus au contact ou par tir
  termite_hp: { value: 4, min: 1, max: 20, step: 0.5 },
  termite_speed: { value: 28, min: 10, max: 80, step: 2 }, // px/s en marche
  termite_charge: { value: 150, min: 60, max: 260, step: 10 }, // px/s en charge
  nasute_hp: { value: 3, min: 1, max: 20, step: 0.5 },
  nasute_fire: { value: 2.2, min: 0.6, max: 5, step: 0.1 }, // s entre deux tirs de colle
  glue_speed: { value: 70, min: 30, max: 160, step: 5 }, // px/s
  beetle_hp: { value: 12, min: 2, max: 40, step: 1 },
  beetle_armor: { value: 0.4, min: 0.1, max: 1, step: 0.05 }, // part des dégâts d'acide qui passent l'armure
  beetle_slam: { value: 3.5, min: 1.5, max: 8, step: 0.25 }, // s entre deux ondes de choc
  spider_hp: { value: 5, min: 1, max: 20, step: 0.5 },
  spider_hop: { value: 110, min: 40, max: 200, step: 5 }, // px/s pendant un bond
  web_slow: { value: 0.55, min: 0.2, max: 1, step: 0.05 }, // vitesse gardée dans une toile
  web_life: { value: 6, min: 1, max: 15, step: 0.5 }, // s
  floor2_speed: { value: 1.2, min: 1, max: 1.6, step: 0.05 }, // les ennemis de l'étage 2 vont plus vite
  floor2_hp: { value: 1.25, min: 1, max: 2, step: 0.05 }, // et encaissent plus
  centipede_hp: { value: 140, min: 30, max: 400, step: 10 }, // boss de l'étage 1
  termite_queen_hp: { value: 320, min: 60, max: 800, step: 10 }, // boss de l'étage 2

  // Étages et butin
  rooms_floor1: { value: 10, min: 6, max: 16, step: 1 },
  rooms_floor2: { value: 12, min: 6, max: 18, step: 1 },
  budget_start: { value: 4, min: 2, max: 10, step: 0.5 }, // force des salles à l'étage 1
  budget_per_room: { value: 1.6, min: 0, max: 4, step: 0.1 }, // force ajoutée par salle d'éloignement
  budget_floor2: { value: 7, min: 2, max: 16, step: 0.5 },
  budget_max1: { value: 9, min: 4, max: 20, step: 1 },
  budget_max2: { value: 15, min: 4, max: 24, step: 1 },
  food_drop: { value: 0.25, min: 0, max: 1, step: 0.05 }, // chance qu'un ennemi lâche une miette
  egg_drop: { value: 0.18, min: 0, max: 1, step: 0.02 }, // chance d'oeuf en vidant une salle
  heart_drop: { value: 0.15, min: 0, max: 1, step: 0.05 }, // chance de coeur en vidant une salle
  price_item: { value: 15, min: 1, max: 40, step: 1 }, // boutique, en nourriture
  price_egg: { value: 5, min: 1, max: 20, step: 1 },
  price_heart: { value: 4, min: 1, max: 20, step: 1 },
  secret_wall_hp: { value: 8, min: 1, max: 30, step: 1 }, // une explosion de kamikaze le détruit d'un coup
};
