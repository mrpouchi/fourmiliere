# Game Brief: Fourmilière

## In your words
une fourmilière façon Isaac : une reine qui crache de l'acide, des salles, plein d'objets, des ouvrières qui la suivent
1. Après mort : Déblocages
2. Ouvrières : Les deux (œufs trouvés + ponte)
3. Combats : Acide + esquive
4. Look : « Top-down pixel art video game screenshot, 16-bit style, crisp pixels, limited palette. An underground ant-colony room with dithered brown soil tiles and dark rock walls, a doorway on each side. Glowing teal mushrooms create dithered pools of light in a dark room. A golden queen ant in the center shoots small bright green acid pellets at a pale termite. Five tiny red worker ants trail behind her. A blue beetle and a black spider near the walls. Pixel HUD with hearts and item slots. Moody, atmospheric, retro. » — « jaime bien oui a la isaac »
5. Difficulté : Moyenne
6. Objectif : Boss étage 2
7. Contrôles : « wasd et souris mais tu clique sur les ennemis comme dans lol, mais tu bouge avec wasd »
8. Objets : « 20 objets mais tres soingés aussi »
9. Essaim : Attaquent ta cible
10. Esquive : Dash sur Espace
11. Salles : Trésor, Boutique, Secrète, Défi
12. Contrepartie : Aucun
After play: « ok pour une v1 c pas mal, les visuels sont pas assez clean a mon gout je veux que ce soit lpsu dans la vibe de isaac. visuellement c trop pixelisé la. fait comme isaac. mais on va pas le faire mtn mais apres »
After play: « c cool la visée comme ca mais je veux que ca vise uniquement qund je reste appuyer, et ca vise lennemi le plus proche de ma souris. le jeu et bcp trop simple pour lisntant pcq les fourmis elles sont cheatés. moi je pense on fait comme isaac, on fait bcp de fourmis differentes (des perso) et un des persos il tire pas dacide mais il controle des fourmis. sinon le reste c des ameliorations des larmes / acide comme sur isaac. moi je pense ce que tu devrais faire c prendre tout ce quil y a dans isaac, en mode les items et tout, et tu les reprends dans ce jeux, en changenant qund meme le lore derriere. »
After play: « les objets c pas calir ce quils font, avant de les prendre tu dois voir la rareté 0 1 2 3 4 avec la couleur correspodante gris vert bleu violet gold. et ce quil fait description de ce quil fait et son nom en haut a droite ou a gauche de lecran. »
After play: « c pas grave si les items ont la meme mecanique c normal c un jeu »
After play: « c mieux deja la diffiuctlé jaime bien, quoi mtn ? »
After play: « 1 propose moi plein d'ajout et je te dis. autant de truc que tu veux fait toi plaisir et apres je te mets en mdoe max et tu charbonne jusqua 21h40 vite » — choix : toutes les fourmis, tous les types d'objets, tous les ennemis et boss, tous les systèmes proposés
After play: « allez go arrete toi a 21h40 »
After play: « continue 5 minutes »
After play: « allez juste continue mtn tout le reste »
After play: « Oui, passons à Godot »
After play: « ok je veux que tu refasse tout le projet de a a Z, tu recode tout, je veux que tu fasses tout en code facon 64 bits, tout en code sans exception. je veux un jeux qui fait professionel et non pas ai slop » → refonte complète, contrat dans design/rebuild64.md

**Pitch:** Tu es la dernière reine d'une colonie détruite : tu descends les galeries salle par salle, tu craches de l'acide, et chaque objet trouvé fait grossir et évoluer l'essaim qui fonce sur ce que tu désignes.

**Genre:** action roguelite, salle par salle

**Controls:** ZQSD/WASD (touches physiques) pour bouger · maintenir le clic : vise l'ennemi le plus proche de la souris (acide pour la Cracheuse et la Légionnaire, l'essaim pour la Reine) · Espace pour le dash · E pour pondre (la Reine)

**Question:** est-ce que diriger un essaim au clic tout en esquivant reste amusant pendant toute une partie de 2 étages ?

**Hooks:** l'essaim, c'est ton build : les œufs, la ponte et les objets changent qui te suit et comment ça se bat.

**Intent:**

## Look and references
- Look: 3D low-poly façon console 64 bits (1996), en haute résolution et sans pixels. Tout est fait par le code : modèles, textures, police, icônes, musique, sons. Peinture par sommet en trois tons, lumière par sommet, reflets peints sur les carapaces, petites textures floues, brouillard coloré. Trois lieux : terre et racines (étage 1), galeries humides bleu-vert (étage 2), nid de guêpes ambré (étage 3). La reine et son acide vert sont les éléments les plus vifs. Chaque créature a sa silhouette, ses pattes marchent vraiment. Détail : design/rebuild64.md.
- References: Isaac (une salle par écran, des portes sur les côtés, des objets posés sur un socle, les objets qui se cumulent).
- View: 3D · Camera: plongeante et fixe, une salle entière à l'écran à la fois, transition glissée d'une salle à l'autre.

## First minute
Tu commences dans une salle calme avec une seule soldate, et tu te déplaces avec ZQSD. Dans la salle suivante, 2 termites : tu cliques sur l'un, la reine crache, la soldate se jette dessus. La salle est vidée, les portes s'ouvrent avec un « clac », un œuf tombe et éclot en nouvelle ouvrière. Juste après, la salle au trésor : sur le socle, « Acide divisé ». Dans la salle suivante, l'acide se divise en trois pendant que l'essaim déchiquette tout : c'est là que l'idée du jeu se révèle. *(inferred (strong))*

