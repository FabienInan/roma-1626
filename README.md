# Roma 1626 – Le Borgo (prototype Godot 4.4+)

Un mini-GTA dans le Borgo de Rome le 18 novembre 1626, jour où Urbain VIII consacre la nouvelle basilique Saint-Pierre, construit sur un moteur de reconstitution historique piloté par des données.
Les décors sont générés par le code ; seuls les personnages (AssetFurnace) et les statues (sculpteur du projet,
`tools/sculpt/`) sont des maillages.

## Travailler sur ce dépôt

Le jeu se construit par séances de travail d'agents, chacune livrée en pull request. À lire dans cet ordre :

- `CLAUDE.md` : règles du projet (histoire, code, vérification) ;
- `docs/architecture.md` : qui fait quoi, quand ;
- `docs/decisions.md` : arbitrages tranchés et décisions en attente (D1 d'abord) ;
- `ROADMAP.md` : tâches ; `JOURNAL.md` : historique ;
- `docs/scenario.md` et `docs/scenes/` : le scénario « Les Secrets du Conclave » et sa découpe ;
- `docs/rendu.md` : l'objectif de **rendu photoréaliste** à performances raisonnables, l'état actuel et la consigne ;
- `docs/agents/` : consignes de chaque agent et des tâches planifiées.

Vérification : `tools/ci/run.sh` (télécharge Godot 4.4.1 au premier lancement ; captures si `xvfb-run` est
présent). GitHub Actions la relance sur chaque pull request.

**Objectif visuel** : un rendu photoréaliste de la Rome de 1626 (lumière, matériaux, atmosphère) qui tient 60 images
par seconde sur le Mac du propriétaire. Qualité réglable en jeu avec **F2** (Bas, Moyen, Élevé ; un niveau Photo est
prévu), détail des performances avec **F4**, diagnostic effet par effet avec **F5**. Voir `docs/rendu.md`.

Les fichiers 3D, images et sons sont dans Git LFS : installer `git lfs` avant de cloner ou de pousser.

## Lancer
1. Installer **Godot 4.4 ou plus** (version standard, pas .NET).
2. Ouvrir `project.godot` avec Godot, puis appuyer sur **F5**.
   (Le moteur physique Jolt est déjà activé dans `project.godot`.)

## Commandes
| Action | Touche |
|---|---|
| Se déplacer | WASD (ZQSD sur AZERTY, par position physique) |
| Sprint / galop | Maj |
| Saut | Espace |
| Coup d'épée | Clic gauche |
| Interagir (cheval, contact de mission, faire les poches) | E |
| Zoom caméra | Molette |
| Libérer la souris / aide | Échap / F1 |
| Qualité graphique (Bas / Moyen / Élevé) | F2 |

## Ce que contient le jeu
- **Monde** : Borgo procédural, Castel Sant'Angelo, Passetto di Borgo (mur praticable de 138 m), ancienne basilique Saint-Pierre, palais apostolique, Ponte Sant'Angelo, Tibre traversable à gué, cycle jour/nuit.
- **PNJ** : citoyens (frères, marchands, nobles, artisans) et gardes du gouverneur qui se déplacent sur un graphe de rues (A*).
- **Soupçon** (équivalent des étoiles) : seuls les crimes vus par des témoins le font monter ; les gardes enquêtent, poursuivent, appellent des renforts, puis perdent ta trace.
- **Combat** à l'épée, **pickpocket**, **cheval** (galop, piétinement), dégâts de chute.
- **5 missions** enchaînées (livraison chronométrée, enquête discrète, infiltration par le Passetto, traque d'une cible en fuite, course à cheval).
- **HUD** : santé, ducats, soupçon, mission, dialogues, minimap, lieu, heure.

## Structure
```
scripts/game.gd             autoload : argent, soupçon, heure, crimes, lignes de vue
scripts/world_builder.gd    construit tout le monde + graphe de navigation + zones
scripts/city_graph.gd       graphe A* des rues
scripts/player.gd           joueur : mouvement, caméra, combat, cheval, interactions
scripts/npc.gd              citoyens / gardes / cible (machine à états)
scripts/horse.gd            cheval
scripts/character_model.gd  humanoïde animé en primitives
scripts/mission_manager.gd  missions pilotées par des données
scripts/hud.gd, minimap.gd  interface
scripts/borgo_city.gd        plan urbain historique : rues courbes, parcelles, monuments (voir ci-dessous)
scripts/fountain.gd         fontaines à jets d'eau (particules GPU)
scripts/day_night.gd        soleil, ciel à nuages, SSAO/SDFGI/volumétrique, qualité (F2)
shaders/                    matériaux procéduraux : wall (enduit + pierre), roof (tuiles canal),
                            cobble (pavés), masonry (pierre/brique triplanaire), earth (terre/herbe), water (Tibre et fontaines), sky
scripts/main.gd             assemblage + population dynamique
```

## Pour étendre
- **Missions** : ajouter un dictionnaire dans `_build_missions()` (`goto`, `collect`, `kill`).
- **Vrais modèles** : remplacer `CharacterModel` par des scènes importées (glTF), le reste ne change pas.
- **Pistes** : bateaux sur le Tibre, sons, intérieurs, conclave et changement de pape, plus de quartiers (Trastevere, Campo de' Fiori).


## Ancien plan du Borgo (version 1497, remplacée)

> **Section historique, fausse pour 1626. Ne pas s'y fier.** Elle décrit le Borgo vers 1497, état abandonné.
> Le jeu se passe en **novembre 1626** (`meta.year` = 1626,88 dans `city.json`). En 1626 :
> la via Alessandrina (Borgo Nuovo, 1499-1500) existe, et le bloc bâti entre elle et le Borgo Vecchio (la « spina »,
> rasée en 1936-1950) aussi ; la Meta Romuli a disparu ; Santa Maria in Traspontina est la nouvelle église
> (l'ancienne est démolie en 1564, la reconstruction date de la fin du XVIᵉ siècle : **à ajouter au paquet de ville**).
> Les éléments datés du paquet de ville (`from` / `to`) sont filtrés par l'année : les règles ci-dessous s'y appliquent déjà.

Ce que le plan respecte (sources : articles Wikipedia « Borgo », « Borgo Vecchio », « Borgo Nuovo », « Piazza Scossacavalli »,
« Palazzo dei Convertendi ») :

- Trois rues seulement relient le Castel à Saint-Pierre : **Borgo Santo Spirito** (sud, la plus ancienne), **Borgo Vecchio**
  (centre, ancienne Via Sancta, elle longe la piazza Scossacavalli) et **Borgo Sant'Angelo** (Via Sistina, Sixte IV, 1475,
  au sud du Passetto). Elles partent en éventail de la place du Château, devant la tête de pont.
- La **via Alessandrina (Borgo Nuovo) n'existe pas encore** (ouverte en 1499-1500) : il n'y a donc pas de « spina ».
- La **Meta Romuli** (pyramide romaine) est encore debout au nord du Borgo Vecchio (détruite en 1499).
- Palais du cardinal Domenico della Rovere sur la piazza Scossacavalli, église San Giacomo, Santa Maria in Traspontina près
  du Castel, hôpital Santo Spirito (Corsia Sistina, 1475-78) avec sa lanterne.
- Quartier peu dense : maisons de 1 à 4 étages en front de rue, jardins, vignes et fermes en périphérie.

Détails d'architecture ajoutés : portiques à arcades (« portica » du Borgo Vecchio), boutiques ouvertes sous arc avec comptoir
et auvent, étages en surplomb sur poutres (sporti), balcons, loggias sur les toits (altane), escaliers extérieurs, murs de
clôture avec portail. Rive est (Rione Ponte) : place de Ponte, via dei Banchi (quartier des banquiers), rue le long du fleuve
et Tor di Nona (prison et monnaie pontificales) ; les noms des ruelles de la rive est ne sont pas tous documentés.

Variété des façades : chaque maison a sa couleur d'enduit (palette de 18 teintes avec variation) et une graine, stockées dans la
couleur des sommets (shaders/wall.gdshader), d'où son style : enduit sur soubassement de pierre, enduit nu, brique apparente, pierre
de taille ou moellons, avec une usure et un décalage de motifs propres. Fenêtres (6 jeux de volets), portes (4) et auvents de
boutique (5) varient aussi. La pierre (shaders/stone.gdshaderinc) a des joints irrégulières, des arêtes épaufrées, du grain et du
veinage, et se fond dans sa couleur moyenne à distance pour éviter le moiré.

Silhouettes : étages de hauteur propre à chaque maison (rez-de-chaussée haut, étages plus bas), maisons de 1 à 4 étages (le Borgo
n'était pas une ville de grands immeubles), toits à deux pentes ou à croupes avec pentes de 16 à 30°, corniches saillantes, ailes
ajoutées sur l'arrière (plans en L), fenêtres en arc, géminées ou petites placées de façon irrégulière, maisons-tours à créneaux
(torri médiévales, rares), passages voûtés qui enjambent les ruelles. Inspiration : la Rome et les villes toscanes du Quattrocento,
dans l'esprit d'Assassin's Creed 2 ; ce n'est pas une reconstitution archéologique.

Approximations assumées : les distances le long des rues sont compressées (environ 1/2,7) pour la jouabilité, le tracé exact
des ruelles n'est pas documenté (elles sont inventées dans l'esprit du tissu médiéval), et la fontaine à jets de la piazza
Scossacavalli est une liberté (la fontaine connue du lieu est de Maderno, au XVIIe siècle).


## Moteur de reconstitution (étape 1)

Le monde n'est plus codé en dur : il est généré à partir d'un **paquet de ville** (`data/rome_1626/city.json`).

- `meta` : nom, année (1532.46 = 16 juin 1532), origine géographique (centre du Castel), étendue, sources bibliographiques.
- `river`, `bridges` : cours du Tibre et Ponte Sant'Angelo, en coordonnées GPS converties en mètres (x = est, z = sud).
- `monuments` : Castel, Passetto (environ 800 m), Saint-Pierre dans son état de 1532, palais apostolique et chapelle Sixtine.
- `streets`, `piazzas`, `buildings` : tracés et édifices connus, avec leurs dates (`from`, `to`).
- `regions`, `typology` : où et comment générer le tissu courant.
- `points` : positions de jeu (missions, apparition, chevaux).

Chaque élément porte un **niveau de preuve** (`evidence`) et des **sources**. En jeu, **F3** affiche la vue des preuves :
vert = documenté, jaune = déduit des sources, orange = généré selon la typologie, rouge = inventé ; le panneau en haut à droite
donne la provenance de l'édifice le plus proche.

Scripts : `scripts/engine/city_pack.gd` (lecture, conversion des coordonnées, filtre par année) et
`scripts/engine/city_generator.gd` (rues, places, édifices connus, maisons, murs, jardins), `scripts/world_builder.gd`
(terrain et lit du fleuve, pont, monuments, graphe de navigation, zones, vue des preuves).

### Ce qui est documenté pour 1532 (état historique du moteur, pas celui du jeu)
- Positions du Castel, du pont (135 m, 5 arches), du Passetto, de l'autel de Saint-Pierre, des ponts qui fixent le cours du Tibre,
  de Santo Spirito, du palais Castellesi (Torlonia), du point médian de la via Alessandrina et du Borgo Santo Spirito.
- Via Alessandrina (Borgo Nuovo) ouverte en 1499-1500, Meta Romuli détruite en 1499 (elle disparaît grâce à sa date `to`).
- Saint-Pierre : piliers et arcs de Bramante debout depuis 1514, sans toit ; nef constantinienne (partie est) et atrium encore
  en service ; le mur de séparation de Sangallo n'existe pas encore (1538) ; obélisque au sud de la basilique (déplacé en 1586).
- Ponte Sant'Angelo : chapelles de la tête de pont démolies en 1527 ou 1530, statues de Pierre et Paul seulement en 1534-1535.
- Palazzo Caprini (maison de Raphaël, vers 1510) et palais Castellesi (commencé en 1496) sur la piazza Scossacavalli.

### Limites connues
- Les volumes des monuments sont encore approximatifs (étapes 2 et 3), l'escalier de l'atrium n'est pas modélisé.
- Les tracés exacts du Borgo Vecchio et des ruelles sont déduits ou inventés ; les maisons sont générées.
- Le constructeur de Saint-Pierre est propre à 1532 : changer l'année du paquet modifie rues et édifices datés, pas encore la basilique.
- Pas d'éclairage public à l'époque : seules quelques lanternes subsistent aux places et aux portes, pour jouer la nuit.


## Étape 2 : Saint-Pierre en juin 1532

Constructeur : `scripts/monuments/st_peters_1532.gd`. Sources croisées :
- **Plan de Tiberio Alfarano (1590)**, mesuré à son échelle graphique (palmes romaines de 0,2234 m) : corps de 64 m de large,
  nef centrale d'environ 24,5 m, 22 colonnes par rangée (Wikipedia en compte 21), transept d'environ 92 × 20 m, abside d'environ
  10 m de rayon, atrium à quatre portiques, porterie, escalier, campanile (n° 151), rotondes, obélisque (n° 171).
- **Dessin du chantier vers 1533-1536** (attribué à Heemskerck) : arc à caissons de Bramante, tegurio dorique devant l'abside
  constantinienne encore debout, extrémité ouest de la nef sans toit.
- **Brewer (1891)**, état vers 1450 : élévations de la façade, des portiques, de la porterie, du campanile.
- **Lees-Milne** : cantharus à huit colonnes de porphyre et coupole de bronze doré sur la Pigna ; loggia de la Bénédiction (1463-1492).

Déduit ou approximatif : hauteur du podium (3 m), hauteurs des murs et des toits, état exact du transept en 1532, décor intérieur
(fresques, mosaïques, autels latéraux, tombeaux), forme des toits des rotondes. La nef est visitable (cinq portes ouvertes).


## Passage à 1626 et boîte à outils architecturale

**Année** : le paquet est réglé sur 1626.88 (18 novembre 1626). Les monuments sont datés : la vieille basilique
(`st_peters_1532`) n'existe que jusqu'en 1606 ; la nouvelle (`st_peters_1626`) et la place (`piazza_1626`) à partir de 1614.
Remettre l'année à 1532 fait réapparaître l'ancien état.

**Boîte à outils** (`scripts/arch/arch_kit.gd`) : géométrie réelle au lieu de boîtes.
- Moulures balayées le long d'un tracé, coins en onglet, arcs compris : socles, entablements corinthiens (fasces, frise,
  denticules, larmier, doucine), corniches, chambranles, archivoltes, nervures de coupole.
- Pièces tournées : bases attiques, fûts galbés et cannelés (24 cannelures), balustres, coupoles, lanternons.
- Surfaces paramétriques : feuilles d'acanthe, volutes, calottes surhaussées, statues.
- Assemblages : colonne et pilastre corinthiens complets, frontons triangulaires et cintrés, baies à édicule,
  balustrades à piédestaux. Les pièces répétées sont instanciées (MultiMesh).
- Matériau `shaders/travertine.gdshader` (travertin sans joints, cavités, coulures).

**Saint-Pierre 1626** (`scripts/monuments/st_peters_1626.gd`), d'après les dimensions documentées : façade de Maderno
114,69 × 45,55 m, colonnes de 27,48 m, fronton 30 × 7,50 m, attique à huit fenêtres, 13 statues, inscription de Paul V ;
corps de Michel-Ange à pilastres géants et attique ; coupole (tambour à 32 colonnes jumelées, 16 paires de nervures,
48 lucarnes, lanternon, boule et croix à 133 m) ; deux coupoles mineures. Environ 760 000 triangles.

**Place de 1626** (`scripts/monuments/piazza_1626.gd`) : obélisque (1586) sur quatre lions de bronze, fontaine de Maderno
(1612-1614, position déduite). Pas de colonnade du Bernin (1656-1667).

**Limites** : (intérieur ajouté depuis, voir plus bas) ; plan des bras et rythme des baies simplifiés ; statues et lions stylisés ;
Santa Maria della Febbre (rotonde encore debout en 1626), palais apostolique, Borgo et Castel encore à reprendre avec la
boîte à outils ; pas encore de niveaux de détail (LOD).


## Palais apostolique et Castel Sant'Angelo (1626)

Nouveaux outils : `ArchKit.hip_roof`, `ArchKit.court_roof`, `ArchKit.arcade_wall` (loggias à vraies ouvertures, sur
plusieurs niveaux) et `scripts/arch/palazzo.gd` (palais romain complet : soubassement à refends, chaînes d'angle, cordons,
corniche couronnante, fenêtres à frontons alternés, portail, cour intérieure, toit ou créneaux). Réutilisable pour le Borgo.

**Castel 1626** (`scripts/monuments/castel_1626.gd`) : soubassement carré de 84 m à escarpe et cordon, quatre bastions
d'angle d'Alexandre VI, tambour de 64 m, logis pontificaux, loggias de Jules II (vers le pont) et de Paul III, ange de
marbre de Montelupo (1544), tour ronde d'Alexandre VI devant le pont (démolie vers 1628-1630), enceinte pentagonale de Pie IV
(années 1560) avec une brèche pour le Passetto. Tracé de l'enceinte adapté aux rues du jeu ; Borgo Sant'Angelo légèrement
déplacée pour la contourner.

**Palais 1626** (`scripts/monuments/vatican_palace_1626.gd`) : chapelle Sixtine crénelée, Sala Regia et chapelle Pauline,
palais de Nicolas V et tour Borgia, loggias de Bramante et Raphaël et aile de Grégoire XIII sur la cour Saint-Damase,
palais de Sixte V (1589), cour du Belvédère avec ses corridors d'arcades, aile de la Bibliothèque (1587-1589), terrasse
haute, grande niche de Ligorio, villa d'Innocent VIII. Le palais de Sixte V est décalé d'une vingtaine de mètres vers le
nord ; le Passetto y entre désormais, et sa rampe d'accès est à l'est du palais (point `passetto_ramp`).

Les monuments sont datés : en 1532, l'ancien Castel et l'ancien palais réapparaissent. Les emprises réservées du paquet
acceptent maintenant `from` et `to`.


## Maisons du Borgo, niveaux de détail, pont Saint-Ange

**Maisons** (générateur de palais appliqué au Borgo, `city_generator.gd` → `_moldings`, `scripts/arch/house_parts.gd`) :
corniche moulurée sous le toit, cordons d'étage, socle, chaînes d'angle ; fenêtres détaillées (chambranle mouluré, frise
et corniche, appui sur consoles, volets à persiennes, croisillons) dans les six palettes validées ; portes à chambranle,
corniche et vantaux cloutés. Les grandes parcelles deviennent des **palazzetti** (environ 15 par génération) :
soubassement à refends, chaînes d'angle, étage noble à frontons alternés, portail à bossages.

**Niveaux de détail** : fenêtres et portes détaillées jusqu'à 70-80 m, modèles simples jusqu'à 150 m ; moulures des maisons
jusqu'à 230 m ; dans les monuments, fenêtres, archivoltes, balustres et pilastres de loggia jusqu'à 230-320 m, remplacés
au-delà par des baies sombres ; colonnes du tambour, du lanternon et des coupoles mineures et pilastres géants remplacés
par des versions légères. Les huit colonnes de la façade et les statues restent toujours détaillées.

**Pont Saint-Ange** (`scripts/monuments/ponte.gd`) : 135 m, cinq arches (trois grandes d'environ 18 m, deux petites sous les
rampes), tympans maçonnés, archivoltes et clefs, intrados, avant-becs coiffés en amont et en aval, tablier en dos d'âne
(palier à 10,6 m, rampes praticables), corniche et parapets à chaperon, statues de saint Pierre (clefs) et saint Paul
(épée) posées en 1534-1535. Portées et hauteurs déduites. Le graphe des PNJ et le point `bridge_mid` suivent le profil.

**Correctif** : un bâtiment posé en hauteur reçoit désormais un soubassement jusqu'au sol (la villa du Belvédère et la
grande niche flottaient) ; la terrasse haute du Belvédère est prolongée jusque sous elles.

**Contrôle** : `tools/check.tscn` (lancer en headless : `godot --headless --path roma res://tools/check.tscn`) vérifie la
connexité du graphe, les bâtiments qui flottent, les nœuds obstrués, le profil du pont et les points de mission.
Les 8 « flottants » restants sont les passages voûtés au-dessus des rues (voulu).


## Statues sculptées et maisons plus détaillées

**Statues** (`assets/statues/*.obj`, `scripts/arch/statues.gd`) : sculptées hors du jeu par `tools/sculpt/sculpt.py`
(champ de distance : drapé à plis, contrapposto, visage, barbe, cheveux, mains, attributs → marching cubes → lissage →
simplification en 120 000 et 9 000 triangles). Six figures : saint Pierre (clefs, livre) et saint Paul (épée, livre) sur le
pont, le Christ et deux types d'apôtres sur la façade de Saint-Pierre, l'ange du Castel. Ce sont des créations du moteur,
pas des copies des œuvres originales. Pour en refaire : `python3 tools/sculpt/sculpt.py roma/assets/statues peter paul ...`
(numpy, scikit-image, scipy, pyfqmr).

**Maisons** (`scripts/arch/house_details.gd`, `city_generator.gd`) : fenêtres en profondeur (encadrement en saillie de 13 cm,
tableaux visibles), tuiles canal en rive et tuiles faîtières sur tous les toits, abouts de chevrons sous les avant-toits sans
corniche, trous de boulin et ancres de tirants sur les façades modestes, pots de fleurs aux fenêtres, enseignes sur potence
au-dessus des boutiques, lanternes près de certaines portes, niches de Madone aux angles de rue, tonneaux et caisses devant
des portes, linge tendu au-dessus des rues étroites, charrettes et marchandises sur les places. Tout est instancié avec
des portées limitées (70 à 170 m).

**Correctif des statues** : les maillages étaient retournés (faces vers l'intérieur), d'où des trous et des volumes creux.
L'orientation est maintenant imposée par le volume signé, et vérifiée après simplification (`tools/sculpt/meshcheck.py`).
Le marbre (`shaders/marble.gdshader`) est visible des deux côtés. Drapé repris : épaules modelées, tunique ample à encolure
roulée et plis rayonnants, manteau en diagonale, livres à reliure arrondie.


## Volumes irréguliers des maisons

`city_generator.gd` (`_make_building`, `_attic`, `_dormer`, `_gallery`, `_buttresses`, `_shed`) :
- **corps décalés** (environ un tiers des grandes parcelles) : deux volumes de hauteurs différentes (± un étage), parfois de
  profondeurs différentes, même enduit et même style ; faîtages en escalier ;
- **dernier étage en retrait** : terrasse à parapet couronné de travertin, étage bas à son propre toit, treille de vigne sur
  poteaux une fois sur deux environ ;
- **lucarnes** sur le pan avant des toits ;
- **galeries de bois en encorbellement** : plancher sur jambes de force, poteaux, garde-corps à barreaux, auvent de tuiles ;
- **contreforts en talus** au pied des façades anciennes ;
- **appentis de bois** à l'arrière, seulement si le terrain est libre (bois empilé dessous).
Le nombre de chaque variante est affiché au lancement (`[VILLE] ...`).


## Personnage principal : la religieuse

Modèle fourni (AssetFurnace, 14 241 sommets, 52 os, marche sur place d'une seconde), assemblé avec l'outil du skill
`renaissance-characters-godot` (`forge.py ingest religieuse --move walk=...`) : `res://characters/religieuse/religieuse.tscn`
(script commun `characters/character_base.gd`, bibliothèque de mouvements `religieuse_moves.res`).

`scripts/avatar_model.gd` remplace le personnage en boîtes du joueur en gardant la même interface :
- cadence de la marche proportionnelle à la vitesse (1,53 m/s à cadence normale, foulée mesurée de 1,83 m), plafonnée à 2,4
  pour la course (les pieds glissent un peu en course rapide) ;
- à l'arrêt, le pas se termine sur la pose pieds joints (t = 0,15 ou 0,65 du cycle) ;
- attaque faite par code (élan du buste, bras droit lancé en avant, os `bone_26` et `bone_27`) ;
- à cheval : figée en pose pieds joints, surélevée de 0,62 m ; chute et relevé comme avant.
Les PNJ gardent leur modèle actuel. Pour en ajouter d'autres : produire les personnages avec AssetFurnace puis `forge.py ingest`.


### Allures de la religieuse et départ

Trois mouvements (`forge.py ingest religieuse --move walk=... --move run=... --move sprint=...`) :

| Allure | Touche | Vitesse | Animation | Cadence |
|---|---|---|---|---|
| Marche | (par défaut) | 1,9 m/s | walk (1 s) | 1,03 |
| Jog | Maj | 5,6 m/s | run (1,17 s) | 1,27 |
| Sprint | Ctrl | 7,8 m/s | sprint (0,63 s, mis en boucle par le code) | 0,85 |

Changements d'allure avec écart entre seuils (course au-dessus de 3,4 m/s, retour sous 2,8 ; sprint au-dessus de 6,8, retour
sous 6,2), vitesse lissée, fondus de 0,25 s ; à l'arrêt, fin du pas sur la pose pieds joints. Interpolation physique activée
(`physics/common/physics_interpolation`) pour un mouvement fluide sur les écrans à plus de 60 Hz ; elle est réinitialisée
à chaque téléportation (réapparition, descente de cheval, recyclage des PNJ).

Rééquilibrage : gardes 5,0 m/s, fuyard de la mission 5 : 5,2 m/s, citoyens 4,6 m/s ; délais : « Un pli pour les Banchi »
300 s, « Le Passetto » 480 s.

Départ : Piazza di Ponte, au bout du pont, regard vers le Castel (points `spawn` et `spawn_yaw` du paquet).


## Végétation et vent

`scripts/nature/` :
- `tree_builder.gd` : essences de la Rome du XVIIe siècle, procédurales, deux niveaux de détail : pin parasol (tronc nu
  penché, houppier en ombrelle), cyprès (fuseau), chêne vert, olivier (tronc tortueux, feuillage argenté), peuplier (berges),
  figuier, arbuste, touffe d'herbe, roseaux ;
- `vegetation.gd` : plantation par milieux, uniquement en terrain libre (jamais sur les rues, places, monuments ni dans
  l'eau), à la hauteur du terrain : bois de la colline du Vatican, roseaux et peupliers sur les berges, bosquets d'oliviers
  et de pins dans la campagne, quelques arbres dans les cours du Borgo, oliviers et figuiers dans les jardins clos ;
  collisions sur les troncs ; environ 6 000 arbres et arbustes, 140 000 touffes d'herbe ;
- `wind.gd` : vent global (force de base, rafales, direction qui tourne autour de l'ouest-sud-ouest).

Shaders : `foliage.gdshader` (feuilles et aiguilles dessinées dans le shader, découpe alpha, lumière traversante,
balancement des troncs, des branches et frémissement des feuilles), `bark.gdshader` (sillons ou plaques, le tronc suit le
vent), `wind.gdshaderinc` (paramètres globaux `wind_dir`, `wind_strength`, `wind_gust`, déclarés dans `project.godot`).
Portées : arbres détaillés jusqu'à 140 m puis version légère, herbe jusqu'à 60 m.


## Sol plus réaliste, porches du Castel, attente de la religieuse

**Pavage** (`shaders/cobble.gdshader`, remplace les dalles polygonales) : pavés arrondis de 15 à 27 cm, de taille, d'orientation
et de hauteur variables (certains enfoncés ou inclinés), jamais alignés en rangs droits ; quatre pierres (calcaire gris, basalte,
travertin de remploi, tuf brun) avec une pierre dominante par rapiéçage, les rapiéçages étant posés dans des sens différents ;
joints de terre ; 3 % de pavés manquants ; pavés fendus, éclats, cavités ; terre qui recouvre le pavage par plaques ;
nids-de-poule (dont certains en flaque brillante) ; mousse dans les joints humides ; paille éparse ; zones humides plus sombres.
Le relief (normales) est calculé pour chaque pavé ; au-delà de 26 m le motif s'efface vers une couleur moyenne (pas de scintillement).
Les rotations se font autour de l'origine du monde avec un angle constant par rapiéçage (un angle variable étirait le motif en spirales).
`shaders/earth.gdshader` (terre hors des rues) : argile sèche craquelée, cailloux de tailles et couleurs variées, plaques de terre
humide, herbe jaunie, petites touffes ; garde la normale du terrain sur les berges.

**Castel** : les deux portes étaient plaquées contre des parois en talus (1,6 m et 1,8 m de fruit au pied) et s'enfonçaient dans
la maçonnerie. Remplacées par de vrais porches en saillie (`CastelSantAngelo1626._gate`) : bloc de maçonnerie à face verticale,
chaînes d'angle, corniche, armoiries, créneaux sur celui de la tour ; collisions.

**Attente** : `moves/idle` (7 s, en boucle) joue à l'arrêt, avec fondu de 0,4 s, et à cheval (pas de pose assise dans les fichiers).
La religieuse a maintenant quatre mouvements : attente, marche, jog, sprint.


## Textures ambientCG (CC0)

Matériaux fournis : Bricks076A, Bricks094, Ground103, Ground108, PaintedPlaster007/008, PavingStones151/153, Planks023A,
Plaster001, Rocks025, RoofingTiles011C/014B, Tiles143, Travertine009, WoodSiding011 (https://ambientcg.com, licence CC0).
`tools/textures/prep.py` les convertit en deux fichiers par matériau dans `textures/` (27 Mo au lieu de 379 Mo) :
`<nom>_c.webp` (couleur × occlusion, alpha = hauteur) et `<nom>_n.jpg` (R,G = normale OpenGL, B = rugosité).

Branchés : **rues et places** (`cobble.gdshader` : moellons PavingStones153 en rue, sampietrini PavingStones151 en éventail sur les
places ; UN SEUL matériau pour tout le sol, le shader passe des petits aux gros pavés selon une carte des places lissée
(`CityGenerator._build_plaza_mask`, 2 m par pixel, raccord ondulé et imbriqué par la hauteur : pas de coupure ni de z-fighting) ; seuls le décalage et l'angle changent d'un rapiéçage à l'autre, avec fondu par la hauteur aux
raccords ; Ground103/108 pour la terre qui recouvre le pavage), **terre** (`earth.gdshader`), **toits** (`roof.gdshader` :
RoofingTiles014B, 011C pour les toits moussus), **façades** (`wall.gdshader` : Plaster001, PaintedPlaster007 pour un enduit sur cinq,
Bricks094, Bricks076A, Rocks025 ; l'enduit et la pierre gardent le détail de la photo mais prennent la teinte de la maison),
**maçonnerie des monuments** (`masonry.gdshader`, triplanaire) et **travertin** (`travertine.gdshader`, triplanaire, Travertine009).
Pas encore branchés : bois (Planks023A, WoodSiding011), dalles (Tiles143), PaintedPlaster008, marbre des statues.
Anciens shaders procéduraux conservés : `*_proc.gdshader`.

**Import des textures** : les fichiers `textures/*.import` fixent `mipmaps/generate=true` (sans mipmaps, le sol lointain scintille)
et `compress/mode=2` (compression GPU ; la valeur par défaut de Godot stocke les textures brutes, très lourdes en mémoire vidéo).
Ne pas les supprimer. Si les textures paraissent encore mal importées, supprimer le dossier `.godot/` et rouvrir le projet.

**Végétation** : `Vegetation.DENSITY = 0.5` (moitié de la densité précédente ; mettre 1.0 pour la retrouver).

Premier lancement plus long : Godot importe et compresse les textures (une fois).
**F4** : affiche la durée d'image, les appels de rendu, les triangles et la mémoire vidéo.


## Optimisations sans changement d'image

Mesuré dans un rendu logiciel (pas de GPU), à confirmer sur Mac avec **F4** / **F5** :
- En mémoire : 24,2 M de triangles (dont 20 M de fenêtres, portes et détails instanciés) ; dessinés par image : 1,6 à 3,2 M.
  Les ombres représentent 37 à 65 % des triangles dessinés. Dans le bois, le shader de feuillage prend environ les deux tiers de l'image.
- **Occlusion culling** : réglage `rendering/occlusion_culling/use_occlusion_culling` + volumes occulteurs générés depuis les maisons
  (`CityGenerator._add_occluder`, une boîte rétrécie de 20 cm par maison, 13 000 triangles au total). Dans les rues denses :
  jusqu'à −46 % de triangles et −69 % d'appels de rendu ; 0 à 3 % en vue dégagée.
- **Feuillage** : calcul des feuilles élagué de façon exacte (sortie anticipée hors du disque de la carte, cellules voisines
  impossibles sautées). Comparé pixel à pixel à l'ancien shader : 0 pixel différent sur 921 600 dans trois vues ; −17 % de temps
  dans le bois, −10 % en vue large.
- **Fenêtres** : une surface de moins par modèle (les tableaux utilisent le matériau de pierre, décalé dans le kit).
- **F4** : durée d'image, temps GPU et CPU, appels de rendu, triangles, mémoire vidéo. **F5** : diagnostic automatique de 40 s
  (`scripts/perf_probe.gd`) : coupe tour à tour ombres, SSAO, SSR, glow, MSAA, végétation, détails, monuments, chaque famille de
  shaders et la résolution, et classe le gain GPU ; rapport écrit dans `user://perf_report.txt`.

Essayé et rejeté : niveaux de détail automatiques des maillages d'architecture (aucun gain, les maillages sont toujours grands à l'écran,
+0,65 s au chargement) ; zones de fusion de 50 m (+3 points d'occlusion pour +40 % d'appels de rendu). Les réglages d'ombres, de
filtrage et de portée sont inchangés. Au-delà de 400 m, les bruits de façade et de toit plus fins qu'un pixel ne sont plus calculés.


## Z-fighting (surfaces dans le même plan)

Deux surfaces exactement dans le même plan se disputent chaque pixel (le GPU choisit au hasard) : scintillement entre deux matériaux.
Corrigé : rues et places (un seul matériau, places à +4 mm), **frise et première fascia de l'entablement** (profil avancé de 0,6 % de
la hauteur, environ 3 cm : la frise de l'inscription de Saint-Pierre scintillait entre le blanc du travertin et le gris du mur),
plan proche de la caméra du joueur porté de 5 à 15 cm (précision de profondeur environ triplée, soit environ 0,7 cm à 100 m au lieu
de 2 cm). Mesuré en déplaçant la caméra de 2 cm : pixels qui changent de plus de 10 % : 7,9 % avant, 0,6 % après.


## Intérieur de Saint-Pierre (état du 18 novembre 1626)

**Entrer** : **F6** amène la religieuse sur le parvis, face à la porte centrale. Les cinq baies de la façade donnent sur le
portique ; la **porte de bronze de Filarete** (au milieu) s'ouvre seule quand on approche (moins de 7,5 m) et se referme
quand on s'éloigne. Les quatre autres portes sont fermées : chêne pour trois d'entre elles, Porte Sainte murée (au nord)
depuis la fin du jubilé de 1625.

Scripts : `scripts/monuments/st_peters_1626_interior.gd` (constructeur), `basilica_door.gd` (porte animée),
`basilica_light.gd` (lumière réglée sur l'heure) ; shaders `pavement.gdshader` (dalles, marqueterie de la croisée) et
`mosaic.gdshader` (calotte, tondi, lanternon, Navicella). Nouveaux outils d'ArchKit : `pwall` (mur droit ou courbe percé
de baies, plusieurs baies superposées possibles), `reveal` (embrasures), `barrel` (berceau à lunettes) et
`window(..., fill = false)` (baie réellement ouverte).

### Cotes retenues (sources `spb_measures`, `spb_tour`, `vs_interior`)
Longueur intérieure 186,30 m, transept 137,85 m, nef et bas-côtés 58 m ; nef de 25,7 m (23,7 m dans la travée de
Michel-Ange), voûte à 45,5 m sous clef, pilastres de 24,80 m, arcades de 13 × 23 m ; bas-côtés de 10,18 m ; arcs de la
croisée de 23,70 × 44,80 m ; coupole de 42,6 m de diamètre intérieur ; petite voûte du lanternon à 117,6 m ; portique
de 71 × 13 × 20 m.

### Ce qui est modélisé
- **Portique de Maderno** : berceau à caissons, pilastres, cinq baies vers la place, cinq portes vers la basilique.
- **Nef de Maderno** (trois travées) : piliers à pilastres corinthiens jumelés et niches vides (les statues des fondateurs
  sont du XVIIIe siècle), voûte blanche à caissons (dorure de 1780) avec lunettes vitrées, arcs doubleaux.
- **Bas-côtés** : petites coupoles sur voiles et lanternons ; six chapelles latérales (Saint-Sacrement, Saint-Sébastien,
  Pietà au nord ; Chœur, Présentation, Baptistère au sud) avec autels à tableaux peints (les mosaïques sont plus tardives).
- **Croisée** : quatre piliers à pans coupés (sans les grandes niches du Bernin, 1628-1640) ; autels des reliques
  transférées par Paul V en 1606 sur les deux piliers vers l'abside ; pendentifs avec les tondi des Évangélistes.
- **Coupole** : frise « TV ES PETRVS... », tambour à seize fenêtres **percées de part en part** (le soleil entre dans la
  coupole), pilastres jumelés, calotte à seize nervures et mosaïques en six registres (1603-1612, figures stylisées),
  oculus avec l'inscription de Sixte V, lanternon à huit fenêtres et coupolette.
- **Bras nord, sud et ouest** : berceaux à caissons, absides à deux rangs de fenêtres et cul-de-four nervuré ; pas de Chaire.
- **Chapelles d'angle de Michel-Ange** : Grégorienne, Clémentine, Saint-Michel, Madonna della Colonna, avec les passages
  voûtés autour des piliers.
- **Confession de Maderno** (1615-1617) : fosse en fer à cheval, balustrade, deux escaliers, niche des pallium.
- **Autel de Clément VIII** (1594) sur sept degrés, et **dais provisoire de Paul V** porté par quatre anges dorés : le
  baldaquin du Bernin n'est pas encore là (ses colonnes sont dévoilées le 29 juin 1627).
- **La Navicella** au revers de la façade (première place de la mosaïque dans la basilique neuve ; position déduite).
- Pavement : marqueterie de marbres dans la croisée (Clément VIII), dalles ailleurs (le pavement du Bernin date
  d'Innocent X).

### Lumière
Les sondes de réflexion « intérieures » remplacent la lumière du ciel par une ambiance plus sombre et chaude sous les
voûtes ; des lumières d'appoint sans ombres (couche de rendu 2, elles n'éclairent que l'intérieur) et les vitres
lumineuses suivent l'heure ; les cierges de l'autel restent allumés la nuit. Le soleil entre réellement par le tambour.

### Changements à l'extérieur
Façade creuse percée de ses cinq baies (collisions des piles reconstruites) ; mur de fond derrière la façade supprimé ;
tambour percé de ses seize fenêtres ; toits de plomb à deux pans sur les bras et la travée est, demi-cônes sur les absides
(les voûtes dépassent la terrasse de 44,5 m) ; petites coupoles décalées d'environ 2,5 m pour tomber sur les chapelles
d'angle ; occulteurs le long des murs extérieurs. Les zones du HUD nomment les parties de la basilique.

### Approximations assumées
Fosse de la Confession réduite à 1,45 m (le terrain du jeu est à 0) ; plan des piliers et des passages d'angle déduit des
arcs et de la coupole ; coupoles des bas-côtés rondes (elles sont ovales) ; dessin du pavement, caissons, autels et
tableaux déduits ; mosaïques, anges et reliefs de la porte stylisés ; dédicaces des chapelles données sous leur nom actuel.
Environ 440 000 triangles de plus (construits en 0,5 s).


### Mobilier, tombeaux et statues (état du 18 novembre 1626)
Script : `scripts/monuments/st_peters_1626_furniture.gd` (aucun élément d'architecture). Nouvelles statues sculptées
par `tools/sculpt/sculpt_interior.py` (même méthode que `sculpt.py`) : `peter_bronze`, `pope_paul3`, `pope_innocent`,
`pope_gisant`, `virtue` (et `virtue_m`, son miroir), `pieta`. Ce sont des figures stylisées, pas des copies des œuvres.

**Documenté**
- **Saint Pierre de bronze** (attribué à Arnolfo di Cambio), assis, bénissant : placé par Paul V devant le pilier dit
  aujourd'hui de saint Longin, côté nef (socle de marbre : celui d'albâtre est de 1757).
- **Tombeau de Paul III** (Guglielmo della Porta) dans la niche basse du pilier sud-est, avec ses quatre vertus : le
  Bernin le transfère dans l'abside en 1628 et l'Abondance et la Paix en sont alors retirées.
- **Tombeau d'Innocent VIII** (Pollaiuolo, bronze) remonté en 1621 au deuxième pilier du bas-côté sud, côté intérieur :
  le pape assis en bas, le gisant en haut (figures interverties en 1621).
- **Chapelle du Chœur** : autel consacré le 22 juillet 1626, deux orgues de Cerricola (1626) sur des tribunes, stalles
  des chanoines, et la **Pietà** de Michel-Ange posée au-dessus de l'autel en 1626 (les sources divergent sur la date).
- **Confession** : saints Pierre et Paul de bronze d'Ambrogio Buonvicino (les lampes en cornes d'abondance de Mattia
  De Rossi sont plus tardives, absentes).
- **Cuve baptismale** : le sarcophage de Probus, en usage jusqu'en 1694 (sa place dans la chapelle du Baptistère est
  déduite).

**Déduit ou typologique**
- **Treize confessionnaux** des pénitenciers jésuites (pénitenciers de la basilique depuis 1569, de plusieurs langues) :
  modèle fermé des Instructions de Charles Borromée, inscription « PRO LINGVA … », baguette du pénitencier ; dans les bras
  de la croix et le long des bas-côtés, avec quelques bancs.
- **Garnitures d'autel** sur tous les autels : nappe, devant d'autel de damas blanc et or (fête de la Dédicace, le
  18 novembre), croix et chandeliers.
- **Lampe du Saint-Sacrement** (allumée la nuit comme le jour) et agenouilloirs ; **bénitiers** sur balustre (les grands
  bénitiers aux putti sont de 1722-1725) et **troncs** près des portes.

Absents volontairement : baldaquin du Bernin, statues des niches de la croisée (1629-1640), tombeau de Léon XI (Algardi),
monument de Mathilde, grille du Chœur (1627-1628), tableaux d'autel en mosaïque (à partir de 1627), lampes de la
Confession, bancs fixes (inconnus dans les églises romaines de l'époque).


### Statues retravaillées
`tools/sculpt/sculpt_interior.py` a été réécrit : les figures couchées (vertus du tombeau de Paul III, gisant
d'Innocent VIII) sont modelées couchées, et non plus comme des figures debout basculées (elles avaient l'air renversées) ;
les papes portent une chape qui épouse les épaules et retombe jusqu'au siège ; les figures assises ont un siège, des
cuisses et des genoux sous une robe qui tombe en plis jusqu'au sol ; les têtes peuvent s'incliner (la Vierge de la Pietà
regarde le Christ, dont la tête est renversée). La Pietà est posée sur un piédestal derrière l'autel du Chœur.
Ce sont toujours des figures stylisées, sculptées par champs de distance : elles donnent la composition des œuvres
(pose, attributs, drapés), pas leur ressemblance. `PREVIEW=1` calcule un aperçu rapide (voxels de 9 mm).

### Personnages et figurants
- **Charpentier** (`res://characters/carpentiere/`, fait avec AssetFurnace, assemblé par `forge.py ingest`) : il joue
  les ouvriers de la Fabbrica di San Pietro dans la basilique, et une partie des artisans du Borgo (au plus 6 à la fois).
- **Figurants de la basilique** (`scripts/monuments/st_peters_1626_people.gd`, environ 80) : fidèles à genoux devant les
  autels et à la Confession, chanoines dans les stalles du Chœur, trois messes basses avec leur clerc, pénitents aux
  confessionnaux et pénitenciers jésuites, pèlerins et visiteurs qui circulent, deux pèlerins devant le saint Pierre,
  ouvriers, mendiants sous le portique.
- **Remplacement automatique** (`scripts/cast_roster.gd`) : chaque rôle porte le nom d'un personnage (constante `CAST`) ;
  dès que `res://characters/<id>/<id>.tscn` existe, il remplace les figurants en primitives de ce rôle qui sont debout ou
  en marche. Fiches prêtes pour AssetFurnace : `tools/assetfurnace/roster_saint_pierre.yaml` (prete, canonico, chierico,
  gesuita, pellegrino, popolano, popolana, gentiluomo, mendicante).
- Les figurants en primitives ont de nouvelles poses (à genoux, mains jointes, assis sur un banc ou au sol) et pièces de
  costume (soutane, surplis, mozette, chasuble, voile, barrette, pèlerine, chapeau et bâton de pèlerin) dans
  `character_model.gd`.