## Challenge
Le premier vrai combat arrive vers la 2e ou 3e salle : des termites qui chargent et un cracheur qu'il faut esquiver au dash. Un boss attend à la fin de l'étage 1, et la reine des termites au fond de l'étage 2. Si tu meurs, la partie recommence du début, mais tu gardes tes déblocages. L'étage 2 ajoute des ennemis en armure et des toiles qui ralentissent.

## Core loop
- Entrer dans une salle → les portes se ferment → cibler, cracher, esquiver
- La salle est vidée → nourriture, œufs, parfois un objet → l'essaim et la reine se renforcent
- Choisir son chemin : trésor, boutique, salle secrète, défi, boss → étage suivant
- Mort → nouvelle partie, avec de nouveaux objets débloqués

## Goal & fail state
- But : battre la reine guêpe au fond de l'étage 3.
- Défaite : la reine n'a plus de vie, et la partie recommence au début.

## Features
- [x] 2 étages générés à partir de salles faites à la main, avec une salle de départ sûre
- [x] Reine : crachat d'acide automatique sur la cible cliquée, dash sur Espace sans dégâts
- [x] Ouvrières qui suivent la reine et attaquent sa cible : soldate, kamikaze, soigneuse, porteuse
- [x] Ouvrières obtenues par des œufs trouvés et par la ponte (la nourriture sert à pondre)
- [x] 20 objets soignés, sans défaut, qui se combinent (mutations d'acide, phéromones, ouvrières)
- [x] 4 types d'ennemis, chacun attaque différemment, plus 2 boss
- [x] Salle au trésor, boutique (on paie en nourriture), salle secrète (mur à faire exploser), salle de défi (vagues d'ennemis)
- [x] Butin qui jaillit et vole jusqu'à toi, et fin de salle marquée : portes qui s'ouvrent avec un son
- [x] Déblocages gardés entre les parties (thin stand-in)
- [x] 3 fourmis jouables : la Cracheuse (acide), la Reine (ne crache pas, dirige son essaim), la Légionnaire (gerbe courte, 4 coeurs)
- [x] 28 objets originaux, tirés selon la fourmi (acide ou essaim), rareté 0 à 4 en gris, vert, bleu, violet, or, avec nom, rareté et effet affichés avant de prendre
- [x] Les ouvrières peuvent mourir, les ennemis visent la fourmi la plus proche
- [x] 7 fourmis jouables : + la Fourmi balle, la Fourmi de feu, la Moissonneuse, la Tisserande (pièges de soie où tu vises)
- [x] Ennemis champions (rares, 2x vie, meilleur butin)
- [x] Objets actifs (F ou clic droit, rechargés en vidant des salles), compagnons (larve cracheuse, puceron, luciole), transformations (3 objets d'une famille), +15 objets passifs : 50 objets en tout
- [x] 4 nouveaux ennemis : guêpe, moucherons, ver, cloporte roulant
- [x] 3e étage « nid de guêpes » avec la reine guêpe en boss final ; 2 boss possibles aux étages 1 et 2 (scolopendre ou scarabée rhinocéros, reine des termites ou mante)
- [x] Salle maudite (coûte un coeur, objet rare), pics et miel collant, clés et coffres, musique et sons synthétisés par le code
- [x] Version Godot 4.7 (src/) : tout le jeu porté, commandes tactiles (joystick à gauche, maintenir à droite pour viser, boutons dash/objet/oeuf), sauvegarde des déblocages sur l'appareil
- [ ] Sauvegarde iCloud entre les appareils, export Mac et iPhone/iPad

## Your systems
- objets · in the slice
- ouvrières (œufs + ponte) · in the slice
- dash · in the slice
- fourmis jouables · in the slice
- rareté des objets · in the slice
- salle au trésor · in the slice
- boutique · in the slice *(guessed)*
- salle secrète · in the slice *(guessed)*
- salle de défi · in the slice *(guessed)*
- déblocages entre les parties · thin stand-in *(guessed)*

## Keep
- la visée façon LoL *(you said)*
- c mieux deja la diffiuctlé jaime bien *(you said)* · pins: budget_start 4, budget_per_room 1.6, soldier_damage 0.4, soldier_bite 0.6, kamikaze_damage 4.5, termite_hp 4, nasute_hp 3

## Avoid
- objets avec un défaut ou une contrepartie
- le nom, les dessins, les personnages et l'interface d'Isaac

## Out of scope
- un repaire entre les parties, avec des personnages et une histoire: grow it
- plus de biomes et de boss: grow it
- modificateurs de difficulté après une victoire: change it after play
- objets rares et protection contre la malchance: change it after play
- coop sur un seul écran: change it after play
- objets qui se multiplient entre eux: add it as a feature
- parties du jour partagées: needs a server: not built yet
- app Mac / iPhone / iPad, commandes tactiles, sauvegarde iCloud: sur Godot, après avoir joué (/setup-engine)

## Build order
1. La tranche : 2 étages, la reine, l'essaim, les ennemis, les 2 boss, la mort et le recommencement
2. Les 20 objets et la ponte
3. Les salles spéciales
4. Les déblocages

---
**Kill condition:** si cibler au clic n'est toujours pas plus amusant que tirer soi-même après deux séries de réglages. *(guessed)*

**Who it's for / what they feel:** les joueurs solo de roguelites façon Isaac, qui veulent sentir « mon essaim devient monstrueux ». *(guessed)*

**Games you love / don't:** j'aime Isaac (les salles, les objets qui se cumulent).
